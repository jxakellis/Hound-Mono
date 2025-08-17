import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { type NotYetUpdatedDogLogsRow } from '../../../main/types/rows/DogLogsRow.js';
import { formatKnownString } from '../../../main/format/formatObject.js';
import { getLogForLogUUID } from '../../get/logs/getLogs.js';
import { createMultipleLogLikes } from '../../create/logs/createLogLike.js';
import { deleteMultipleLogLikes } from '../../delete/logs/deleteLogLike.js';
import { findDogLogAttributeDiff } from '../../../main/types/rows/DogLogAttributeValueRow.js';
import { createMultipleLogAttributeValues } from '../../../controllers/create/logs/createLogAttributeValue.js';
import { updateMultipleLogAttributeValues } from './updateLogAttributeValue.js';
import { deleteMultipleLogAttributeValues } from '../../../controllers/delete/logs/deleteLogAttributeValue.js';
import { LENGTH } from '../../../main/config/constants.js';

/**
 *  Queries the database to update a log. If the query is successful, then returns
 *  If a problem is encountered, creates and throws custom error
 */
async function updateLogForLog(databaseConnection: Queryable, log: NotYetUpdatedDogLogsRow): Promise<void> {
  const userId = log.logLastModifiedBy;
  const existingLog = await getLogForLogUUID(databaseConnection, log.logUUID, false);

  if (existingLog === undefined) {
    throw new HoundError('No log found or invalid permissions', updateLogForLog, ERROR_CODES.VALUE.MISSING);
  }
  if (userId === undefined) {
    throw new HoundError('No user found or invalid permissions', updateLogForLog, ERROR_CODES.VALUE.MISSING);
  }

  const oldLikeUserIds = existingLog.logLikedByUserIds;
  const newLikeUserIds = log.logLikedByUserIds;

  const addedLikeUserIds = newLikeUserIds.filter((id) => !oldLikeUserIds.includes(id));
  const removedLikeUserIds = oldLikeUserIds.filter((id) => !newLikeUserIds.includes(id));

  // If any likes are added or removed, ensure only the current user is modifying their own like
  if ((addedLikeUserIds.length > 0 || removedLikeUserIds.length > 0)
      && (addedLikeUserIds.some((id) => id !== userId) || removedLikeUserIds.some((id) => id !== userId))
  ) {
    throw new HoundError(
      'Attempted to modify log likes for users other than yourself',
      updateLogForLog,
      ERROR_CODES.PERMISSION.NO.LOG,
    );
  }

  const firstBatchPromises: Promise<void>[] = [
    databaseQuery(
      databaseConnection,
      `UPDATE dogLogs
    SET 
    logStartDate = ?, logEndDate = ?,
    logActionTypeId = ?, logCustomActionName = ?,
    logNote = ?, logUnitTypeId = ?, logNumberOfLogUnits = ?,
    logLastModified = UTC_TIMESTAMP(3),
    logLastModifiedBy = ?
    WHERE logUUID = ?`,
      [
        log.logStartDate, log.logEndDate,
        log.logActionTypeId, formatKnownString(log.logCustomActionName, LENGTH.LOG.CUSTOM_ACTION_NAME),
        formatKnownString(log.logNote, LENGTH.LOG.NOTE), log.logUnitTypeId, log.logNumberOfLogUnits,
        // logCreatedByReminderUUID can't be updated once the reminder is created
        // none, default values
        log.logLastModifiedBy,
        log.logUUID,
      ],
    ),
  ];

  if (addedLikeUserIds.length > 0) {
    firstBatchPromises.push(
      createMultipleLogLikes(
        databaseConnection,
        addedLikeUserIds.map((addedLikeUserId) => ({
          logUUID: log.logUUID,
          userId: addedLikeUserId,
        })),
      ),
    );
  }
  if (removedLikeUserIds.length > 0) {
    firstBatchPromises.push(
      deleteMultipleLogLikes(
        databaseConnection,
        removedLikeUserIds.map((removedLikeUserId) => ({
          logUUID: log.logUUID,
          userId: removedLikeUserId,
        })),
      ),
    );
  }

  await Promise.all(firstBatchPromises);

  const secondBatchPromises: Promise<void>[] = [];
  // We CANT update logAttributeValues until the log itself is updated. this is because the trigger for logAttributeValues update will reject the update unless the existing log's action matches the attributes we're trying to add/update
  const { toCreate, toUpdate, toDeleteIds } = findDogLogAttributeDiff(
    existingLog.logAttributeValues,
    log.logAttributeValues,
    log.logUUID,
  );

  if (toCreate.length > 0) {
    secondBatchPromises.push(createMultipleLogAttributeValues(databaseConnection, toCreate));
  }
  if (toUpdate.length > 0) {
    secondBatchPromises.push(updateMultipleLogAttributeValues(databaseConnection, toUpdate));
  }
  if (toDeleteIds.length > 0) {
    secondBatchPromises.push(deleteMultipleLogAttributeValues(databaseConnection, toDeleteIds));
  }

  await Promise.all(secondBatchPromises);
}

/**
 * Queries the database to update multiple logs. If the query is successful, then return the provided logs
 * If a problem is encountered, creates and throws custom error
 */
async function updateLogsForLogs(databaseConnection: Queryable, logs: NotYetUpdatedDogLogsRow[]): Promise<void> {
  const promises: Promise<void>[] = [];
  logs.forEach((log) => {
    promises.push(updateLogForLog(databaseConnection, log));
  });

  await Promise.all(promises);
}

export { updateLogForLog, updateLogsForLogs };
