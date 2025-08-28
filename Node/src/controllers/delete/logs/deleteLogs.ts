import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';

async function markLogsDeletedForUUIDs(databaseConnection: Queryable, logUUIDs: string[], userId: string): Promise<void> {
  if (logUUIDs.length === 0) return;

  await databaseQuery(
    databaseConnection,
    `UPDATE dogLogs
    SET logIsDeleted = 1, logLastModified = UTC_TIMESTAMP(3), logLastModifiedBy = ?
    WHERE logUUID IN (?) AND logIsDeleted = 0`,
    [userId, logUUIDs],
  );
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
}

export { markLogDeletedForUUID, markLogsDeletedForUUIDs, markAllLogsDeletedForDogUUID };
