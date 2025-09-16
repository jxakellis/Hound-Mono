import { type Queryable, type SQLPrimitiveType, databaseQuery } from '../../../main/database/databaseQuery.js';
import { LIMIT, LENGTH } from '../../../main/config/constants.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { type NotYetCreatedDogLogsRow } from '../../../main/types/rows/DogLogsRow.js';
import { getNumberOfLogsForDogUUIDs } from '../../get/logs/getLogs.js';
import { formatKnownString, formatUnknownString } from '../../../main/format/formatObject.js';
import { createMultipleLogAttributeValues } from './createLogAttributeValue.js';
import { createMultipleLogLikes } from './createLogLike.js';
import { updateDogsLastModified } from '../../../controllers/update/dogs/updateDogs.js';
import { validateMutationCount } from '../../../main/tools/validate/validateMutationCount.js';

async function createMultipleLogs(
  databaseConnection: Queryable,
  userId: string,
  logs: NotYetCreatedDogLogsRow[],
): Promise<void> {
  if (logs.length === 0) return;
  validateMutationCount(logs.length, createMultipleLogs);

  const dogsInBatch = Array.from(new Set(logs.map((log) => log.dogUUID)));
  const existingCounts = await getNumberOfLogsForDogUUIDs(databaseConnection, dogsInBatch);
  const existingByDog = new Map(existingCounts.map(({ dogUUID, count }) => [dogUUID, count]));

  const incomingByDog = new Map<string, number>();
  logs.forEach((log) => {
    incomingByDog.set(log.dogUUID, (incomingByDog.get(log.dogUUID) ?? 0) + 1);
  });

  dogsInBatch.forEach((dogUUID) => {
    const existing = existingByDog.get(dogUUID) ?? 0;
    const incoming = incomingByDog.get(dogUUID) ?? 0;
    if (existing + incoming > LIMIT.NUMBER_OF_LOGS_PER_DOG) {
      throw new HoundError(
        `Dog log limit of ${LIMIT.NUMBER_OF_LOGS_PER_DOG} exceeded`,
        createMultipleLogs,
        ERROR_CODES.FAMILY.LIMIT.LOG_TOO_LOW,
      );
    }
  });

  const allLikes = logs.flatMap((l) => {
    const invalidLikes = l.logLikedByUserIds.filter((id) => id !== l.logCreatedBy);
    if (invalidLikes.length > 0) {
      throw new HoundError(
        'Attempted to create log likes for users other than yourself',
        createMultipleLogs,
        ERROR_CODES.PERMISSION.NO.LOG,
      );
    }
    return l.logLikedByUserIds.map((id) => ({ logUUID: l.logUUID, userId: id }));
  });

  const tuple = `(
  ?,
  ?,
  ?, ?,
  ?,
  ?, ?,
  ?, ?,
  ?,
  UTC_TIMESTAMP(3), ?,
  0
  )`;
  const sql = Array(logs.length).fill(tuple).join(',');

  const paramsFlat: SQLPrimitiveType[] = logs.flatMap((l) => [
    formatKnownString(l.logUUID, LENGTH.LOG.UUID),
    l.dogUUID,
    l.logStartDate, l.logEndDate,
    formatKnownString(l.logNote, LENGTH.LOG.NOTE),
    l.logActionTypeId, formatKnownString(l.logCustomActionName, LENGTH.LOG.CUSTOM_ACTION_NAME),
    l.logUnitTypeId, l.logNumberOfLogUnits,
    formatUnknownString(l.logCreatedByReminderUUID, LENGTH.LOG.UUID),
    l.logCreatedBy,
  ]);

  await databaseQuery<void>(
    databaseConnection,
    `INSERT INTO dogLogs
      (
        logUUID,
        dogUUID,
        logStartDate, logEndDate,
        logNote,
        logActionTypeId, logCustomActionName,
        logUnitTypeId, logNumberOfLogUnits,
        logCreatedByReminderUUID,
        logCreated, logCreatedBy,
        logIsDeleted
      )
      VALUES ${sql}`,
    paramsFlat,
  );

  const allAttributeValues = logs.flatMap((l) => l.logAttributeValues ?? []);
  if (allAttributeValues.length > 0) {
    await createMultipleLogAttributeValues(databaseConnection, allAttributeValues);
  }

  if (allLikes.length > 0) {
    await createMultipleLogLikes(databaseConnection, allLikes);
  }

  await updateDogsLastModified(databaseConnection, userId, logs.map((l) => l.dogUUID));
}

async function createSingleLog(databaseConnection: Queryable, userId: string, log: NotYetCreatedDogLogsRow): Promise<void> {
  await createMultipleLogs(databaseConnection, userId, [log]);
}

export { createSingleLog, createMultipleLogs };
