import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';

import { markAllLogsDeletedForDogUUID } from '../logs/deleteLogs.js';
import { markAllRemindersDeletedForDogUUID } from '../reminders/deleteReminders.js';
import { markAllTriggersDeletedForDogUUID } from '../triggers/deleteTriggers.js';

async function markDogsDeletedForFamilyId(
  databaseConnection: Queryable,
  familyId: string,
  dogUUID: string,
  userId: string,
): Promise<void> {
  await markAllRemindersDeletedForDogUUID(databaseConnection, familyId, dogUUID, userId);
  await markAllLogsDeletedForDogUUID(databaseConnection, dogUUID, userId);
  await markAllTriggersDeletedForDogUUID(databaseConnection, dogUUID, userId);
  await databaseQuery(
    databaseConnection,
    `UPDATE dogs
    SET dogIsDeleted = 1, dogLastModified = UTC_TIMESTAMP(3), dogLastModifiedBy = ?
    WHERE dogUUID = ?`,
    [userId, dogUUID],
  );
}

export { markDogsDeletedForFamilyId };
