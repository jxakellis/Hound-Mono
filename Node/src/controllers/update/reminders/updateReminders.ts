import { type NotYetUpdatedDogRemindersRow } from '../../../main/types/rows/DogRemindersRow.js';

import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { formatKnownString } from '../../../main/format/formatObject.js';
import { updateReminderRecipientForReminder } from './updateReminderRecipient.js';
import { LENGTH } from '../../../main/config/constants.js';

/**
 *  Queries the database to create a update reminder. If the query is successful, then returns the provided reminder
 *  If a problem is encountered, creates and throws custom error
 */
async function updateReminderForReminder(
  databaseConnection: Queryable,
  reminder: NotYetUpdatedDogRemindersRow,
): Promise<void> {
  // allow the editing of a reminderIsTriggerResult because of like snoozing and stuff

  const promises: Promise<unknown>[] = [];

  promises.push(databaseQuery(
    databaseConnection,
    `UPDATE dogReminders
    SET
    reminderActionTypeId = ?, reminderCustomActionName = ?, reminderType = ?, reminderIsTriggerResult = ?, reminderIsEnabled = ?,
    reminderExecutionBasis = ?, reminderExecutionDate = ?,
    reminderLastModified = UTC_TIMESTAMP(3),
    reminderLastModifiedBy = ?,
    snoozeExecutionInterval = ?, countdownExecutionInterval = ?,
    weeklyZonedHour = ?, weeklyZonedMinute = ?,
    weeklyZonedSunday = ?, weeklyZonedMonday = ?, weeklyZonedTuesday = ?, weeklyZonedWednesday = ?, weeklyZonedThursday = ?, weeklyZonedFriday = ?, weeklyZonedSaturday = ?, weeklySkippedDate = ?,
    monthlyZonedDay = ?, monthlyZonedHour = ?, monthlyZonedMinute = ?, monthlySkippedDate = ?,
    oneTimeDate = ?,
    reminderTimeZone = ?
    WHERE reminderUUID = ?`,
    [
      reminder.reminderActionTypeId,
      formatKnownString(reminder.reminderCustomActionName, LENGTH.REMINDER.CUSTOM_ACTION_NAME),
      reminder.reminderType,
      reminder.reminderIsTriggerResult,
      reminder.reminderIsEnabled,
      reminder.reminderExecutionBasis, reminder.reminderExecutionDate,
      reminder.reminderLastModifiedBy,
      reminder.snoozeExecutionInterval, reminder.countdownExecutionInterval,
      reminder.weeklyZonedHour, reminder.weeklyZonedMinute,
      reminder.weeklyZonedSunday, reminder.weeklyZonedMonday, reminder.weeklyZonedTuesday, reminder.weeklyZonedWednesday,
      reminder.weeklyZonedThursday, reminder.weeklyZonedFriday, reminder.weeklyZonedSaturday,
      reminder.weeklySkippedDate,
      reminder.monthlyZonedDay, reminder.monthlyZonedHour, reminder.monthlyZonedMinute, reminder.monthlySkippedDate,
      reminder.oneTimeDate,
      reminder.reminderTimeZone,
      formatKnownString(reminder.reminderUUID, LENGTH.REMINDER.UUID),
    ],
  ));

  promises.push(updateReminderRecipientForReminder(databaseConnection, reminder));
  await Promise.all(promises);
}

/**
 *  Queries the database to update multiple reminders. If the query is successful, then return the provided reminders
 *  If a problem is encountered, creates and throws custom error
 */
async function updateRemindersForReminders(databaseConnection: Queryable, reminders: NotYetUpdatedDogRemindersRow[]): Promise<void> {
  const promises: Promise<void>[] = [];
  reminders.forEach((reminder) => promises.push(updateReminderForReminder(
    databaseConnection,
    reminder,
  )));

  await Promise.all(promises);
}

export { updateRemindersForReminders };
