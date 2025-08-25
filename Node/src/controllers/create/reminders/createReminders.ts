import { type NotYetCreatedDogRemindersRow } from '../../../main/types/rows/DogRemindersRow.js';

import { type Queryable, type ResultSetHeader, databaseQuery } from '../../../main/database/databaseQuery.js';
import { LIMIT, LENGTH } from '../../../main/config/constants.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { getAllRemindersForDogUUID } from '../../get/reminders/getReminders.js';
import { createMultipleReminderRecipients } from './createReminderRecipient.js';
import { formatKnownString } from '../../../main/format/formatObject.js';

async function createSingleReminder(
  databaseConnection: Queryable,
  reminder: NotYetCreatedDogRemindersRow,
): Promise<void> {
  const notDeletedReminders = await getAllRemindersForDogUUID(databaseConnection, reminder.dogUUID, false, undefined);

  if (notDeletedReminders.length >= LIMIT.NUMBER_OF_REMINDERS_PER_DOG) {
    throw new HoundError(`Dog reminder limit of ${LIMIT.NUMBER_OF_REMINDERS_PER_DOG} exceeded`, createSingleReminder, ERROR_CODES.FAMILY.LIMIT.REMINDER_TOO_LOW);
  }

  await databaseQuery<ResultSetHeader>(
    databaseConnection,
    `INSERT INTO dogReminders(
          dogUUID,
          reminderUUID,
          reminderActionTypeId, reminderCustomActionName, reminderType, reminderIsTriggerResult, reminderIsEnabled,
          reminderExecutionBasis, reminderExecutionDate,
          reminderCreated, reminderCreatedBy,
          reminderIsDeleted,
          snoozeExecutionInterval,
          countdownExecutionInterval,
          weeklyZonedHour, weeklyZonedMinute,
          weeklyZonedSunday, weeklyZonedMonday, weeklyZonedTuesday, weeklyZonedWednesday, weeklyZonedThursday, weeklyZonedFriday, weeklyZonedSaturday,
          weeklySkippedDate,
          monthlyZonedDay, monthlyZonedHour, monthlyZonedMinute, monthlySkippedDate,
          oneTimeDate,
          reminderTimeZone
          )
          VALUES (
            ?,
            ?,
            ?, ?, ?, ?, ?,
            ?, ?,
            UTC_TIMESTAMP(3), ?,
            0,
            ?,
            ?,
            ?, ?,
            ?, ?, ?, ?,
            ?, ?, ?,
            ?,
            ?, ?, ?, ?,
            ?,
            ?
            )`,
    [
      formatKnownString(reminder.dogUUID, LENGTH.DOG.UUID),
      formatKnownString(reminder.reminderUUID, LENGTH.REMINDER.UUID),
      reminder.reminderActionTypeId,
      formatKnownString(reminder.reminderCustomActionName, LENGTH.REMINDER.CUSTOM_ACTION_NAME),
      reminder.reminderType,
      reminder.reminderIsTriggerResult,
      reminder.reminderIsEnabled,
      reminder.reminderExecutionBasis, reminder.reminderExecutionDate,
      reminder.reminderCreatedBy,
      reminder.snoozeExecutionInterval,
      reminder.countdownExecutionInterval,
      reminder.weeklyZonedHour, reminder.weeklyZonedMinute,
      reminder.weeklyZonedSunday, reminder.weeklyZonedMonday, reminder.weeklyZonedTuesday, reminder.weeklyZonedWednesday,
      reminder.weeklyZonedThursday, reminder.weeklyZonedFriday, reminder.weeklyZonedSaturday,
      reminder.weeklySkippedDate,
      reminder.monthlyZonedDay, reminder.monthlyZonedHour, reminder.monthlyZonedMinute, reminder.monthlySkippedDate,
      reminder.oneTimeDate,
      reminder.reminderTimeZone,
    ],
  );

  await createMultipleReminderRecipients(
    databaseConnection,
    reminder.reminderRecipientUserIds.map((userId) => ({ reminderUUID: reminder.reminderUUID, userId })),
  );
}

async function createMultipleReminders(
  databaseConnection: Queryable,
  reminders: NotYetCreatedDogRemindersRow[],
): Promise<void> {
  const promises: Promise<void>[] = [];
  reminders.forEach((reminder) => {
    promises.push(createSingleReminder(
      databaseConnection,
      reminder,
    ));
  });

  await Promise.all(promises);
}

export { createMultipleReminders };
