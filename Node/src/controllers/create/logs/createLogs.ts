import { type Queryable, type ResultSetHeader, databaseQuery } from '../../../main/database/databaseQuery.js';
import { LIMIT, LENGTH } from '../../../main/config/constants.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { type DogLogsRow, type NotYetCreatedDogLogsRow } from '../../../main/types/rows/DogLogsRow.js';
import { getAllLogsForDogUUID } from '../../get/logs/getLogs.js';
import { formatKnownString, formatUnknownString } from '../../../main/format/formatObject.js';
import { createMultipleLogAttributeValues } from './createLogAttributeValue.js';

/**
*  Queries the database to create a log. If the query is successful, then returns the logId.
*  If a problem is encountered, creates and throws custom error
*/
async function createSingleLog(databaseConnection: Queryable, log: NotYetCreatedDogLogsRow): Promise<number> {
  const notDeletedLogs = await getAllLogsForDogUUID(databaseConnection, log.dogUUID, false, undefined);

  // make sure that the user isn't creating too many logs
  if (notDeletedLogs.length >= LIMIT.NUMBER_OF_LOGS_PER_DOG) {
    throw new HoundError(`Dog log limit of ${LIMIT.NUMBER_OF_LOGS_PER_DOG} exceeded`, createSingleLog, ERROR_CODES.FAMILY.LIMIT.LOG_TOO_LOW);
  }

  const result = await databaseQuery<ResultSetHeader>(
    databaseConnection,
    `INSERT INTO dogLogs
      (
        logUUID,
        dogUUID,
        logStartDate, logEndDate, logNote, logActionTypeId, logCustomActionName,
        logUnitTypeId, logNumberOfLogUnits,
        logCreatedByReminderUUID,
        logCreated, logCreatedBy,
        logIsDeleted
        )
        VALUES (
          ?,
          ?,
          ?, ?, ?, ?, ?,
          ?, ?,
          ?,
          UTC_TIMESTAMP(3), ?,
          0,
          )`,
    [
      formatKnownString(log.logUUID, LENGTH.LOG.UUID),
      log.dogUUID,
      log.logStartDate, log.logEndDate, formatKnownString(log.logNote, LENGTH.LOG.NOTE), log.logActionTypeId, formatKnownString(log.logCustomActionName, LENGTH.LOG.CUSTOM_ACTION_NAME),
      log.logUnitTypeId, log.logNumberOfLogUnits,
      formatUnknownString(log.logCreatedByReminderUUID, LENGTH.LOG.UUID),
      log.logCreatedBy,
      // none, default values
    ],
  );

  const attributeValues = (log.logAttributeValues ?? []);
  if (attributeValues.length > 0) {
    await createMultipleLogAttributeValues(databaseConnection, attributeValues);
  }

  return result.insertId;
}

/**
 * Queries the database to create multiple logs. If the query is successful, then returns
 * the created logs. If a problem is encountered, creates and throws custom error
 */
async function createMultipleLogs(
  databaseConnection: Queryable,
  logs: NotYetCreatedDogLogsRow[],
): Promise<DogLogsRow[]> {
  const promises: Promise<number>[] = [];
  logs.forEach((log) => {
    promises.push(createSingleLog(databaseConnection, log));
  });

  const logIds = await Promise.all(promises);

  const someLog = logs.safeIndex(0);
  if (someLog === undefined || someLog === null) {
    return [];
  }

  const notDeletedLogs = await getAllLogsForDogUUID(databaseConnection, someLog.dogUUID, false);
  const notDeletedReturnLogs = notDeletedLogs.filter((logFromDatabase) => logIds.includes(logFromDatabase.logId));

  return notDeletedReturnLogs;
}

export { createSingleLog, createMultipleLogs };
