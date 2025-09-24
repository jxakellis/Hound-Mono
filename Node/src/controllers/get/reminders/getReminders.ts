import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { type DogRemindersRow, dogRemindersColumns } from '../../../main/types/rows/DogRemindersRow.js';
import { getReminderNotificationUsersForReminderUUIDs } from './getReminderRecipient.js';

async function getDogUUIDsForReminderUUIDs(
  databaseConnection: Queryable,
  reminderUUIDs: string[],
): Promise<string[]> {
  if (reminderUUIDs.length === 0) {
    return [];
  }

  const results = await databaseQuery<{ dogUUID: string }[]>(
    databaseConnection,
    'SELECT DISTINCT dogUUID FROM dogReminders WHERE reminderUUID IN (?)',
    [reminderUUIDs],
  );

  return results.map((r) => r.dogUUID);
}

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

async function getRemindersForDogUUIDs(
  databaseConnection: Queryable,
  dogUUIDs: string[],
  includeDeletedReminders: boolean,
  previousDogManagerSynchronization?: Date,
): Promise<{ dogUUID: string; rows: DogRemindersRow[] }[]> {
  if (dogUUIDs.length === 0) {
    return [];
  }

  let reminders = previousDogManagerSynchronization !== undefined && previousDogManagerSynchronization !== null
    ? await databaseQuery<DogRemindersRow[]>(
      databaseConnection,
      `SELECT ${dogRemindersColumns}
      FROM dogReminders dr
      WHERE dogUUID IN (?)
        AND ((reminderLastModified IS NOT NULL AND reminderLastModified >= ?)
          OR (reminderLastModified IS NULL AND reminderCreated >= ?))`,
      [dogUUIDs, previousDogManagerSynchronization, previousDogManagerSynchronization],
    )
    : await databaseQuery<DogRemindersRow[]>(
      databaseConnection,
      `SELECT ${dogRemindersColumns}
      FROM dogReminders dr
      WHERE dogUUID IN (?)`,
      [dogUUIDs],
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

  const grouped: Record<string, DogRemindersRow[]> = {};
  dogUUIDs.forEach((dogUUID) => {
    grouped[dogUUID] = [];
  });
  reminders.forEach((reminder) => {
    grouped[reminder.dogUUID].push(reminder);
  });

  return Object.entries(grouped).map(([dogUUID, rows]) => ({ dogUUID, rows }));
}

async function getAllRemindersForDogUUID(
  databaseConnection: Queryable,
  dogUUID: string,
  includeDeletedReminders: boolean,
  previousDogManagerSynchronization?: Date,
): Promise<DogRemindersRow[]> {
  const result = await getRemindersForDogUUIDs(
    databaseConnection,
    [dogUUID],
    includeDeletedReminders,
    previousDogManagerSynchronization,
  );
  return result.safeIndex(0)?.rows ?? [];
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
  getReminderForReminderUUID,
  getRemindersForUUIDs,
  getAllRemindersForDogUUID,
  getRemindersForDogUUIDs,
  getNumberOfRemindersForDogUUIDs,
  getDogUUIDsForReminderUUIDs,
};
