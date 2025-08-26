import { type Queryable, type SQLPrimitiveType, databaseQuery } from '../../../main/database/databaseQuery.js';
import { type NotYetCreatedDogReminderRecipientRow } from '../../../main/types/rows/DogReminderRecipientRow.js';

async function createMultipleReminderRecipients(
  databaseConnection: Queryable,
  recipients: NotYetCreatedDogReminderRecipientRow[],
): Promise<void> {
  if (recipients.length === 0) return;
  const params2D: SQLPrimitiveType[][] = recipients.map((n) => [n.reminderUUID, n.userId]);
  await databaseQuery<void>(
    databaseConnection,
    'INSERT INTO dogReminderRecipient(reminderUUID, userId) VALUES ?',
    [params2D],
  );
}

async function createSingleReminderRecipient(
  databaseConnection: Queryable,
  recipient: NotYetCreatedDogReminderRecipientRow,
): Promise<void> {
  await createMultipleReminderRecipients(databaseConnection, [recipient]);
}

export { createSingleReminderRecipient, createMultipleReminderRecipients };
