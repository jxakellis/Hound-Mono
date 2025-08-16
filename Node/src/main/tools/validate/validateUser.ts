import express from 'express';
import { addUserActivityToLatestRequestDate, addUserIdToLogRequest } from '../../logging/logRequest.js';
import {
  formatUnknownString,
} from '../../format/formatObject.js';
import { HoundError, ERROR_CODES } from '../../config/errors.js';
import { hash } from '../../format/hash.js';

import { updateUserForUserIdentifierHashedUserIdentifier } from '../../../controllers/update/users/updateUser.js';
import { extractUserIdFromAccessToken } from '../../../main/types/rows/RefreshTokenRow.js';
import { getPublicUserForUserId, getPublicUserForUserIdentifier } from '../../../controllers/get/users/getUser.js';

async function validateAndAttachUserId(req: express.Request, res: express.Response, next: express.NextFunction): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', validateAndAttachUserId, ERROR_CODES.VALUE.MISSING);
    }

    const userIdentifier = formatUnknownString(req.headers['houndheader-useridentifier']);
    const authHeader = req.get('Authorization');

    if (userIdentifier !== undefined && userIdentifier !== null) {
      let user = await getPublicUserForUserIdentifier(databaseConnection, userIdentifier);

      if (user === undefined || user === null) {
        const hashedUserIdentifier = hash(userIdentifier);
        user = await getPublicUserForUserIdentifier(databaseConnection, hashedUserIdentifier);
        if (user !== undefined && user !== null) {
          await updateUserForUserIdentifierHashedUserIdentifier(databaseConnection, userIdentifier, hashedUserIdentifier);
        }
      }
      if (user === undefined || user === null) {
        throw new HoundError('No user found or invalid permissions', validateAndAttachUserId, ERROR_CODES.PERMISSION.NO.USER);
      }
      res.locals.hound.authenticated.authUserId = user.userId;
    }
    else if (authHeader !== undefined && authHeader.startsWith('Bearer ')) {
      const token = authHeader.replace('Bearer ', '');
      const userId = extractUserIdFromAccessToken(token);
      if (userId === undefined) {
        throw new HoundError('session invalid', validateAndAttachUserId, ERROR_CODES.PERMISSION.INVALID.SESSION);
      }
      const user = await getPublicUserForUserId(databaseConnection, userId);
      if (user === undefined || user === null) {
        throw new HoundError('No user found or invalid permissions', validateAndAttachUserId, ERROR_CODES.PERMISSION.NO.USER);
      }

      res.locals.hound.authenticated.authUserId = userId;
    }
    else {
      throw new HoundError('No user found or invalid permissions', validateAndAttachUserId, ERROR_CODES.PERMISSION.NO.USER);
    }

    const { requestId } = res.locals.hound;
    const userId = res.locals.hound.authenticated.authUserId;
    if (requestId !== undefined && requestId !== null && userId !== undefined && userId !== null) {
      addUserActivityToLatestRequestDate(requestId, userId);
      addUserIdToLogRequest(requestId, userId);
    }

    return next();
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

export { validateAndAttachUserId };
