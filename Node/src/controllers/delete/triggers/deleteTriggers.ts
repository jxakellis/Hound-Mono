import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';

async function markTriggersDeletedForUUIDs(databaseConnection: Queryable, triggerUUIDs: string[], userId: string): Promise<void> {
  await databaseQuery(
    databaseConnection,
    `UPDATE dogTriggers
    SET triggerIsDeleted = 1, triggerLastModified = UTC_TIMESTAMP(3), triggerLastModifiedBy = ?
    WHERE triggerUUID IN (?) AND triggerIsDeleted = 0`,
    [userId, triggerUUIDs],
  );
}

async function markAllTriggersDeletedForDogUUID(databaseConnection: Queryable, dogUUID: string, userId: string): Promise<void> {
  await databaseQuery(
    databaseConnection,
    `UPDATE dogTriggers
    SET triggerIsDeleted = 1, triggerLastModified = UTC_TIMESTAMP(3), triggerLastModifiedBy = ?
    WHERE dogUUID = ? AND triggerIsDeleted = 0`,
    [userId, dogUUID],
  );
}

export { markTriggersDeletedForUUIDs, markAllTriggersDeletedForDogUUID };
