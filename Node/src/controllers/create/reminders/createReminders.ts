import { type DogRemindersRow, type NotYetCreatedDogRemindersRow } from '../../../main/types/rows/DogRemindersRow.js';

import { type Queryable, type ResultSetHeader, databaseQuery } from '../../../main/database/databaseQuery.js';
import { LIMIT, LENGTH } from '../../../main/config/constants.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { getAllRemindersForDogUUID } from '../../get/reminders/getReminders.js';
import { createMultipleReminderRecipients } from './createReminderRecipient.js';
import { formatKnownString } from '../../../main/format/formatObject.js';

/**
*  Queries the database to create a single reminder. If the query is successful, then returns the reminder with created reminderId added to it.
*  If a problem is encountered, creates and throws custom error
*/
async function createSingleReminder(
  databaseConnection: Queryable,
  reminder: NotYetCreatedDogRemindersRow,
): Promise<number> {
  const notDeletedReminders = await getAllRemindersForDogUUID(databaseConnection, reminder.dogUUID, false, undefined);

  // make sure that the user isn't creating too many reminders
  if (notDeletedReminders.length >= LIMIT.NUMBER_OF_REMINDERS_PER_DOG) {
    throw new HoundError(`Dog reminder limit of ${LIMIT.NUMBER_OF_REMINDERS_PER_DOG} exceeded`, createSingleReminder, ERROR_CODES.FAMILY.LIMIT.REMINDER_TOO_LOW);
  }

  const result = await databaseQuery<ResultSetHeader>(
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

  return result.insertId;
}

/**
          * Queries the database to create a multiple reminders. If the query is successful, then returns the reminders with their created reminderIds added to them.
          *  If a problem is encountered, creates and throws custom error
          */
async function createMultipleReminders(
  databaseConnection: Queryable,
  reminders: NotYetCreatedDogRemindersRow[],
): Promise<DogRemindersRow[]> {
  const promises: Promise<number>[] = [];
  reminders.forEach((reminder) => {
    // retrieve the original provided body AND the created id
    promises.push(createSingleReminder(
      databaseConnection,
      reminder,
    ));
  });

  const reminderIds = await Promise.all(promises);

  const someReminder = reminders.safeIndex(0);

  if (someReminder === undefined || someReminder === null) {
    // Only way this happens is if reminders is an empty array
    return [];
  }

  const notDeletedReminders = await getAllRemindersForDogUUID(databaseConnection, someReminder.dogUUID, false);
  // Once we have created all of the reminders, we need to return them to the user. Its hard to link the omit and non-omit types, so just use the dogUUID to query the reminders, and only include the ones we just created
  const notDeletedReturnReminders = notDeletedReminders.filter((reminderFromDatabase) => reminderIds.includes(reminderFromDatabase.reminderId));

  return notDeletedReturnReminders;
}

export { createMultipleReminders };
