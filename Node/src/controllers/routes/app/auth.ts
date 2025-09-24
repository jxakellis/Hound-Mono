import express from 'express';
import { formatDict, formatUnknownString } from '../../../main/format/formatObject.js';
import { getRefreshToken } from '../../get/auth/getToken.js';
import { DatabasePools, getPoolConnection } from '../../../main/database/databaseConnections.js';
import { HoundError, ERROR_CODES } from '../../../main/config/errors.js';
import { revokeAllTokensForUser, revokeSingleTokensForUser, rotateRefreshToken } from '../../../controllers/update/auth/updateToken.js';
import { createRefreshToken } from '../../../controllers/create/auth/createToken.js';
import { generateRefreshTokenString, hashRefreshToken, signUserIdToAccessToken } from '../../../main/types/rows/RefreshTokenRow.js';
import {
  getPublicUserForGoogleSub, getPublicUserForAppleSub, // getPublicUserForFacebookSub
} from '../../../controllers/get/users/getUser.js';
import { verifyGoogleIdToken } from '../../../controllers/get/auth/getGoogleId.js';
import { verifyAppleIdToken } from '../../../controllers/get/auth/getAppleId.js';
/* import { verifyFacebookAccessToken } from '../../../controllers/get/auth/getFacebookId.js'; */
import { HTTP_STATUS } from '../../../main/config/constants.js';
import { updateUserNotificationToken } from '../../../controllers/update/users/updateUser.js';

type Identity = { sub: string };

const USER_RESOLVERS = {
  Google: getPublicUserForGoogleSub,
  Apple: getPublicUserForAppleSub,
/*   Facebook: getPublicUserForFacebookSub, */
} as const;

const MINIMUM_THIRD_PARTY_TOKEN_LENGTH = 1;

async function handleThirdPartyLogin(
  req: express.Request,
  res: express.Response,
  provider: keyof typeof USER_RESOLVERS,
  verifier: (idToken: string) => Promise<Identity>,
): Promise<void> {
  try {
    const dict = formatDict(req.body);
    const idTokenRaw = formatUnknownString(dict?.['idToken']);
    if (idTokenRaw === undefined || idTokenRaw === null) {
      throw new HoundError('idToken missing', handleThirdPartyLogin, ERROR_CODES.VALUE.MISSING);
    }

    const idToken = idTokenRaw.trim();
    if (idToken.length < MINIMUM_THIRD_PARTY_TOKEN_LENGTH) {
      throw new HoundError('idToken missing', handleThirdPartyLogin, ERROR_CODES.VALUE.MISSING);
    }

    const { databaseConnection } = res.locals.hound;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', handleThirdPartyLogin, ERROR_CODES.VALUE.MISSING);
    }

    let identity: Identity;
    try {
      identity = await verifier(idToken);
    }
    catch (error) {
      const message = `Invalid ${provider} credentials` as const;
      const code = error instanceof HoundError
        ? error
        : new HoundError(message, handleThirdPartyLogin, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD, error);
      throw code;
    }

    const resolver = USER_RESOLVERS[provider];
    const user = await resolver(databaseConnection, identity.sub);

    if (user === undefined || user === null) {
      throw new HoundError('User not found or permission denied', handleThirdPartyLogin, ERROR_CODES.PERMISSION.NO.USER);
    }

    const refreshToken = generateRefreshTokenString();
    const tokenHash = hashRefreshToken(refreshToken);
    await createRefreshToken(
      databaseConnection,
      user.userId,
      tokenHash,
      req.get('user-agent') ?? undefined,
      req.ip,
    );
    const accessToken = signUserIdToAccessToken(user.userId);
    return res.locals.hound.sendSuccessResponse({ data: { accessToken, refreshToken } });
  }
  catch (error) {
    const code = error instanceof HoundError ? error : new HoundError(undefined, handleThirdPartyLogin, undefined, error);
    const status = code.houndDeclarationCode === ERROR_CODES.VALUE.MISSING.RAW
      ? HTTP_STATUS.CLIENT_ERROR
      : HTTP_STATUS.UNAUTHORIZED;
    return res.locals.hound.sendFailureResponse(code, status);
  }
}

async function postGoogle(req: express.Request, res: express.Response): Promise<void> {
  return handleThirdPartyLogin(req, res, 'Google', verifyGoogleIdToken);
}

async function postApple(req: express.Request, res: express.Response): Promise<void> {
  return handleThirdPartyLogin(req, res, 'Apple', verifyAppleIdToken);
}

/* async function postFacebook(req: express.Request, res: express.Response): Promise<void> {
  return handleThirdPartyLogin(req, res, 'Facebook', verifyFacebookAccessToken);
} */

async function postRefresh(req: express.Request, res: express.Response): Promise<void> {
  try {
    const dict = formatDict(req.body);
    const refreshToken = formatUnknownString(dict?.['refreshToken']);

    if (refreshToken === undefined || refreshToken === null) {
      throw new HoundError('refreshToken missing', postRefresh, ERROR_CODES.VALUE.MISSING);
    }
    const { databaseConnection } = res.locals.hound;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', postRefresh, ERROR_CODES.VALUE.MISSING);
    }

    const token = await getRefreshToken(databaseConnection, refreshToken);

    if (token === undefined || token === null) {
      throw new HoundError('session invalid', postRefresh, ERROR_CODES.PERMISSION.INVALID.SESSION);
    }

    if (token.revokedAt !== null && token.revokedAt !== undefined) {
      const generalPoolConnection = await getPoolConnection(DatabasePools.general);
      try {
        await revokeAllTokensForUser(generalPoolConnection, token.userId);
      }
      finally {
        generalPoolConnection.release();
      }
      throw new HoundError('session invalid', postRefresh, ERROR_CODES.PERMISSION.INVALID.SESSION);
    }

    if (token.expiresAt.getTime() <= Date.now()) {
      const generalPoolConnection = await getPoolConnection(DatabasePools.general);
      try {
        await revokeSingleTokensForUser(generalPoolConnection, token.userId, refreshToken);
      }
      finally {
        generalPoolConnection.release();
      }
      throw new HoundError('token expired', postRefresh, ERROR_CODES.PERMISSION.TOKEN.EXPIRED);
    }

    const { accessToken, refreshToken: newRefreshToken } = await rotateRefreshToken(
      databaseConnection,
      { refreshTokenId: token.refreshTokenId, userId: token.userId },
      req.get('user-agent') ?? undefined,
      req.ip,
    );

    return res.locals.hound.sendSuccessResponse({ data: { accessToken, refreshToken: newRefreshToken } });
  }
  catch (error) {
    const code = error instanceof HoundError ? error : new HoundError(undefined, postRefresh, undefined, error);
    const status = code.houndDeclarationCode === ERROR_CODES.VALUE.MISSING.RAW
      ? HTTP_STATUS.CLIENT_ERROR
      : HTTP_STATUS.UNAUTHORIZED;
    return res.locals.hound.sendFailureResponse(code, status);
  }
}

async function postLogout(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { authUserId } = res.locals.hound.authenticated;
    const { databaseConnection } = res.locals.hound;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', postLogout, ERROR_CODES.VALUE.MISSING);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', postLogout, ERROR_CODES.PERMISSION.NO.USER);
    }

    const dict = formatDict(req.body);
    const refreshToken = formatUnknownString(dict?.['refreshToken']);

    if (refreshToken !== undefined && refreshToken !== null) {
      await revokeSingleTokensForUser(databaseConnection, authUserId, refreshToken);
    }
    else {
      await revokeAllTokensForUser(databaseConnection, authUserId);
    }
    // dont send notifs to users that signed out on purpose
    await updateUserNotificationToken(databaseConnection, authUserId, undefined);

    return res.locals.hound.sendSuccessResponse({ data: { } }, HTTP_STATUS.SUCCESS);
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function getUserId(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { authUserId } = res.locals.hound.authenticated;
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', getUserId, ERROR_CODES.PERMISSION.NO.USER);
    }

    return res.locals.hound.sendSuccessResponse({ data: { id: authUserId } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

export {
  postGoogle, postApple, // postFacebook,
  postRefresh, postLogout, getUserId,
};
