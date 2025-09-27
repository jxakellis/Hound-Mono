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

const GENERAL_CONNECTION_HEALTH_CHECK_QUERY = 'SELECT 1 FROM users u LIMIT 1';

// CREATE DATABASE CONNECTIONS
async function createDatabasePool(connectionLimit: number): Promise<mysql2.Pool> {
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
      // The maximum number of connections to create at once.
      connectionLimit,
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
      GENERAL_CONNECTION_HEALTH_CHECK_QUERY,
    );

    return databasePool;
  }
  catch (error) {
    // Make sure to clean up and end the newly created pool connection since it is unusable
    databasePool?.end();
    throw new HoundError('Unable to createDatabasePool', createDatabasePool, undefined, error);
  }
}

let databasePoolForGeneral: mysql2.Pool = await createDatabasePool(ENV.DB_GENERAL_POOL_CONN_LIMIT);
let databasePoolForRequests: mysql2.Pool = await createDatabasePool(ENV.DB_REQUEST_POOL_CONN_LIMIT);

enum DatabasePools {
  general,
  request,
}

async function getPoolConnection(
  forDatabasePool: DatabasePools,
): Promise<PoolConnection> {
  const databasePool = forDatabasePool === DatabasePools.request ? databasePoolForRequests : databasePoolForGeneral;

  return new Promise((resolve, reject) => {
    databasePool.getConnection(
      (error, connection) => {
        if (error !== undefined && error !== null) {
          reject(new HoundError(`Unable to get a pool connection for pool ${forDatabasePool}`, getPoolConnection, undefined, error));
        }
        else if (connection === undefined || connection === null) {
          reject(new HoundError(`Pool ${forDatabasePool} returned no connection and no error`, getPoolConnection));
        }
        else {
          resolve(connection);
        }
      },
    );
  });
}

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

type ManagedGeneralConnectionStatus = 'creating' | 'available' | 'in-use' | 'validating' | 'disposed';

type ManagedGeneralConnection = {
  connection: PoolConnection;
  status: ManagedGeneralConnectionStatus;
  lastReleasedAtMs: number;
  lastValidatedAtMs: number;
  healthCheckTimer?: NodeJS.Timeout;
  errorListener: (error: unknown) => void;
};

type GeneralConnectionWaiter = {
  resolve: (managed: ManagedGeneralConnection) => void;
  reject: (error: unknown) => void;
};

type DeliverOutcome = {
  shouldDispose: boolean;
  destroyOnDispose: boolean;
  deliveredToWaiter: boolean;
  queuedForReuse: boolean;
};

const generalConnectionState: {
  available: ManagedGeneralConnection[];
  inUse: Set<ManagedGeneralConnection>;
  waiters: GeneralConnectionWaiter[];
  pendingCreations: number;
  isShuttingDown: boolean;
  destroyOnShutdown: boolean;
} = {
  available: [],
  inUse: new Set<ManagedGeneralConnection>(),
  waiters: [],
  pendingCreations: 0,
  isShuttingDown: false,
  destroyOnShutdown: true,
};

let generalConnectionStateQueue: Promise<void> = Promise.resolve();

const activeGeneralConnectionUsages = new Set<Promise<void>>();

function enqueueGeneralConnectionStateTask<T>(task: () => Promise<T> | T): Promise<T> {
  const runTask = async (): Promise<T> => task();
  const taskPromise = generalConnectionStateQueue.then(runTask, runTask);

  generalConnectionStateQueue = taskPromise.then(() => undefined, () => undefined);

  return taskPromise;
}

function resetReusableGeneralConnectionQueryLog(connection: PoolConnection): void {
  const connectionWithLog: PoolConnection & { houndQueryLog?: SQLQueryLogEntry[] } = connection;

  if (connectionWithLog.houndQueryLog === undefined || connectionWithLog.houndQueryLog === null) {
    return;
  }

  connectionWithLog.houndQueryLog = [];
}

function clearGeneralConnectionHealthCheck(managed: ManagedGeneralConnection): void {
  if (managed.healthCheckTimer === undefined || managed.healthCheckTimer === null) {
    return;
  }

  clearTimeout(managed.healthCheckTimer);
  // eslint-disable-next-line no-param-reassign -- Clearing the health check timer reference on the managed connection.
  managed.healthCheckTimer = undefined;
}

async function disposeManagedGeneralConnection(managed: ManagedGeneralConnection, destroy: boolean): Promise<void> {
  const managedConnection = managed;

  const alreadyDisposed = await enqueueGeneralConnectionStateTask(async () => {
    if (managedConnection.status === 'disposed') {
      return true;
    }

    if (managedConnection.status === 'available') {
      const connectionIndex = generalConnectionState.available.indexOf(managedConnection);

      if (connectionIndex !== -1) {
        generalConnectionState.available.splice(connectionIndex, 1);
      }
    }
    else if (managedConnection.status === 'in-use') {
      generalConnectionState.inUse.delete(managedConnection);
    }

    // eslint-disable-next-line no-param-reassign -- Marking the managed connection as disposed to prevent further reuse.
    managedConnection.status = 'disposed';

    return false;
  });

  if (alreadyDisposed === true) {
    return;
  }

  clearGeneralConnectionHealthCheck(managedConnection);
  managedConnection.connection.removeListener('error', managedConnection.errorListener);

  try {
    if (destroy === true) {
      managedConnection.connection.destroy();
    }
    else {
      managedConnection.connection.release();
    }
  }
  catch (disposeError) {
    serverLogger.error(new HoundError('Unable to dispose reusable general connection', disposeManagedGeneralConnection, undefined, disposeError).toJSON());
  }
}

async function validateManagedGeneralConnection(managed: ManagedGeneralConnection): Promise<void> {
  const managedConnection = managed;

  await databaseQuery(
    managedConnection.connection,
    GENERAL_CONNECTION_HEALTH_CHECK_QUERY,
  );

  resetReusableGeneralConnectionQueryLog(managedConnection.connection);

  const now = Date.now();
  // eslint-disable-next-line no-param-reassign -- Tracking validation time for the reusable connection instance.
  managedConnection.lastValidatedAtMs = now;
  // eslint-disable-next-line no-param-reassign -- Tracking the most recent release timestamp for idle detection.
  managedConnection.lastReleasedAtMs = now;
}

async function deliverManagedGeneralConnection(managed: ManagedGeneralConnection): Promise<DeliverOutcome> {
  const managedConnection = managed;

  return enqueueGeneralConnectionStateTask(async () => {
    if (generalConnectionState.isShuttingDown === true) {
      return ({
        shouldDispose: true,
        destroyOnDispose: generalConnectionState.destroyOnShutdown,
        deliveredToWaiter: false,
        queuedForReuse: false,
      } satisfies DeliverOutcome);
    }

    if (generalConnectionState.waiters.length > 0) {
      const waiter = generalConnectionState.waiters.shift();

      if (waiter !== undefined) {
        generalConnectionState.inUse.add(managedConnection);
        // eslint-disable-next-line no-param-reassign -- Marking the managed connection as in-use while it is handed to a waiter.
        managedConnection.status = 'in-use';
        waiter.resolve(managedConnection);
      }

      return ({
        shouldDispose: false,
        destroyOnDispose: false,
        deliveredToWaiter: true,
        queuedForReuse: false,
      } satisfies DeliverOutcome);
    }

    // eslint-disable-next-line no-param-reassign -- Marking the managed connection as available for reuse.
    managedConnection.status = 'available';
    generalConnectionState.available.push(managedConnection);

    return ({
      shouldDispose: false,
      destroyOnDispose: false,
      deliveredToWaiter: false,
      queuedForReuse: true,
    } satisfies DeliverOutcome);
  });
}

function scheduleGeneralConnectionHealthCheck(managed: ManagedGeneralConnection): void {
  if (ENV.DB_GENERAL_POOL_CONN_VALIDATION_INTERVAL_MS <= 0) {
    return;
  }

  const managedConnection = managed;

  clearGeneralConnectionHealthCheck(managedConnection);

  const timer = setTimeout(() => {
    // eslint-disable-next-line no-use-before-define -- Performs the health check before re-scheduling.
    performGeneralConnectionHealthCheck(managedConnection)
      .then(() => enqueueGeneralConnectionStateTask(async () => {
        if (
          generalConnectionState.isShuttingDown === true
          || managedConnection.status !== 'available'
        ) {
          return;
        }

        scheduleGeneralConnectionHealthCheck(managedConnection);
      }))
      .catch((healthCheckError) => {
        serverLogger.error(new HoundError('Reusable general connection health check scheduling failed', scheduleGeneralConnectionHealthCheck, undefined, healthCheckError).toJSON());
      });
  }, ENV.DB_GENERAL_POOL_CONN_VALIDATION_INTERVAL_MS);

  timer.unref?.();
  // eslint-disable-next-line no-param-reassign -- Storing the active health check timer on the managed connection.
  managedConnection.healthCheckTimer = timer;
}

function initializeManagedGeneralConnection(connection: PoolConnection): ManagedGeneralConnection {
  const now = Date.now();

  const managed: ManagedGeneralConnection = {
    connection,
    status: 'creating',
    lastReleasedAtMs: now,
    lastValidatedAtMs: now,
    errorListener: () => undefined,
  };

  const errorListener = (connectionError: unknown): void => {
    // eslint-disable-next-line no-use-before-define -- The handler is defined later to keep related helpers grouped.
    handleManagedGeneralConnectionError(managed, connectionError);
  };

  managed.errorListener = errorListener;
  connection.on('error', errorListener);

  return managed;
}

async function createManagedGeneralConnection(): Promise<void> {
  let connection: (PoolConnection | undefined);

  try {
    connection = await getPoolConnection(DatabasePools.general);
  }
  catch (creationError) {
    serverLogger.warn(
      new HoundError(
        'Unable to create reusable general connection; retrying with a fresh connection',
        createManagedGeneralConnection,
        undefined,
        creationError,
      ).toJSON(),
    );
  }
  finally {
    await enqueueGeneralConnectionStateTask(async () => {
      generalConnectionState.pendingCreations = Math.max(0, generalConnectionState.pendingCreations - 1);
    });
  }

  if (connection === undefined || connection === null) {
    // eslint-disable-next-line no-use-before-define -- Ensures future creation attempts when this attempt fails.
    ensureGeneralConnectionCapacity();
    return;
  }

  const managed = initializeManagedGeneralConnection(connection);

  const outcome = await deliverManagedGeneralConnection(managed);

  if (outcome.shouldDispose === true) {
    await disposeManagedGeneralConnection(managed, outcome.destroyOnDispose);
    // eslint-disable-next-line no-use-before-define -- Replace disposed connections to maintain the target pool size.
    ensureGeneralConnectionCapacity();
    return;
  }

  if (outcome.queuedForReuse === true) {
    scheduleGeneralConnectionHealthCheck(managed);
  }
}

function ensureGeneralConnectionCapacity(): void {
  enqueueGeneralConnectionStateTask(async () => {
    if (generalConnectionState.isShuttingDown === true) {
      return;
    }

    const totalConnections = generalConnectionState.available.length
      + generalConnectionState.inUse.size
      + generalConnectionState.pendingCreations;

    const connectionsToCreate = Math.max(0, ENV.DB_GENERAL_POOL_CONN_LIMIT - totalConnections);

    for (let index = 0; index < connectionsToCreate; index += 1) {
      generalConnectionState.pendingCreations += 1;
      createManagedGeneralConnection().catch((creationError) => {
        serverLogger.warn(
          new HoundError(
            'Reusable general connection creation failed; re-attempting to replace the connection',
            ensureGeneralConnectionCapacity,
            undefined,
            creationError,
          ).toJSON(),
        );
      });
    }
  }).catch((taskError) => {
    serverLogger.error(new HoundError('Unable to ensure reusable general connection capacity', ensureGeneralConnectionCapacity, undefined, taskError).toJSON());
  });
}

// eslint-disable-next-line no-use-before-define -- Helper references are declared later in the file.
function handleManagedGeneralConnectionError(managed: ManagedGeneralConnection, error: unknown): void {
  const managedConnection = managed;
  const warningMessage = [
    `Reusable general connection emitted an error for thread ${managedConnection.connection.threadId}; disposing and replacing the connection.`,
    'The underlying operation will be retried when possible.',
  ].join(' ');

  serverLogger.warn(
    new HoundError(
      warningMessage,
      handleManagedGeneralConnectionError,
      undefined,
      error,
    ).toJSON(),
  );

  disposeManagedGeneralConnection(managedConnection, true)
    .then(() => {
      ensureGeneralConnectionCapacity();
    });
}

async function performGeneralConnectionHealthCheck(managed: ManagedGeneralConnection): Promise<void> {
  const managedConnection = managed;

  const shouldValidate = await enqueueGeneralConnectionStateTask(async () => {
    if (generalConnectionState.isShuttingDown === true) {
      return false;
    }

    if (managedConnection.status !== 'available') {
      return false;
    }

    const connectionIndex = generalConnectionState.available.indexOf(managedConnection);

    if (connectionIndex === -1) {
      return false;
    }

    generalConnectionState.available.splice(connectionIndex, 1);
    // eslint-disable-next-line no-param-reassign -- Flagging the managed connection as validating to avoid concurrent use during the health check.
    managedConnection.status = 'validating';

    return true;
  });

  if (shouldValidate === false) {
    return;
  }

  try {
    clearGeneralConnectionHealthCheck(managedConnection);
    await validateManagedGeneralConnection(managedConnection);

    const outcome = await deliverManagedGeneralConnection(managedConnection);

    if (outcome.shouldDispose === true) {
      await disposeManagedGeneralConnection(managedConnection, outcome.destroyOnDispose);
      ensureGeneralConnectionCapacity();
      return;
    }

    if (outcome.queuedForReuse === true) {
      scheduleGeneralConnectionHealthCheck(managedConnection);
    }
  }
  catch (healthCheckError) {
    handleManagedGeneralConnectionError(managedConnection, healthCheckError);
  }
}

async function ensureManagedGeneralConnectionFresh(managed: ManagedGeneralConnection): Promise<void> {
  if (generalConnectionState.isShuttingDown === true) {
    throw new HoundError('Reusable general connections are currently unavailable', ensureManagedGeneralConnectionFresh);
  }

  const managedConnection = managed;
  const now = Date.now();

  if (
    ENV.DB_GENERAL_POOL_CONN_MAX_IDLE_MS > 0
    && now - managedConnection.lastReleasedAtMs >= ENV.DB_GENERAL_POOL_CONN_MAX_IDLE_MS
  ) {
    throw new HoundError(
      `Reusable general connection ${managedConnection.connection.threadId} stale after ${now - managedConnection.lastReleasedAtMs}ms`,
      ensureManagedGeneralConnectionFresh,
    );
  }

  if (
    ENV.DB_GENERAL_POOL_CONN_VALIDATION_INTERVAL_MS > 0
    && now - managedConnection.lastValidatedAtMs >= ENV.DB_GENERAL_POOL_CONN_VALIDATION_INTERVAL_MS
  ) {
    await validateManagedGeneralConnection(managedConnection);
  }
}

async function acquireManagedGeneralConnection(): Promise<ManagedGeneralConnection> {
  const shuttingDown = await enqueueGeneralConnectionStateTask(async () => generalConnectionState.isShuttingDown);

  if (shuttingDown === true) {
    throw new HoundError('Reusable general connections are currently unavailable', acquireManagedGeneralConnection);
  }

  ensureGeneralConnectionCapacity();

  const managed = await new Promise<ManagedGeneralConnection>((resolve, reject) => {
    enqueueGeneralConnectionStateTask(async () => {
      if (generalConnectionState.isShuttingDown === true) {
        reject(new HoundError('Reusable general connections are currently unavailable', acquireManagedGeneralConnection));
        return;
      }

      const existingConnection = generalConnectionState.available.shift();

      if (existingConnection !== undefined) {
        generalConnectionState.inUse.add(existingConnection);
        existingConnection.status = 'in-use';
        clearGeneralConnectionHealthCheck(existingConnection);
        resolve(existingConnection);
        return;
      }

      // Enforce a waiter queue limit for the reusable general pool
      const qLimit = ENV.DB_POOL_QUEUE_LIMIT ?? 0;
      if (qLimit > 0 && generalConnectionState.waiters.length >= qLimit) {
        reject(new HoundError(
          `Reusable general connection queue limit of ${qLimit} reached`,
          acquireManagedGeneralConnection,
        ));
        return;
      }

      generalConnectionState.waiters.push({ resolve, reject });
    }).catch((error) => reject(error));
  });

  try {
    await ensureManagedGeneralConnectionFresh(managed);
    return managed;
  }
  catch (acquireError) {
    if (acquireError instanceof HoundError) {
      if (acquireError.message.includes('stale')) {
        serverLogger.info(`Reusable general connection ${managed.connection.threadId} stale; recreating connection`);
      }
      else {
        serverLogger.warn(
          new HoundError(
            'Reusable general connection failed freshness validation; replacing connection',
            acquireManagedGeneralConnection,
            undefined,
            acquireError,
          ).toJSON(),
        );
      }
    }
    else {
      serverLogger.warn(
        new HoundError(
          'Reusable general connection failed freshness validation with unknown error; replacing connection',
          acquireManagedGeneralConnection,
          undefined,
          acquireError,
        ).toJSON(),
      );
    }

    await disposeManagedGeneralConnection(managed, true);
    ensureGeneralConnectionCapacity();
    return acquireManagedGeneralConnection();
  }
}

async function releaseManagedGeneralConnection(managed: ManagedGeneralConnection): Promise<void> {
  const managedConnection = managed;

  resetReusableGeneralConnectionQueryLog(managedConnection.connection);
  clearGeneralConnectionHealthCheck(managedConnection);

  // eslint-disable-next-line no-param-reassign -- Recording when this managed connection was returned for reuse.
  managedConnection.lastReleasedAtMs = Date.now();

  await enqueueGeneralConnectionStateTask(async () => {
    if (managedConnection.status !== 'in-use') {
      return;
    }

    generalConnectionState.inUse.delete(managedConnection);
    // eslint-disable-next-line no-param-reassign -- Returning the managed connection to the available pool.
    managedConnection.status = 'available';
  });

  const outcome = await deliverManagedGeneralConnection(managedConnection);

  if (outcome.shouldDispose === true) {
    await disposeManagedGeneralConnection(managedConnection, outcome.destroyOnDispose);
    ensureGeneralConnectionCapacity();
    return;
  }

  if (outcome.queuedForReuse === true) {
    scheduleGeneralConnectionHealthCheck(managedConnection);
  }
}

async function invalidateReusableGeneralConnections(destroy = true): Promise<void> {
  await Promise.all([...activeGeneralConnectionUsages]);

  const { connectionsToDispose, waitersToReject } = await enqueueGeneralConnectionStateTask(async () => {
    generalConnectionState.isShuttingDown = true;
    generalConnectionState.destroyOnShutdown = destroy;

    const waiters = [...generalConnectionState.waiters];
    generalConnectionState.waiters = [];

    const connections = [
      ...generalConnectionState.available,
      ...generalConnectionState.inUse,
    ];

    generalConnectionState.available = [];
    generalConnectionState.inUse.clear();

    return {
      connectionsToDispose: connections,
      waitersToReject: waiters,
    };
  });

  const invalidateError = new HoundError('Reusable general connections invalidated', invalidateReusableGeneralConnections);

  waitersToReject.forEach((waiter) => {
    waiter.reject(invalidateError);
  });

  await Promise.all(connectionsToDispose.map(async (managed) => {
    await disposeManagedGeneralConnection(managed, destroy);
  }));
}

async function resumeReusableGeneralConnectionManagement(): Promise<void> {
  await enqueueGeneralConnectionStateTask(async () => {
    generalConnectionState.isShuttingDown = false;
    generalConnectionState.destroyOnShutdown = true;
  });

  ensureGeneralConnectionCapacity();
}

await resumeReusableGeneralConnectionManagement();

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

async function useRequestConnection(): Promise<PoolConnection> {
  return getPoolConnection(DatabasePools.request);
}

async function useGeneralConnection<T>(callback: (connection: PoolConnection) => Promise<T>): Promise<T> {
  const REUSABLE_GENERAL_CONNECTION_MAX_ATTEMPTS = 2;

  let usageCompleteResolve: (() => void) | undefined;

  const usageComplete = new Promise<void>((resolve) => {
    usageCompleteResolve = resolve;
  });

  activeGeneralConnectionUsages.add(usageComplete);

  const execute = async (attempt: number): Promise<T> => {
    const managedConnection = await acquireManagedGeneralConnection();
    let releaseRequired = true;

    try {
      return await callback(managedConnection.connection);
    }
    catch (error) {
      const fatalConnectionError = isFatalConnectionError(error);

      if (fatalConnectionError === true) {
        releaseRequired = false;
        const { threadId } = managedConnection.connection;
        await disposeManagedGeneralConnection(managedConnection, true);
        ensureGeneralConnectionCapacity();

        if (attempt + 1 < REUSABLE_GENERAL_CONNECTION_MAX_ATTEMPTS) {
          return execute(attempt + 1);
        }

        serverLogger.error(
          new HoundError(
            `Reusable general connection ${threadId} failed to recover from a fatal error`,
            useGeneralConnection,
            undefined,
            error,
          ).toJSON(),
        );
      }

      throw error;
    }
    finally {
      if (releaseRequired === true) {
        try {
          await releaseManagedGeneralConnection(managedConnection);
        }
        catch (releaseError) {
          serverLogger.error(new HoundError('Unable to release reusable general connection', useGeneralConnection, undefined, releaseError).toJSON());
        }
      }
    }
  };

  try {
    return await execute(0);
  }
  finally {
    activeGeneralConnectionUsages.delete(usageComplete);
    usageCompleteResolve?.();
  }
}

/**
* For a given DatabasePools, attempts to acquire a pool connection from the pool and attempts to run an arbitrary query on the pool.
* If this fails, the pool is ended and a new one is made.
*/
async function verifyDatabasePool(forDatabasePool: DatabasePools): Promise<void> {
  try {
    serverLogger.info(`verifyDatabasePool for ${forDatabasePool}`);

    switch (forDatabasePool) {
      case DatabasePools.general:
        await useGeneralConnection(async (generalConnection) => {
          const { threadId } = generalConnection;
          serverLogger.info(`\tTesting general reusable connection with threadId ${threadId}`);

          await databaseQuery(
            generalConnection,
            GENERAL_CONNECTION_HEALTH_CHECK_QUERY,
          );

          serverLogger.info(`\tSuccessfully tested general reusable connection with threadId ${threadId}`);
        });
        break;
      case DatabasePools.request: {
        const requestConnection = await getPoolConnection(DatabasePools.request);

        const { threadId } = requestConnection;
        serverLogger.info(`\tTesting request pool connection with threadId ${threadId}`);

        try {
          await databaseQuery(
            requestConnection,
            GENERAL_CONNECTION_HEALTH_CHECK_QUERY,
          );
        }
        finally {
          requestConnection.release();
        }

        serverLogger.info(`\tSuccessfully tested request pool connection with threadId ${threadId}`);
        break;
      }
      default:
        throw new HoundError(`Unsupported database pool ${forDatabasePool}`, verifyDatabasePool);
    }
  }
  catch (databaseConnectionError) {
    // Something failed, assume the pool is bad if it can't perform this simple task
    serverLogger.warn(
      new HoundError(
        `\tUnable to verify database pool ${forDatabasePool}; attempting to recreate the pool`,
        verifyDatabasePool,
        undefined,
        databaseConnectionError,
      ).toJSON(),
    );

    // Recreate this bad pool
    try {
      // Destroy the old connections from the pool and assign the pool object to a new one
      switch (forDatabasePool) {
        case DatabasePools.general:
          await invalidateReusableGeneralConnections();
          databasePoolForGeneral.end();
          databasePoolForGeneral = await createDatabasePool(ENV.DB_GENERAL_POOL_CONN_LIMIT);
          await resumeReusableGeneralConnectionManagement();
          serverLogger.info(`\tSuccessfully re-created databasePoolForGeneral: ${databasePoolForGeneral}`);
          break;
        case DatabasePools.request:
          databasePoolForRequests.end();
          databasePoolForRequests = await createDatabasePool(ENV.DB_REQUEST_POOL_CONN_LIMIT);
          serverLogger.info(`\tSuccessfully re-created databasePoolForRequests: ${databasePoolForRequests}`);
          break;
        default:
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
For all of the DatabasePools, runs verifyDatabasePool. This attempts to acquire a connection from the pool and do an arbitrary query.
If this fails, that pool is ended and a new one is constructed
*/
async function verifyDatabasePools(): Promise<void> {
  await verifyDatabasePool(DatabasePools.general);
  await verifyDatabasePool(DatabasePools.request);
}

// Attempts to gracefully end all of the database pools
async function endDatabasePools(): Promise<void> {
  await invalidateReusableGeneralConnections(false);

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
  verifyDatabasePools,
  endDatabasePools,
  useRequestConnection,
  useGeneralConnection,
};
