import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { getDogUUIDsForLogUUIDs } from '../../get/logs/getLogs.js';
import { updateDogsLastModified } from '../../update/dogs/updateDogs.js';
import { validateMutationCount } from '../../../main/tools/validate/validateMutationCount.js';

async function markLogsDeletedForUUIDs(databaseConnection: Queryable, logUUIDs: string[], userId: string): Promise<void> {
  if (logUUIDs.length === 0) return;
  validateMutationCount(logUUIDs.length, markLogsDeletedForUUIDs);
  const dogUUIDs = await getDogUUIDsForLogUUIDs(databaseConnection, logUUIDs);

  await databaseQuery(
    databaseConnection,
    `UPDATE dogLogs
    SET logIsDeleted = 1, logLastModified = UTC_TIMESTAMP(3), logLastModifiedBy = ?
    WHERE logUUID IN (?) AND logIsDeleted = 0`,
    [userId, logUUIDs],
  );

  await updateDogsLastModified(databaseConnection, userId, dogUUIDs);
}

async function markLogDeletedForUUID(databaseConnection: Queryable, logUUID: string, userId: string): Promise<void> {
  await markLogsDeletedForUUIDs(databaseConnection, [logUUID], userId);
}

async function markAllLogsDeletedForDogUUID(databaseConnection: Queryable, dogUUID: string, userId: string): Promise<void> {
  await databaseQuery(
    databaseConnection,
    `UPDATE dogLogs
    SET logIsDeleted = 1, logLastModified = UTC_TIMESTAMP(3), logLastModifiedBy = ?
    WHERE dogUUID = ? AND logIsDeleted = 0`,
    [userId, dogUUID],
  );

  await updateDogsLastModified(databaseConnection, userId, [dogUUID]);
}

export { markLogDeletedForUUID, markLogsDeletedForUUIDs, markAllLogsDeletedForDogUUID };
