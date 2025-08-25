import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { deleteAlarmNotificationsForReminder } from '../../../main/tools/notifications/alarm/deleteAlarmNotification.js';
import { getAllRemindersForDogUUID } from '../../get/reminders/getReminders.js';

async function markRemindersDeletedForUUIDs(
  databaseConnection: Queryable,
  familyId: string,
  reminderUUIDs: string[],
  userId: string,
): Promise<void> {
  await databaseQuery(
    databaseConnection,
    `UPDATE dogReminders
    SET reminderIsDeleted = 1, reminderLastModified = UTC_TIMESTAMP(3), reminderLastModifiedBy = ?
    WHERE reminderUUID IN (?) AND reminderIsDeleted = 0`,
    [userId, reminderUUIDs],
  );

  // everything here succeeded so we shoot off a request to delete the alarm notification for the reminder
  reminderUUIDs.forEach((reminderUUID) => deleteAlarmNotificationsForReminder(familyId, reminderUUID));
}

async function markAllRemindersDeletedForDogUUID(
  databaseConnection: Queryable,
  familyId: string,
  dogUUID: string,
  userId: string,
): Promise<void> {
  await databaseQuery(
    databaseConnection,
    `UPDATE dogReminders
    SET reminderIsDeleted = 1, reminderLastModified = UTC_TIMESTAMP(3), reminderLastModifiedBy = ?
    WHERE dogUUID = ? AND reminderIsDeleted = 0`,
    [userId, dogUUID],
  );

  const notDeletedReminders = await getAllRemindersForDogUUID(databaseConnection, dogUUID, false);

  notDeletedReminders.forEach((notDeletedReminder) => deleteAlarmNotificationsForReminder(familyId, notDeletedReminder.reminderUUID));
}

export { markRemindersDeletedForUUIDs, markAllRemindersDeletedForDogUUID };
