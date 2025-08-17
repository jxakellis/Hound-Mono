import express from 'express';
import { formatDict, formatUnknownString } from '../../../main/format/formatObject.js';
import { getTokens } from '../../get/auth/getToken.js';
import { DatabasePools, getPoolConnection } from '../../../main/database/databaseConnections.js';
import { HoundError, ERROR_CODES } from '../../../main/config/errors.js';
import { revokeAllTokensForUser, revokeSingleTokensForUser, rotateRefreshToken } from '../../../controllers/update/auth/updateToken.js';
import { createRefreshToken } from '../../../controllers/create/auth/createToken.js';
import { generateRefreshTokenString, hashRefreshToken, signUserIdToAccessToken } from '../../../main/types/rows/RefreshTokenRow.js';
import { getPublicUserForSub } from '../../../controllers/get/users/getUser.js';
import { verifyGoogleIdToken, type GoogleIdentity } from '../../../controllers/get/auth/getGoogleId.js';
import { verifyAppleIdToken, type AppleIdentity } from '../../../controllers/get/auth/getAppleId.js';

async function postGoogle(req: express.Request, res: express.Response): Promise<void> {
  try {
    const dict = formatDict(req.body);
    const idToken = formatUnknownString(dict?.['idToken']);
    if (idToken === undefined || idToken === null) {
      throw new HoundError('idToken missing', postGoogle, ERROR_CODES.VALUE.MISSING);
    }
    const { databaseConnection } = res.locals.hound;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', postGoogle, ERROR_CODES.VALUE.MISSING);
    }

    let identity: GoogleIdentity | undefined;

    try {
        identity = await verifyGoogleIdToken(idToken);
    }
    catch (error) {
        const code = error instanceof HoundError ? error : new HoundError('Invalid Google ID token', postGoogle, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD, error);
        throw code;
    }

    const user = await getPublicUserForSub(databaseConnection, identity.sub);
    if (user === undefined) {
      throw new HoundError('No user found or invalid permissions', postGoogle, ERROR_CODES.PERMISSION.NO.USER);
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
    return res.locals.hound.sendSuccessResponse({ accessToken, refreshToken });
  }
  catch (error) {
    const code = error instanceof HoundError ? error : new HoundError(undefined, postGoogle, undefined, error);
    const status = code.houndDeclarationCode === ERROR_CODES.VALUE.MISSING.ERROR_CODE_FROM_ERROR_CODES ? 400 : 401;
    return res.locals.hound.sendFailureResponse(code, status);
  }
}

async function postApple(req: express.Request, res: express.Response): Promise<void> {
  try {
    const dict = formatDict(req.body);
    const idToken = formatUnknownString(dict?.['idToken']);
    if (idToken === undefined || idToken === null) {
      throw new HoundError('idToken missing', postApple, ERROR_CODES.VALUE.MISSING);
    }

    const { databaseConnection } = res.locals.hound;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', postApple, ERROR_CODES.VALUE.MISSING);
    }

    let identity: AppleIdentity | undefined;
    try {
      identity = await verifyAppleIdToken(idToken);
    }
    catch (error) {
      const code = error instanceof HoundError ? error : new HoundError('Invalid Apple ID token', postApple, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD, error);
      throw code;
    }

    const user = await getPublicUserForSub(databaseConnection, identity.sub);
    if (user === undefined) {
      throw new HoundError('No user found or invalid permissions', postApple, ERROR_CODES.PERMISSION.NO.USER);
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
    return res.locals.hound.sendSuccessResponse({ accessToken, refreshToken });
  }
  catch (error) {
    const code = error instanceof HoundError ? error : new HoundError(undefined, postApple, undefined, error);
    const status = code.houndDeclarationCode === ERROR_CODES.VALUE.MISSING.ERROR_CODE_FROM_ERROR_CODES ? 400 : 401;
    return res.locals.hound.sendFailureResponse(code, status);
  }
}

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

    const token = (await getTokens(databaseConnection, refreshToken)).safeIndex(0);

    if (token === undefined) {
      throw new HoundError('session invalid', postRefresh, ERROR_CODES.PERMISSION.INVALID.SESSION);
    }

    if (token.revokedAt !== null) {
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

    return res.locals.hound.sendSuccessResponse({ accessToken, refreshToken: newRefreshToken });
  }
  catch (error) {
    const code = error instanceof HoundError ? error : new HoundError(undefined, postRefresh, undefined, error);
    const status = code.houndDeclarationCode === ERROR_CODES.VALUE.MISSING.ERROR_CODE_FROM_ERROR_CODES ? 400 : 401;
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
      throw new HoundError('No user found or invalid permissions', postLogout, ERROR_CODES.PERMISSION.NO.USER);
    }

    const dict = formatDict(req.body);
    const refreshToken = formatUnknownString(dict?.['refreshToken']);

    if (refreshToken !== undefined) {
      await revokeSingleTokensForUser(databaseConnection, authUserId, refreshToken);
    }
    else {
      await revokeAllTokensForUser(databaseConnection, authUserId);
    }

    return res.locals.hound.sendSuccessResponse({}, 204);
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function getUserId(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { authUserId } = res.locals.hound.authenticated;
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('No user found or invalid permissions', getUserId, ERROR_CODES.PERMISSION.NO.USER);
    }

    return res.locals.hound.sendSuccessResponse({ userId: authUserId });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

export {
  postGoogle, postApple, postRefresh, postLogout, getUserId,
};
