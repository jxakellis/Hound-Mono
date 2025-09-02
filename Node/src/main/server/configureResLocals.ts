import express from 'express';
import type { PoolConnection } from 'mysql2';
import { HoundError, ERROR_CODES } from '../config/errors.js';
import { HTTP_STATUS } from '../config/constants.js';
import { logResponse } from '../logging/logResponse.js';
import { logServerError } from '../logging/logServerError.js';
import { databaseQuery, type SQLQueryLogEntry } from '../database/databaseQuery.js';
import { DatabasePools, getPoolConnection } from '../database/databaseConnections.js';
import { type ResponseBodyType, type SuccessBodyType } from '../types/ResponseBodyType.js';
import { requestLogger } from '../logging/loggers.js';

function releaseDatabaseConnection(res: express.Response): void {
  if (res.locals.hound.databaseConnection === undefined || res.locals.hound.databaseConnection === null) {
    return;
  }

  const connectionWithLog: PoolConnection & { houndQueryLog?: SQLQueryLogEntry[] } = res.locals.hound.databaseConnection;

  if (connectionWithLog.houndQueryLog !== undefined && connectionWithLog.houndQueryLog !== null) {
    const { houndQueryLog } = connectionWithLog;
    res.locals.hound.numberOfQueries = houndQueryLog.length;
    requestLogger.debug(`Request ${res.locals.hound.requestId ?? 'unknown'} executed ${houndQueryLog.length} queries`);
    houndQueryLog.forEach((entry, index) => {
      requestLogger.debug(`\t${index} | ${entry.durationMs} ms | ${entry.sql.slice(0, 100)}`);
    });
    connectionWithLog.houndQueryLog = [];
  }

  if (res.locals.hound.hasActiveDatabaseTransaction === true) {
    // If a transaction is still open, destroy the connection to avoid returning a "dirty" connection to the pool
    res.locals.hound.databaseConnection.destroy();
  }
  else {
    res.locals.hound.databaseConnection.release();
  }

  res.locals.hound.databaseConnection = undefined;
  res.locals.hound.hasActiveDatabaseTransaction = false;
}

async function commitTransaction(res: express.Response): Promise<void> {
  if (res.locals.hound.databaseConnection !== undefined && res.locals.hound.databaseConnection !== null && res.locals.hound.hasActiveDatabaseTransaction === true) {
    try {
      // Attempt to COMMIT the transaction
      await databaseQuery(res.locals.hound.databaseConnection, 'COMMIT');
      res.locals.hound.hasActiveDatabaseTransaction = false;
    }
    catch (commitError) {
      // COMMIT failed, attempt to rollback
      logServerError(
        new HoundError(
          'COMMIT failed, attempting to rollback',
          commitTransaction,
          undefined,
          commitError,
        ),
      );
      try {
        await databaseQuery(res.locals.hound.databaseConnection, 'ROLLBACK');
        res.locals.hound.hasActiveDatabaseTransaction = false;
        // Backup Rollback succeeded
      }
      catch (rollbackError) {
        // Backup ROLLBACK failed, skip COMMIT and ROLLBACK since both failed
        logServerError(
          new HoundError(
            'ROLLBACK failed',
            commitTransaction,
            undefined,
            rollbackError,
          ),
        );
      }
    }
  }

  releaseDatabaseConnection(res);
}

async function rollbackTransaction(res: express.Response): Promise<void> {
  if (res.locals.hound.databaseConnection !== undefined && res.locals.hound.databaseConnection !== null && res.locals.hound.hasActiveDatabaseTransaction === true) {
    try {
      await databaseQuery(res.locals.hound.databaseConnection, 'ROLLBACK');
      res.locals.hound.hasActiveDatabaseTransaction = false;
    }
    catch (rollbackError) {
      // ROLLBACK failed, continue as there is nothing we can do
      logServerError(
        new HoundError(
          'ROLLBACK failed',
          rollbackTransaction,
          undefined,
          rollbackError,
        ),
      );
    }
  }

  releaseDatabaseConnection(res);
}

function configureResLocalsHound(req: express.Request, res: express.Response): void {
  res.locals.hound = {
    requestId: undefined,
    databaseConnection: undefined,
    hasActiveDatabaseTransaction: false,
    numberOfQueries: 0,
    authenticated: {
      authUserId: undefined,
      authFamilyId: undefined,
      authFamilyActiveSubscription: undefined,
      authDogs: [],
      authLogs: [],
      authReminders: [],
      authTriggers: [],
    },
    unauthenticated: {
      unauthDogsDict: [],
      unauthLogsDict: [],
      unauthRemindersDict: [],
      unauthTriggersDict: [],
      unauthSurveyFeedbackDict: {},
    },
    hasSentResponse: false,
    sendSuccessResponse: async function sendSuccessResponse(body: SuccessBodyType, status = HTTP_STATUS.SUCCESS): Promise<void> {
      // Check to see if the request has an active databaseConnection
      // If it does, then we attempt to COMMIT or ROLLBACK (and if they fail, the functions release() anyways)
      // if there is no active transaction, then we attempt to release the databaseConnection
      if (res.locals.hound.databaseConnection !== undefined && res.locals.hound.databaseConnection !== null) {
        if (res.locals.hound.hasActiveDatabaseTransaction === false) {
          releaseDatabaseConnection(res);
        }
        else {
          // attempt to commit transaction
          await commitTransaction(res);
        }
      }

      // Check to see if a response has been sent yet
      if (res.locals.hound.hasSentResponse === true) {
        return;
      }

      const socketDestroyed = res?.socket?.destroyed;

      if (socketDestroyed === undefined || socketDestroyed === null || socketDestroyed === true) {
        return;
      }

      // TODO FUTURE DEPREC <= 4.2.0 remove legacy stuff
      const response: ResponseBodyType = {
        ...body.legacy,
        requestId: res.locals.hound.requestId,
        data: body.data,
        error: undefined,
      };

      await logResponse(req, res, status, JSON.stringify(response));

      if (req.originalUrl === '/watchdog') {
        res.locals.hound.hasSentResponse = true;
        res.status(200).json({ result: '' });
        return;
      }

      res.locals.hound.hasSentResponse = true;
      res.status(status).json(response);
    },
    sendFailureResponse: async function sendFailureResponse(error?: unknown, status = HTTP_STATUS.CLIENT_ERROR): Promise<void> {
      // Check to see if the request has an active databaseConnection
      // If it does, then we attempt to COMMIT or ROLLBACK (and if they fail, the functions release() anyways)
      // if there is no active transaction, then we attempt to release the databaseConnection
      if (res.locals.hound.databaseConnection !== undefined && res.locals.hound.databaseConnection !== null) {
        if (res.locals.hound.hasActiveDatabaseTransaction === false) {
          releaseDatabaseConnection(res);
        }
        else {
          // attempt to rollback transaction
          await rollbackTransaction(res);
        }
      }

      // Check to see if a response has been sent yet
      if (res.locals.hound.hasSentResponse === true) {
        return;
      }

      const socketDestroyed = res?.socket?.destroyed;

      if (socketDestroyed === undefined || socketDestroyed === null || socketDestroyed === true) {
        return;
      }

      // If we user provided an error, then we convert that error to JSON and use it as the body
      // By default, we initialize this message to the error missing message
      let unsafeForUsersResponseDoNotSendWithoutRemovingPrivateInfo = new HoundError('error missing', sendFailureResponse, undefined, error).toJSON();

      // If there is an Error provided that we can decode, overwrite the original message
      if (error !== undefined && error !== null) {
        if (error instanceof HoundError) {
          unsafeForUsersResponseDoNotSendWithoutRemovingPrivateInfo = error.toJSON();
        }
        else if (error instanceof Error) {
          unsafeForUsersResponseDoNotSendWithoutRemovingPrivateInfo = new HoundError(undefined, sendFailureResponse, undefined, error).toJSON();
        }
      }

      await logResponse(req, res, status, JSON.stringify(unsafeForUsersResponseDoNotSendWithoutRemovingPrivateInfo));

      if (req.originalUrl === '/watchdog') {
        res.locals.hound.hasSentResponse = true;
        res.status(400);
        return;
      }

      // TODO FUTURE DEPREC <= 4.2.0 remove legacy stuff
      const response: ResponseBodyType = {
        ...unsafeForUsersResponseDoNotSendWithoutRemovingPrivateInfo,
        stack: undefined,
        debugInfo: undefined,
        requestId: res.locals.hound.requestId,
        data: undefined,
        error: {
          ...unsafeForUsersResponseDoNotSendWithoutRemovingPrivateInfo,
          // explicity remove stack and debug info
          stack: undefined,
          debugInfo: undefined,
        },
        legacy: undefined,
      } as unknown as ResponseBodyType;

      res.locals.hound.hasSentResponse = true;
      res.status(status).json(response);
    },
  };

  res.on('close', async () => {
    if (res.locals.hound.databaseConnection !== undefined && res.locals.hound.databaseConnection !== null) {
      if (res.locals.hound.hasActiveDatabaseTransaction === true) {
        await rollbackTransaction(res);
      }
      else {
        releaseDatabaseConnection(res);
      }
    }
  });
}

async function configureResLocals(req: express.Request, res: express.Response, next: express.NextFunction): Promise<void> {
  configureResLocalsHound(req, res);

  if (res.locals.hound.databaseConnection !== undefined && res.locals.hound.databaseConnection !== null) {
    return next();
  }
  if (res.locals.hound.hasActiveDatabaseTransaction === true) {
    return next();
  }

  let requestPoolConnection: PoolConnection | undefined;
  try {
    requestPoolConnection = await getPoolConnection(DatabasePools.request);
    if (requestPoolConnection === undefined || requestPoolConnection === null) {
      throw new HoundError('Invalid pool connection', configureResLocals, ERROR_CODES.GENERAL.POOL_CONNECTION_FAILED);
    }
    (requestPoolConnection as PoolConnection & { houndQueryLog: SQLQueryLogEntry[] }).houndQueryLog = [];
  }
  catch (databaseConnectionError) {
    return res.locals.hound.sendFailureResponse(
      new HoundError('Couldn\'t get a connection from databasePoolForRequests', configureResLocals, ERROR_CODES.GENERAL.POOL_CONNECTION_FAILED, databaseConnectionError),
    );
  }

  try {
    await requestPoolConnection.promise().beginTransaction();
  }
  catch (transactionError) {
    // If beginTransaction failed, destroy the connection to avoid returning a bad connection to the pool
    // dont use release releaseDatabaseConnection b/c res.locals.hound aren't set
    requestPoolConnection.destroy();
    return res.locals.hound.sendFailureResponse(
      new HoundError('Couldn\'t begin a transaction with databaseConnection', configureResLocals, ERROR_CODES.GENERAL.POOL_TRANSACTION_FAILED, transactionError),
    );
  }

  res.locals.hound.databaseConnection = requestPoolConnection;
  res.locals.hound.hasActiveDatabaseTransaction = true;

  return next();
}

export { configureResLocals };
