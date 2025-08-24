import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';

async function markLogDeletedForUUID(databaseConnection: Queryable, logUUID: string, userId: string): Promise<void> {
  await databaseQuery(
    databaseConnection,
    `UPDATE dogLogs
    SET logIsDeleted = 1, logLastModified = UTC_TIMESTAMP(3), logLastModifiedBy = ?
    WHERE logUUID = ? AND logIsDeleted = 0`,
    [userId, logUUID],
  );
}

async function markLogsDeletedForUUIDs(databaseConnection: Queryable, logUUIDs: string[], userId: string): Promise<void> {
  const promises = logUUIDs.map((logUUID) => markLogDeletedForUUID(databaseConnection, logUUID, userId));

  await Promise.all(promises);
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
