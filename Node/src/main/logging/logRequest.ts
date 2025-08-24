import express from 'express';
import { requestLogger } from './loggers.js';
import { logServerError } from './logServerError.js';
import { DatabasePools, getPoolConnection } from '../database/databaseConnections.js';
import { type ResultSetHeader, databaseQuery } from '../database/databaseQuery.js';
import { formatUnknownString, formatKnownString } from '../format/formatObject.js';
import { HoundError, ERROR_CODES } from '../config/errors.js';
import { LENGTH } from '../config/constants.js';

// Outputs request to the console and logs to database
async function logRequest(req: express.Request, res: express.Response, next: express.NextFunction): Promise<void> {
  try {
    const ip = formatUnknownString(req.ip, LENGTH.REQUEST.IP);

    const method = formatUnknownString(req.method, LENGTH.REQUEST.METHOD);

    const originalUrl = formatUnknownString(req.originalUrl, LENGTH.REQUEST.ORIGINAL_URL);

    const body = formatUnknownString(JSON.stringify(req.body), LENGTH.REQUEST.BODY);

    requestLogger.debug(`Request for ${method} ${originalUrl}`);

    if (method === undefined || method === null) {
      throw new HoundError('method missing', logRequest, ERROR_CODES.VALUE.MISSING);
    }

    if (method !== 'GET' && method !== 'PATCH' && method !== 'POST' && method !== 'PUT' && method !== 'DELETE') {
      throw new HoundError('method invalid', logRequest, ERROR_CODES.VALUE.INVALID);
    }

    if (originalUrl === undefined || originalUrl === null) {
      throw new HoundError('originalUrl missing', logRequest, ERROR_CODES.VALUE.MISSING);
    }

    // Inserts request information into the previousRequests table.
    if (res.locals.hound.requestId !== undefined && res.locals.hound.requestId !== null) {
      return next();
    }

    // This pool connection is obtained manually here. Therefore we must also release it manually.
    // Therefore, we need to be careful in our usage of this pool connection, as if errors get thrown, then it could escape the block and be unused
    const generalPoolConnection = await getPoolConnection(DatabasePools.general);
    try {
      const result = await databaseQuery<ResultSetHeader>(
        generalPoolConnection,
        `INSERT INTO previousRequests
          (
            requestIP,
            requestDate,
            requestMethod,
            requestOriginalURL,
            requestBody
            )
            VALUES
            (
              ?,
              UTC_TIMESTAMP(3),
              ?,
              ?,
              ?
              )`,
        [
          ip,
          // none, default value
          method,
          originalUrl,
          body,
        ],
      );
      res.locals.hound.requestId = result.insertId;
    }
    finally {
      generalPoolConnection.release();
    }
  }
  catch (error) {
    logServerError(
      new HoundError(
        'Was not able to insert previousRequest',
        logRequest,
        undefined,
        error,
      ),
    );
    return res.locals.hound.sendFailureResponse(error);
  }

  return next();
}

async function addAppVersionToLogRequest(requestId: number, appVersion: string): Promise<void> {
  try {
    // This pool connection is obtained manually here. Therefore we must also release it manually.
    // Therefore, we need to be careful in our usage of this pool connection, as if errors get thrown, then it could escape the block and be unused
    const generalPoolConnection = await getPoolConnection(DatabasePools.general);

    try {
      await databaseQuery(
        generalPoolConnection,
        'UPDATE previousRequests SET requestAppVersion = ? WHERE requestId = ?',
        [
          formatKnownString(appVersion, LENGTH.REQUEST.APP_VERSION),
          requestId,
        ],
      );
    }
    finally {
      generalPoolConnection.release();
    }
  }
  catch (error) {
    logServerError(
      new HoundError(
        'Was not able to update previousRequest with requestAppVersion',
        logRequest,
        undefined,
        error,
      ),
    );
  }
}

async function addUserActivityToLatestRequestDate(requestId: number, authUserId: string): Promise<void> {
  try {
    // This pool connection is obtained manually here. Therefore we must also release it manually.
    // Therefore, we need to be careful in our usage of this pool connection, as if errors get thrown, then it could escape the block and be unused
    const generalPoolConnection = await getPoolConnection(DatabasePools.general);

    try {
      await databaseQuery(
        generalPoolConnection,
        'UPDATE users SET userLatestRequestDate = UTC_TIMESTAMP(3) WHERE userId = ?',
        [
          formatKnownString(authUserId, LENGTH.REQUEST.USER_ID),
        ],
      );
    }
    finally {
      generalPoolConnection.release();
    }
  }
  catch (error) {
    logServerError(
      new HoundError(
        'Was not able to update previousRequest with requestUserId',
        logRequest,
        undefined,
        error,
      ),
    );
  }
}

async function addUserIdToLogRequest(requestId: number, authUserId: string): Promise<void> {
  try {
    // This pool connection is obtained manually here. Therefore we must also release it manually.
    // Therefore, we need to be careful in our usage of this pool connection, as if errors get thrown, then it could escape the block and be unused
    const generalPoolConnection = await getPoolConnection(DatabasePools.general);

    try {
      await databaseQuery(
        generalPoolConnection,
        'UPDATE previousRequests SET requestUserId = ? WHERE requestId = ?',
        [
          formatKnownString(authUserId, LENGTH.REQUEST.USER_ID),
          requestId,
        ],
      );
    }
    finally {
      generalPoolConnection.release();
    }
  }
  catch (error) {
    logServerError(
      new HoundError(
        'Was not able to update previousRequest with requestUserId',
        logRequest,
        undefined,
        error,
      ),
    );
  }
}

async function addFamilyIdToLogRequest(requestId: number, authFamilyId: string): Promise<void> {
  try {
    // This pool connection is obtained manually here. Therefore we must also release it manually.
    // Therefore, we need to be careful in our usage of this pool connection, as if errors get thrown, then it could escape the block and be unused
    const generalPoolConnection = await getPoolConnection(DatabasePools.general);

    try {
      await databaseQuery(
        generalPoolConnection,
        'UPDATE previousRequests SET requestFamilyId = ? WHERE requestId = ?',
        [
          formatKnownString(authFamilyId, LENGTH.REQUEST.FAMILY_ID),
          requestId,
        ],
      );
    }
    finally {
      generalPoolConnection.release();
    }
  }
  catch (error) {
    logServerError(
      new HoundError(
        'Was not able to update previousRequest with requestFamilyId',
        logRequest,
        undefined,
        error,
      ),
    );
  }
}

export {
  logRequest, addAppVersionToLogRequest, addUserActivityToLatestRequestDate, addUserIdToLogRequest, addFamilyIdToLogRequest,
};
