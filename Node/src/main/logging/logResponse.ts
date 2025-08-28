import express from 'express';
import { responseLogger } from './loggers.js';
import { logServerError } from './logServerError.js';
import { DatabasePools, getPoolConnection } from '../database/databaseConnections.js';
import { databaseQuery } from '../database/databaseQuery.js';
import { formatUnknownString } from '../format/formatObject.js';
import { HoundError } from '../config/errors.js';
import { LENGTH } from '../config/constants.js';

// Outputs response to the console and logs to database
async function logResponse(req: express.Request, res: express.Response, responseStatus: number | undefined, forResponseBody: string | undefined): Promise<void> {
  const originalUrl = formatUnknownString(req.originalUrl, LENGTH.REQUEST.ORIGINAL_URL);

  const responseBody = formatUnknownString(forResponseBody, LENGTH.RESPONSE.BODY);

  responseLogger.debug(`Response for ${req.method} at ${originalUrl} with body ${responseBody}`);

  if (res.locals.hound.requestId === undefined || res.locals.hound.requestId === null) {
    return;
  }

  try {
    // This pool connection is obtained manually here. Therefore we must also release it manually.
    // Therefore, we need to be careful in our usage of this pool connection, as if errors get thrown, then it could escape the block and be unused
    const generalPoolConnection = await getPoolConnection(DatabasePools.general);

    try {
      await databaseQuery(
        generalPoolConnection,
        'UPDATE previousRequests SET responseStatus = ?, responseDate = UTC_TIMESTAMP(3), responseBody = ?, numberOfQueries = ? WHERE requestId = ?',
        [
          responseStatus,
          // none, default value
          responseBody,
          res.locals.hound.numberOfQueries ?? 0,
          res.locals.hound.requestId,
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
        'Was not able to update previousRequests',
        logResponse,
        undefined,
        error,
      ),
    );
  }
}

export { logResponse };
