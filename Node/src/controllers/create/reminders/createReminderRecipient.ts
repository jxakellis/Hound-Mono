import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { type NotYetCreatedDogReminderRecipientRow } from '../../../main/types/rows/DogReminderRecipientRow.js';

async function createMultipleReminderRecipients(
  databaseConnection: Queryable,
  notifications: NotYetCreatedDogReminderRecipientRow[],
): Promise<void> {
  // TODO TEST MULTIPLE
  if (notifications.length === 0) return;
  const values = notifications.map((n) => [n.reminderUUID, n.userId]);
  await databaseQuery<void>(
    databaseConnection,
    'INSERT INTO dogReminderRecipient(reminderUUID, userId) VALUES ?',
    [values],
  );
}

async function createSingleReminderRecipient(
  databaseConnection: Queryable,
  notification: NotYetCreatedDogReminderRecipientRow,
): Promise<void> {
  await createMultipleReminderRecipients(databaseConnection, [notification]);
}

export { createSingleReminderRecipient, createMultipleReminderRecipients };
