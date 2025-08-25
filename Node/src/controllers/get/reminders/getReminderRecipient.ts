import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { dogReminderRecipientColumns, type DogReminderRecipientRow } from '../../../main/types/rows/DogReminderRecipientRow.js';

async function getReminderNotificationUsersForReminderUUIDs(
  databaseConnection: Queryable,
  reminderUUIDs: string[],
): Promise<DogReminderRecipientRow[]> {
  if (reminderUUIDs.length === 0) return [];
  return databaseQuery<DogReminderRecipientRow[]>(
    databaseConnection,
    `SELECT ${dogReminderRecipientColumns}
           FROM dogReminderRecipient drr
          WHERE drr.reminderUUID IN (?)`,
    [reminderUUIDs],
  );
}

async function getReminderNotificationUsersForReminderUUID(
  databaseConnection: Queryable,
  reminderUUID: string,
): Promise<DogReminderRecipientRow[]> {
  return getReminderNotificationUsersForReminderUUIDs(databaseConnection, [reminderUUID]);
}

export { getReminderNotificationUsersForReminderUUID, getReminderNotificationUsersForReminderUUIDs };
