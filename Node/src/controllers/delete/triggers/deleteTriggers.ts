import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';

async function markTriggerDeletedForUUID(databaseConnection: Queryable, triggerUUID: string, userId: string): Promise<void> {
  await databaseQuery(
    databaseConnection,
    `UPDATE dogTriggers
             SET triggerIsDeleted    = 1,
                 triggerLastModified = UTC_TIMESTAMP(3),
                 triggerLastModifiedBy = ?
           WHERE triggerUUID = ?
             AND triggerIsDeleted = 0`,
    [userId, triggerUUID],
  );
}

async function markTriggersDeletedForUUIDs(databaseConnection: Queryable, triggerUUIDs: string[], userId: string): Promise<void> {
  const promises = [];
  for (let i = 0; i < triggerUUIDs.length; i += 1) {
    promises.push(markTriggerDeletedForUUID(databaseConnection, triggerUUIDs[i], userId));
  }

  await Promise.all(promises);
}

async function markAllTriggersDeletedForDogUUID(databaseConnection: Queryable, dogUUID: string, userId: string): Promise<void> {
  await databaseQuery(
    databaseConnection,
    `UPDATE dogTriggers
                     SET triggerIsDeleted    = 1,
                         triggerLastModified = UTC_TIMESTAMP(3),
                         triggerLastModifiedBy = ?
                   WHERE dogUUID = ?
                     AND triggerIsDeleted = 0`,
    [userId, dogUUID],
  );
}

export { markTriggersDeletedForUUIDs, markAllTriggersDeletedForDogUUID };
