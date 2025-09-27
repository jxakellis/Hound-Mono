import mysql2, { type PoolConnection, type QueryError } from 'mysql2';

import { HoundError } from '../config/errors.js';
import { serverLogger } from '../logging/loggers.js';
import { databaseQuery, type SQLQueryLogEntry } from './databaseQuery.js';
import { ENV } from '../config/env.js';

// CREATE CONFIGURATION FOR DATABASE CONNECTIONS

const user = ENV.NODE_ENV === 'Production' ? ENV.DB_PROD_USER : ENV.DB_DEV_USER;
const host = ENV.NODE_ENV === 'Production' ? ENV.DB_PROD_HOST : ENV.DB_DEV_HOST;
const password = ENV.NODE_ENV === 'Production' ? ENV.DB_PROD_PASSWORD : ENV.DB_DEV_PASSWORD;
const database = ENV.NODE_ENV === 'Production' ? ENV.DB_PROD_DATABASE : ENV.DB_DEV_DATABASE;

// CREATE DATABASE CONNECTIONS
async function createDatabasePool(): Promise<mysql2.Pool> {
  let databasePool: (mysql2.Pool | undefined);
  try {
    databasePool = mysql2.createPool({
      // Database username.
      user,
      // Host where the database is located.
      host,
      // Password for the database user.
      password,
      // Name of the database to connect to.
      database,
      // If true, the pool will queue requests when no connections are available. If false, errors are returned immediately.
      waitForConnections: true,
      // Maximum number of connection requests to queue (0 for no limit).
      queueLimit: ENV.DB_POOL_QUEUE_LIMIT,
      // The maximum number of databaseConnections to create at once.
      connectionLimit: ENV.DB_POOL_CONN_LIMIT,
      // Time in milliseconds before a connection attempt is abandoned.
      connectTimeout: ENV.DB_CONNECT_TIMEOUT_MS,
      // Enables handling of big numbers (larger than Number.MAX_SAFE_INTEGER).
      supportBigNumbers: true,
      // When dealing with big numbers, they are returned as strings.
      bigNumberStrings: false,
      // Forces date fields to be returned as strings rather than inflated into JavaScript dates.
      dateStrings: false,
      timezone: 'Z',
    });
    // Ensure each connection in the pool has appropriate session settings
    databasePool.on('connection', (connection) => {
      connection.query('SET SESSION wait_timeout = ?', [ENV.DB_CONNECTION_WAIT_TIMEOUT_SEC]);
      connection.query('SET SESSION max_statement_time = ?', [ENV.DB_STATEMENT_TIMEOUT_SEC]);
    });

    // Make sure the databasePool can reach an arbitrary database table
    await databaseQuery(
      databasePool,
      `SELECT 1
      FROM users u
      LIMIT 1`,
    );

    return databasePool;
  }
  catch (error) {
    // Make sure to clean up and end the newly created pool connection since it is unusable
    databasePool?.end();
    throw new HoundError('Unable to createDatabasePool', createDatabasePool, undefined, error);
  }
}

let databasePoolForGeneral: mysql2.Pool = await createDatabasePool();
let databasePoolForRequests: mysql2.Pool = await createDatabasePool();

enum DatabasePools {
  general,
  request,
}

async function getPoolConnection(forDatabasePool: DatabasePools): Promise<PoolConnection> {
  const databasePool = forDatabasePool === DatabasePools.request ? databasePoolForRequests : databasePoolForGeneral;
  return new Promise((resolve, reject) => {
    databasePool.getConnection(
      (error, connection) => {
        if (error !== undefined && error !== null) {
          // Error when attempting to get a connection from the pool
          reject(new HoundError(`Unable to get a pool connection for pool ${forDatabasePool}`, getPoolConnection, undefined, error));
        }
        else if (connection === undefined || connection === null) {
          // No error reported but no connection was returned
          reject(new HoundError(`Unable to get a pool connection for pool ${forDatabasePool}, but did not receive an error`, getPoolConnection, undefined, error));
        }
        else {
          // database queried successfully
          resolve(connection);
        }
      },
    );
  });
}

const REUSABLE_GENERAL_CONNECTION_MAX_ATTEMPTS = 2;

const FATAL_CONNECTION_ERROR_CODES = new Set([
  'PROTOCOL_CONNECTION_LOST',
  'PROTOCOL_ENQUEUE_AFTER_FATAL_ERROR',
  'PROTOCOL_ENQUEUE_AFTER_QUIT',
]);

const FATAL_CONNECTION_ERROR_MESSAGE_SUBSTRINGS = [
  'PROTOCOL_CONNECTION_LOST',
  'ECONNRESET',
  'Cannot enqueue Query after fatal error',
  'read ECONNRESET',
  'Cannot enqueue Query after invoking quit',
  'Cannot enqueue Handshake after invoking quit',
  'MySQL server has gone away',
  'Connection lost: The server closed the connection',
  'This socket has been ended by the other party',
  'write EPIPE',
  'Pool is closed',
];

let reusableGeneralConnection: PoolConnection | undefined;
let reusableGeneralConnectionCreationPromise: Promise<PoolConnection> | undefined;
let reusableGeneralConnectionQueue: Promise<void> = Promise.resolve();

function enqueueReusableGeneralConnectionTask<T>(task: () => Promise<T>): Promise<T> {
  const runTask = async (): Promise<T> => task();
  const taskPromise = reusableGeneralConnectionQueue.then(runTask);

  reusableGeneralConnectionQueue = taskPromise.then(() => undefined, () => undefined);

  return taskPromise;
}

function resetReusableGeneralConnectionQueryLog(connection: PoolConnection): void {
  const connectionWithLog: PoolConnection & { houndQueryLog?: SQLQueryLogEntry[] } = connection;

  if (connectionWithLog.houndQueryLog === undefined || connectionWithLog.houndQueryLog === null) {
    return;
  }

  connectionWithLog.houndQueryLog = [];
}

async function invalidateReusableGeneralConnection(destroy = true): Promise<void> {
  const currentQueue = reusableGeneralConnectionQueue;
  try {
    await currentQueue;
  }
  catch (queueError) {
    serverLogger.warn(`Reusable general connection queue finished with error: ${queueError instanceof Error ? queueError.message : queueError}`);
  }

  if (reusableGeneralConnection === undefined || reusableGeneralConnection === null) {
    return;
  }

  const connectionToDispose = reusableGeneralConnection;
  reusableGeneralConnection = undefined;

  try {
    if (destroy === true) {
      connectionToDispose.destroy();
    }
    else {
      connectionToDispose.release();
    }
  }
  catch (disposeError) {
    serverLogger.error(new HoundError('Unable to dispose reusable general connection', invalidateReusableGeneralConnection, undefined, disposeError).toJSON());
  }
}

function handleReusableGeneralConnectionError(connection: PoolConnection, error: unknown): void {
  serverLogger.error(
    new HoundError(
      `Reusable general connection emitted an error for thread ${connection.threadId}`,
      handleReusableGeneralConnectionError,
      undefined,
      error,
    ).toJSON(),
  );

  if (reusableGeneralConnection === connection) {
    invalidateReusableGeneralConnection().catch((invalidateError) => {
      serverLogger.error(
        new HoundError(
          'Unable to invalidate reusable general connection after emitted error',
          handleReusableGeneralConnectionError,
          undefined,
          invalidateError,
        ).toJSON(),
      );
    });
    return;
  }

  try {
    connection.destroy();
  }
  catch (disposeError) {
    serverLogger.error(
      new HoundError(
        'Unable to destroy reusable general connection after emitted error',
        handleReusableGeneralConnectionError,
        undefined,
        disposeError,
      ).toJSON(),
    );
  }
}

function isFatalConnectionError(error: unknown): boolean {
  if (error === undefined || error === null) {
    return false;
  }

  const maybeError = error as Partial<QueryError>;

  if (maybeError.fatal === true) {
    return true;
  }

  if (maybeError.code !== undefined && maybeError.code !== null) {
    if (FATAL_CONNECTION_ERROR_CODES.has(maybeError.code)) {
      return true;
    }
  }

  const message = maybeError.message ?? (error instanceof Error ? error.message : undefined);

  if (message === undefined || message === null) {
    return false;
  }

  return FATAL_CONNECTION_ERROR_MESSAGE_SUBSTRINGS.some((fatalSubstring) => message.includes(fatalSubstring));
}

async function getReusableGeneralConnection(): Promise<PoolConnection> {
  if (reusableGeneralConnection !== undefined && reusableGeneralConnection !== null) {
    return reusableGeneralConnection;
  }

  if (reusableGeneralConnectionCreationPromise === undefined || reusableGeneralConnectionCreationPromise === null) {
    reusableGeneralConnectionCreationPromise = getPoolConnection(DatabasePools.general);
  }

  try {
    const connection = await reusableGeneralConnectionCreationPromise;
    connection.once('error', (connectionError) => handleReusableGeneralConnectionError(connection, connectionError));
    reusableGeneralConnection = connection;
  }
  finally {
    reusableGeneralConnectionCreationPromise = undefined;
  }

  return reusableGeneralConnection;
}

async function useReusableGeneralConnection<T>(callback: (connection: PoolConnection) => Promise<T>): Promise<T> {
  const execute = async (attempt: number): Promise<T> => {
    let connection: PoolConnection | undefined;

    try {
      connection = await getReusableGeneralConnection();
    }
    catch (error) {
      if (isFatalConnectionError(error) === false || attempt + 1 >= REUSABLE_GENERAL_CONNECTION_MAX_ATTEMPTS) {
        throw error;
      }

      return execute(attempt + 1);
    }

    try {
      if (connection === undefined || connection === null) {
        throw new HoundError('Reusable general connection missing after acquisition', useReusableGeneralConnection);
      }

      return await callback(connection);
    }
    catch (error) {
      const fatalConnectionError = isFatalConnectionError(error);

      if (
        fatalConnectionError === true
        && connection !== undefined
        && connection !== null
        && reusableGeneralConnection !== undefined
        && reusableGeneralConnection === connection
      ) {
        try {
          connection.destroy();
        }
        catch (disposeError) {
          serverLogger.error(new HoundError('Unable to destroy reusable general connection after fatal error', useReusableGeneralConnection, undefined, disposeError).toJSON());
        }
        finally {
          reusableGeneralConnection = undefined;
        }
      }

      if (fatalConnectionError === true && attempt + 1 < REUSABLE_GENERAL_CONNECTION_MAX_ATTEMPTS) {
        return execute(attempt + 1);
      }

      throw error;
    }
    finally {
      if (connection !== undefined && connection !== null) {
        resetReusableGeneralConnectionQueryLog(connection);
      }
    }
  };

  return enqueueReusableGeneralConnectionTask(() => execute(0));
}

/**
* For a given DatabasePools, attempts to acquire a pool connection from the pool and attempts to run an arbitrary query on the pool.
* If this fails, the pool is ended and a new one is made.
*/
async function verifyDatabasePool(forDatabasePool: DatabasePools): Promise<void> {
  try {
    serverLogger.info(`verifyDatabasePool for ${forDatabasePool}`);

    const databaseConnection = await getPoolConnection(forDatabasePool);

    const { threadId } = databaseConnection;
    serverLogger.info(`\tTesting databaseConnection with threadId ${threadId}`);

    try {
      await databaseQuery(
        databaseConnection,
        `SELECT 1
      FROM users u
      LIMIT 1`,
      );
    }
    finally {
      databaseConnection.release();
    }

    serverLogger.info(`\tSuccessfully tested databaseConnection with threadId ${threadId}`);
  }
  catch (databaseConnectionError) {
    // Something failed, assume the pool is bad if it can't perform this simple task
    serverLogger.error(
      new HoundError(`\tUnable to getPoolConnection from ${forDatabasePool} and run an arbitrary databaseQuery`, verifyDatabasePool, undefined, databaseConnectionError).toJSON(),
    );

    // Recreate this bad pool
    try {
      // Destroy the old connections from the pool and assign the pool object to a new one
      switch (forDatabasePool) {
        case DatabasePools.general:
          await invalidateReusableGeneralConnection();
          databasePoolForGeneral.end();
          databasePoolForGeneral = await createDatabasePool();
          serverLogger.info(`\tSuccessfully re-created databasePoolForGeneral: ${databasePoolForGeneral}`);
          break;
        case DatabasePools.request:
          databasePoolForRequests.end();
          databasePoolForRequests = await createDatabasePool();
          serverLogger.info(`\tSuccessfully re-created databasePoolForRequests: ${databasePoolForRequests}`);
          break;
        default:
        // Nowhere to assign the new database pool, so end it
          break;
      }
    }
    catch (recreatePoolError) {
      serverLogger.error(new HoundError(`\tUnable to re-create the pool for ${forDatabasePool}`, verifyDatabasePool, undefined, recreatePoolError).toJSON());
    }

    return;
  }

  serverLogger.info(`\tVerified database pool ${forDatabasePool} for ${database}`);
}

/**
For all of the DatabasePools, runs verifyDatabasePool. This attempt to acquire a connection from the pool and do an arbitrary query.
If this fails, that pool is ended and a new one is constructed
*/
async function verifyDatabasePools(): Promise<void> {
  await verifyDatabasePool(DatabasePools.general);
  await verifyDatabasePool(DatabasePools.request);
}

// Attempts to gracefully end all of the database pools
async function endDatabasePools(): Promise<void> {
  await invalidateReusableGeneralConnection(false);

  await new Promise<void>((resolve) => {
    const numberOfEndsNeeded = 2;
    let numberOfEndsCompleted = 0;

    function checkForCompletion(): void {
      if (numberOfEndsCompleted === numberOfEndsNeeded) {
        serverLogger.info('Ended all of the pools');
        resolve();
      }
    }

    databasePoolForGeneral.end((error) => {
      if (error !== undefined && error !== null) {
        serverLogger.error(new HoundError('Unable to end databasePoolForGeneral', endDatabasePools, undefined, error).toJSON());
      }
      else {
        serverLogger.info('Successfully ended databasePoolForGeneral');
      }

      numberOfEndsCompleted += 1;
      checkForCompletion();
    });

    databasePoolForRequests.end((error) => {
      if (error !== undefined && error !== null) {
        serverLogger.error(new HoundError('Unable to end databasePoolForRequests', endDatabasePools, undefined, error).toJSON());
      }
      else {
        serverLogger.info('Successfully ended databasePoolForRequests');
      }

      numberOfEndsCompleted += 1;
      checkForCompletion();
    });
  });
}

export {
  DatabasePools,
  getPoolConnection,
  verifyDatabasePools,
  endDatabasePools,
  useReusableGeneralConnection,
};
