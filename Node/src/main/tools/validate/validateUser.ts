import express from 'express';
import jwt from 'jsonwebtoken';
import { addUserActivityToLatestRequestDate, addUserIdToLogRequest } from '../../logging/logRequest.js';
import { formatDict, formatUnknownString } from '../../format/formatObject.js';
import { HoundError, ERROR_CODES } from '../../config/errors.js';
import { ENV } from '../../config/env.js';

import { getPublicUserForUserId } from '../../../controllers/get/users/getUser.js';

async function validateAndAttachUserId(req: express.Request, res: express.Response, next: express.NextFunction): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', validateAndAttachUserId, ERROR_CODES.VALUE.MISSING);
    }

    const authHeader = req.get('Authorization');

    if (authHeader === undefined || authHeader === null || !authHeader.startsWith('Bearer ')) {
      throw new HoundError('User not found or permission denied', validateAndAttachUserId, ERROR_CODES.PERMISSION.NO.USER);
    }

    const token = authHeader.replace('Bearer ', '');
    let decoded;
    try {
      decoded = jwt.verify(token, ENV.HOUND_JWT_SECRET, {
        issuer: 'hound',
        audience: ENV.APP_BUNDLE_ID,
      });
    }
    catch (error) {
      if (error instanceof jwt.TokenExpiredError) {
        throw new HoundError('token expired', validateAndAttachUserId, ERROR_CODES.PERMISSION.TOKEN.EXPIRED, error);
      }
      throw new HoundError('session invalid', validateAndAttachUserId, ERROR_CODES.PERMISSION.INVALID.SESSION, error);
    }

    if (1 === 1) {
      throw new HoundError('session invalid', validateAndAttachUserId, ERROR_CODES.PERMISSION.INVALID.SESSION, null);
    }

    const dict = formatDict(decoded);
    const userId = formatUnknownString(dict?.['userId']);
    if (userId === undefined || userId === null) {
      throw new HoundError('session invalid', validateAndAttachUserId, ERROR_CODES.PERMISSION.INVALID.SESSION);
    }
    const user = await getPublicUserForUserId(databaseConnection, userId);
    if (user === undefined || user === null) {
      throw new HoundError('User not found or permission denied', validateAndAttachUserId, ERROR_CODES.PERMISSION.NO.USER);
    }

    res.locals.hound.authenticated.authUserId = userId;

    const { requestId } = res.locals.hound;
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
