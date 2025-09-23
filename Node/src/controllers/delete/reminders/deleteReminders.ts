import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { cancelAlarmNotificationsForReminder } from '../../../main/tools/notifications/scheduled/alarm/cancelAlarmNotifications.js';
import { getAllRemindersForDogUUID, getDogUUIDsForReminderUUIDs } from '../../get/reminders/getReminders.js';
import { updateDogsLastModified } from '../../update/dogs/updateDogs.js';
import { validateMutationCount } from '../../../main/tools/validate/validateMutationCount.js';

async function markRemindersDeletedForUUIDs(
  databaseConnection: Queryable,
  familyId: string,
  reminderUUIDs: string[],
  userId: string,
): Promise<void> {
  validateMutationCount(reminderUUIDs.length, markRemindersDeletedForUUIDs);
  const dogUUIDs = await getDogUUIDsForReminderUUIDs(databaseConnection, reminderUUIDs);

  await databaseQuery(
    databaseConnection,
    `UPDATE dogReminders
    SET reminderIsDeleted = 1, reminderLastModified = UTC_TIMESTAMP(3), reminderLastModifiedBy = ?
    WHERE reminderUUID IN (?) AND reminderIsDeleted = 0`,
    [userId, reminderUUIDs],
  );

  // everything here succeeded so we shoot off a request to delete the alarm notification for the reminder
  reminderUUIDs.forEach((reminderUUID) => cancelAlarmNotificationsForReminder(familyId, reminderUUID));

  await updateDogsLastModified(databaseConnection, userId, dogUUIDs);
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

  notDeletedReminders.forEach((notDeletedReminder) => cancelAlarmNotificationsForReminder(familyId, notDeletedReminder.reminderUUID));

  await updateDogsLastModified(databaseConnection, userId, [dogUUID]);
}

export { markRemindersDeletedForUUIDs, markAllRemindersDeletedForDogUUID };
