import { type NotYetUpdatedDogRemindersRow } from '../../../main/types/rows/DogRemindersRow.js';

import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { formatKnownString } from '../../../main/format/formatObject.js';
import { updateSingleReminderRecipient } from './updateReminderRecipient.js';
import { LENGTH } from '../../../main/config/constants.js';
import { updateDogsLastModified } from '../dogs/updateDogs.js';
import { validateMutationCount } from '../../../main/tools/validate/validateMutationCount.js';

async function updateSingleReminder(
  databaseConnection: Queryable,
  userId: string,
  reminder: NotYetUpdatedDogRemindersRow,
): Promise<void> {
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
      userId,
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

  promises.push(updateSingleReminderRecipient(databaseConnection, reminder));
  await Promise.all(promises);

  await updateDogsLastModified(databaseConnection, userId, [reminder.dogUUID]);
}

async function updateMultipleReminders(databaseConnection: Queryable, userId: string, reminders: NotYetUpdatedDogRemindersRow[]): Promise<void> {
  validateMutationCount(reminders.length, updateMultipleReminders);
  const promises: Promise<void>[] = [];
  reminders.forEach((reminder) => promises.push(updateSingleReminder(
    databaseConnection,
    userId,
    reminder,
  )));

  await Promise.all(promises);
}

export { updateMultipleReminders };
