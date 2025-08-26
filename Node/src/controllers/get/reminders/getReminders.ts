import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { type DogRemindersRow, dogRemindersColumns } from '../../../main/types/rows/DogRemindersRow.js';
import { getReminderNotificationUsersForReminderUUIDs } from './getReminderRecipient.js';

async function getRemindersForUUIDs(
  databaseConnection: Queryable,
  reminderUUIDs: string[],
  includeDeletedReminders: boolean,
): Promise<DogRemindersRow[]> {
  if (reminderUUIDs.length === 0) {
    return [];
  }

  let reminders = await databaseQuery<DogRemindersRow[]>(
    databaseConnection,
    `SELECT ${dogRemindersColumns}
      FROM dogReminders dr
      WHERE reminderUUID IN (?)`,
    [reminderUUIDs],
  );

  if (includeDeletedReminders === false) {
    reminders = reminders.filter((possiblyDeletedReminders) => possiblyDeletedReminders.reminderIsDeleted === 0);
  }

  const notificationRows = await getReminderNotificationUsersForReminderUUIDs(databaseConnection, reminderUUIDs);
  reminders.forEach((reminder, index) => {
    reminders[index].reminderRecipientUserIds = notificationRows
      .filter((n) => n.reminderUUID === reminder.reminderUUID)
      .map((n) => n.userId);
  });

  return reminders;
}

async function getReminderForReminderUUID(
  databaseConnection: Queryable,
  reminderUUID: string,
  includeDeletedReminders: boolean,
): Promise<DogRemindersRow | undefined> {
  return (await getRemindersForUUIDs(databaseConnection, [reminderUUID], includeDeletedReminders)).safeIndex(0);
}

async function getAllRemindersForDogUUID(databaseConnection: Queryable, dogUUID: string, includeDeletedReminders: boolean, previousDogManagerSynchronization?: Date): Promise<DogRemindersRow[]> {
  // TODO EFF create version that supports taking multiple dogUUIDs as params
  let reminders = previousDogManagerSynchronization !== undefined
    ? await databaseQuery<DogRemindersRow[]>(
      databaseConnection,
      `SELECT ${dogRemindersColumns}
      FROM dogReminders dr
      WHERE dogUUID = ? AND TIMESTAMPDIFF(MICROSECOND, COALESCE(reminderLastModified, reminderCreated), ?) <= 0`,
      [dogUUID, previousDogManagerSynchronization],
    )
    : await databaseQuery<DogRemindersRow[]>(
      databaseConnection,
      `SELECT ${dogRemindersColumns}
      FROM dogReminders dr
      WHERE dogUUID = ?`,
      [dogUUID],
    );

  if (includeDeletedReminders === false) {
    reminders = reminders.filter((possiblyDeletedReminders) => possiblyDeletedReminders.reminderIsDeleted === 0);
  }

  const reminderUUIDs = reminders.map((r) => r.reminderUUID);
  if (reminderUUIDs.length > 0) {
    const notificationRows = await getReminderNotificationUsersForReminderUUIDs(databaseConnection, reminderUUIDs);
    reminders.forEach((reminder, index) => {
      reminders[index].reminderRecipientUserIds = notificationRows
        .filter((n) => n.reminderUUID === reminder.reminderUUID)
        .map((n) => n.userId);
    });
  }

  return reminders;
}

async function getNumberOfRemindersForDogUUIDs(databaseConnection: Queryable, dogUUIDs: string[]): Promise<{ dogUUID: string; count: number }[]> {
  const result = await databaseQuery<{ dogUUID: string; count: number }[]>(
    databaseConnection,
    `SELECT dogUUID, COUNT(*) AS count
      FROM dogReminders
      WHERE dogUUID IN (?) AND reminderIsDeleted = 0
      GROUP BY dogUUID`,
    [dogUUIDs],
  );
  return result;
}

export {
  getReminderForReminderUUID, getRemindersForUUIDs, getAllRemindersForDogUUID, getNumberOfRemindersForDogUUIDs,
};
