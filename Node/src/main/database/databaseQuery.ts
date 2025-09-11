import { type ResultSetHeader, type RowDataPacket } from 'mysql2';
import { HoundError } from '../config/errors.js';
import { type Queryable } from '../types/Queryable.js';
import { serverLogger } from '../logging/loggers.js';
import { ENV } from '../config/env.js';

// Define the 'impossible' type to force callers to specify a type parameter for the function.
// type MustSpecifyType<T> = T & { __mustSpecifyType__: void };
export type SQLPrimitiveType = (string | number | boolean | Date | null | undefined);

type SQLQueryLogEntry = {
  sql: string;
  durationMs: number;
};

// Maximum number of times to retry a query if a transient database error occurs
const DEADLOCK_MAX_RETRY_ATTEMPTS = 3;
// MySQL error codes that represent transient locking issues
const DEADLOCK_ERROR_CODES = new Set(['ER_LOCK_DEADLOCK', 'ER_LOCK_WAIT_TIMEOUT']);
// Numeric MySQL error codes for the same transient locking issues
const DEADLOCK_ERROR_NUMBERS = new Set([1213, 1205]);
// SQLSTATE codes for locking issues
const DEADLOCK_SQL_STATES = new Set(['40001']);
const DEADLOCK_RETRY_DELAY_MS = 20;
const DEADLOCK_RETRY_JITTER_MS = 20;

/**
 * Queries the database with the given sqlString. If a databaseConnection is provided, then uses that databaseConnection, otherwise uses the databaseConnectionForGeneral.
 * The generic type <T> is mandatory to specify when calling this function to ensure the type of the returned data is known.
 */
const databaseQuery = <T>(
  databaseConnection: Queryable,
  forSQLString: string,
  // couple of accepted formats
  // WHERE x = ? OR y = ? OR z = ?  -> [ 1, 'abc' ]
  // WHERE x IN ? OR y = ?          -> [ [1, 2, 3], 'abc' ]
  // INSERT (x, y) VALUES ?         -> [ [[1, 2], [3, 4]] ]
  forSQLVars: (SQLPrimitiveType | SQLPrimitiveType[] | SQLPrimitiveType[][])[] = [],
): Promise<T> => {
  // Remove all newlines remove all carriage returns
  // Then makes all >1 length spaces into 1 length spaces
  // Then if it find a common SQL syntax error ( a comma before a closing parenthesis '  ..., reminderUUID, ) VALUES (...  ' ), it fixes it
  const SQLString = forSQLString.replace(/\r?\n|\r/g, '').replace(/\s+/g, ' ').replace(/,\s*\)/g, ')');

  const SQLVars = forSQLVars.map((variable) => {
    if (variable === undefined || variable === null) {
      return null;
    }
    return variable;
  });

  const attemptQuery = (attempt: number, resolve: (value: T) => void, reject: (reason?: unknown) => void): void => {
    const startTime = Date.now();
    databaseConnection.query(
      { sql: SQLString, values: SQLVars, timeout: ENV.DB_STATEMENT_TIMEOUT_SEC * 1000 },
      (error, result) => {
        const durationMs = Date.now() - startTime;
        const connectionWithLog: Queryable & { houndQueryLog?: SQLQueryLogEntry[] } = databaseConnection;
        connectionWithLog.houndQueryLog = connectionWithLog.houndQueryLog ?? [];
        connectionWithLog.houndQueryLog.push({ sql: SQLString, durationMs });

        if (error !== undefined && error !== null) {
          const isDeadlock = DEADLOCK_ERROR_CODES.has(error.code ?? '')
            || DEADLOCK_ERROR_NUMBERS.has(error.errno ?? 0)
            || DEADLOCK_SQL_STATES.has(error.sqlState ?? '');
          if (isDeadlock && attempt < DEADLOCK_MAX_RETRY_ATTEMPTS) {
            const jitter = Math.floor(Math.random() * DEADLOCK_RETRY_JITTER_MS);
            const delay = DEADLOCK_RETRY_DELAY_MS + jitter;
            serverLogger.warn(
              `Retryable database error (${error.code}). Retrying query (attempt ${attempt + 1} of ${DEADLOCK_MAX_RETRY_ATTEMPTS}) in ${delay}ms.`,
            );
            setTimeout(() => attemptQuery(attempt + 1, resolve, reject), delay);
            return;
          }

          serverLogger.debug(`Error querying database: ${error}\n\n SQLString: ${SQLString}\n\nSQLVariables: ${JSON.stringify(SQLVars)}`);
          reject(new HoundError(undefined, databaseQuery, undefined, error));
          return;
        }

        if (result === undefined || result === null) {
          serverLogger.debug(`Error querying database: ${error}\n\n SQLString: ${SQLString}\n\nSQLVariables: ${JSON.stringify(SQLVars)}`);
          reject(new HoundError(undefined, databaseQuery, undefined, error));
        }
        else {
          resolve(result as T);
        }
      },
    );
  };

  return new Promise<T>((resolve, reject) => {
    attemptQuery(0, resolve, reject);
  });
};

export {
  type Queryable, type ResultSetHeader, type RowDataPacket, databaseQuery, type SQLQueryLogEntry,
};
