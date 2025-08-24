import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { deleteAlarmNotificationsForReminder } from '../../../main/tools/notifications/alarm/deleteAlarmNotification.js';
import { getAllRemindersForDogUUID } from '../../get/reminders/getReminders.js';

async function markReminderDeletedForUUID(
  databaseConnection: Queryable,
  familyId: string,
  reminderUUID: string,
  userId: string,
): Promise<void> {
  await databaseQuery(
    databaseConnection,
    `UPDATE dogReminders
    SET reminderIsDeleted = 1, reminderLastModified = UTC_TIMESTAMP(3), reminderLastModifiedBy = ?
    WHERE reminderUUID = ? AND reminderIsDeleted = 0`,
    [userId, reminderUUID],
  );

  // everything here succeeded so we shoot off a request to delete the alarm notification for the reminder
  deleteAlarmNotificationsForReminder(familyId, reminderUUID);
}

async function markRemindersDeletedForUUIDs(
  databaseConnection: Queryable,
  familyId: string,
  reminderUUIDs: string[],
  userId: string,
): Promise<void> {
  const promises = [];
  for (let i = 0; i < reminderUUIDs.length; i += 1) {
    promises.push(markReminderDeletedForUUID(databaseConnection, familyId, reminderUUIDs[i], userId));
  }

  await Promise.all(promises);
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

  // iterate through all reminders provided to update them all
  // if there is a problem, then we return that problem (function that invokes this will roll back requests)
  // if there are no problems with any of the reminders, we return.
  notDeletedReminders.forEach((notDeletedReminder) => deleteAlarmNotificationsForReminder(familyId, notDeletedReminder.reminderUUID));
}

export { markRemindersDeletedForUUIDs, markAllRemindersDeletedForDogUUID };
