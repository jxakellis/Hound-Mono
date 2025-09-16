import { type NotYetCreatedDogRemindersRow } from '../../../main/types/rows/DogRemindersRow.js';

import {
  type Queryable, type ResultSetHeader, type SQLPrimitiveType, databaseQuery,
} from '../../../main/database/databaseQuery.js';
import { LIMIT, LENGTH } from '../../../main/config/constants.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { getNumberOfRemindersForDogUUIDs } from '../../get/reminders/getReminders.js';
import { createMultipleReminderRecipients } from './createReminderRecipient.js';
import { formatKnownString } from '../../../main/format/formatObject.js';
import { updateDogsLastModified } from '../../../controllers/update/dogs/updateDogs.js';
import { validateMutationCount } from '../../../main/tools/validate/validateMutationCount.js';

async function createMultipleReminders(
  databaseConnection: Queryable,
  userId: string,
  reminders: NotYetCreatedDogRemindersRow[],
): Promise<void> {
  if (reminders.length === 0) return;
  validateMutationCount(reminders.length, createMultipleReminders);

  const dogsInBatch = Array.from(new Set(reminders.map((r) => r.dogUUID)));
  const existingCounts = await getNumberOfRemindersForDogUUIDs(databaseConnection, dogsInBatch);
  const existingByDog = new Map(existingCounts.map(({ dogUUID, count }) => [dogUUID, count]));

  const incomingByDog = new Map<string, number>();
  dogsInBatch.forEach((dogUUID) => incomingByDog.set(dogUUID, reminders.filter((r) => r.dogUUID === dogUUID).length));

  dogsInBatch.forEach((dogUUID) => {
    const existing = existingByDog.get(dogUUID) ?? 0;
    const incoming = incomingByDog.get(dogUUID) ?? 0;
    if (existing + incoming > LIMIT.NUMBER_OF_REMINDERS_PER_DOG) {
      throw new HoundError(
        `Dog reminder limit of ${LIMIT.NUMBER_OF_REMINDERS_PER_DOG} exceeded`,
        createMultipleReminders,
        ERROR_CODES.FAMILY.LIMIT.REMINDER_TOO_LOW,
      );
    }
  });

  const tuple = `(
            ?,
            ?,
            ?, ?,
            ?,
            ?, ?,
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
            )`;
  const sql = Array(reminders.length).fill(tuple).join(',');

  const paramsFlat: SQLPrimitiveType[] = reminders.flatMap((reminder) => [
    formatKnownString(reminder.dogUUID, LENGTH.DOG.UUID),
    formatKnownString(reminder.reminderUUID, LENGTH.REMINDER.UUID),
    reminder.reminderActionTypeId, formatKnownString(reminder.reminderCustomActionName, LENGTH.REMINDER.CUSTOM_ACTION_NAME),
    reminder.reminderType,
    reminder.reminderIsTriggerResult, reminder.reminderIsEnabled,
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
  ]);

  await databaseQuery<ResultSetHeader>(
    databaseConnection,
    `INSERT INTO dogReminders(
          dogUUID,
          reminderUUID,
          reminderActionTypeId, reminderCustomActionName,
          reminderType,
          reminderIsTriggerResult, reminderIsEnabled,
          reminderExecutionBasis, reminderExecutionDate,
          reminderCreated, reminderCreatedBy,
          reminderIsDeleted,
          snoozeExecutionInterval,
          countdownExecutionInterval,
          weeklyZonedHour, weeklyZonedMinute,
          weeklyZonedSunday, weeklyZonedMonday, weeklyZonedTuesday, weeklyZonedWednesday,
          weeklyZonedThursday, weeklyZonedFriday, weeklyZonedSaturday,
          weeklySkippedDate,
          monthlyZonedDay, monthlyZonedHour, monthlyZonedMinute, monthlySkippedDate,
          oneTimeDate,
          reminderTimeZone
          )
          VALUES ${sql}`,
    paramsFlat,
  );

  const allRecipients = reminders.flatMap((reminder) => reminder.reminderRecipientUserIds.map((recipientUserId) => ({
    reminderUUID: reminder.reminderUUID,
    userId: recipientUserId,
  })));
  if (allRecipients.length > 0) {
    await createMultipleReminderRecipients(databaseConnection, allRecipients);
  }

  await updateDogsLastModified(databaseConnection, userId, reminders.map((r) => r.dogUUID));
}

async function createSingleReminder(
  databaseConnection: Queryable,
  userId: string,
  reminder: NotYetCreatedDogRemindersRow,
): Promise<void> {
  await createMultipleReminders(databaseConnection, userId, [reminder]);
}

export { createSingleReminder, createMultipleReminders };
