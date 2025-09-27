import { serverLogger } from './loggers.js';
import { useReusableGeneralConnection } from '../database/databaseConnections.js';
import { databaseQuery } from '../database/databaseQuery.js';
import { HoundError } from '../config/errors.js';
import { formatKnownString, formatUnknownString } from '../format/formatObject.js';
import { LENGTH } from '../config/constants.js';

function printServerError(houndError: HoundError): void {
  const readableError = houndError.toJSON();

  serverLogger.error(
    `\nPRINT SERVER ERROR FROM SOURCE FUNCTIONS: ${readableError.sourceFunctions}
    \nMESSAGE: ${readableError.message}
    \nCODE: ${readableError.code}
    \nSTACK: ${readableError.stack}
    \nDEBUG INFO: ${readableError.debugInfo}\n`,
  );
}

// Outputs response to the console and logs to database
async function logServerError(houndError: HoundError): Promise<void> {
  const readableError = houndError.toJSON();

  printServerError(houndError);

  try {
    // Run logging updates through the managed general connection so a single shared connection handles these writes sequentially.
    await useReusableGeneralConnection(async (generalConnection) => {
      await databaseQuery(
        generalConnection,
        `INSERT INTO previousServerErrors
      (
        errorDate,
        errorSourceFunctions,
        errorMessage,
        errorCode,
        errorStack,
        errorDebugInfo
        )
        VALUES (
          UTC_TIMESTAMP(3),
          ?,
          ?,
          ?,
          ?,
          ?
          )`,
        [
        // none, default value
          formatKnownString(readableError.sourceFunctions, LENGTH.ERROR.SOURCE_FUNCTIONS),
          formatKnownString(readableError.message, LENGTH.ERROR.MESSAGE),
          formatKnownString(readableError.code, LENGTH.ERROR.CODE),
          formatKnownString(readableError.stack, LENGTH.ERROR.STACK),
          formatUnknownString(readableError.debugInfo, LENGTH.ERROR.DEBUG_INFO),
        ],
      );
    });
  }
  catch (error) {
    printServerError(
      new HoundError(
        'logServerError could not insert error',
        logServerError,
        undefined,
        error,
      ),
    );
  }
}

export { logServerError };
