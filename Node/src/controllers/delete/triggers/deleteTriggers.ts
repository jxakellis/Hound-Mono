import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';

/**
 *  Queries the database to delete a single trigger. If the query is successful, then returns
 *  If an error is encountered, creates and throws custom error
 */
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

/**
 *  Queries the database to delete multiple triggers. If the query is successful, then returns
 *  If a problem is encountered, creates and throws custom error
 */
async function markTriggersDeletedForUUIDs(databaseConnection: Queryable, triggerUUIDs: string[], userId: string): Promise<void> {
  const promises = [];
  for (let i = 0; i < triggerUUIDs.length; i += 1) {
    promises.push(markTriggerDeletedForUUID(databaseConnection, triggerUUIDs[i], userId));
  }

  await Promise.all(promises);
}

/**
 *  Queries the database to delete all triggers for a dogUUID. If the query is successful, then returns
 *  If an error is encountered, creates and throws custom error
 */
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
