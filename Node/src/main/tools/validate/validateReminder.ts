import express from 'express';
import {
  formatArray, formatDict, formatUnknownString,
} from '../../format/formatObject.js';
import { HoundError, ERROR_CODES } from '../../config/errors.js';
import { type DogRemindersRow } from '../../types/rows/DogRemindersRow.js';
import { type StringKeyDict } from '../../types/StringKeyDict.js';
import { getReminderForReminderUUID } from '../../../controllers/get/reminders/getReminders.js';

async function validateAndAttachReminder(req: express.Request, res: express.Response, next: express.NextFunction): Promise<void> {
  try {
    // Confirm that databaseConnection and validatedIds are defined and non-null first.
    // Before diving into any specifics of this function, we want to confirm the very basics 1. connection to database 2. permissions to do functionality
    const { databaseConnection } = res.locals.hound;
    const { authDogs } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', validateAndAttachReminder, ERROR_CODES.VALUE.MISSING);
    }
    if (authDogs === undefined || authDogs === null) {
      throw new HoundError('authDogs missing', validateAndAttachReminder, ERROR_CODES.VALUE.MISSING);
    }

    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const unknownArray = formatArray(req.body['dogReminders'] ?? [req.body]);
    if (unknownArray === undefined || unknownArray === null) {
      return next();
    }
    const masterUnvalidatedDict = unknownArray.map((item) => formatDict(item)).filter((item) => item !== undefined && item !== null);

    // 1:1 arrays of unauthRemindersDict and getReminderForReminderUUID promise.
    const reminderPromises: Promise<DogRemindersRow | undefined>[] = [];
    const unvalidatedReminderDictsForPromises: StringKeyDict[] = [];

    // query for all reminders provided
    masterUnvalidatedDict.forEach((unauthNewReminderDict) => {
      const reminderUUID = formatUnknownString(unauthNewReminderDict['reminderUUID']);

      if (reminderUUID === undefined || reminderUUID === null) {
        // If reminderUUID is missing, the reminder body wasn't provided
        res.locals.hound.unauthenticated.unauthRemindersDict.push(unauthNewReminderDict);
        return;
      }

      reminderPromises.push(getReminderForReminderUUID(databaseConnection, reminderUUID, true));
      unvalidatedReminderDictsForPromises.push(unauthNewReminderDict);
    });

    const queriedReminders = await Promise.all(reminderPromises);

    queriedReminders.forEach((queriedReminder, index) => {
      const unvalidatedReminderDictForQueriedReminder = unvalidatedReminderDictsForPromises[index];

      if (queriedReminder === undefined || queriedReminder === null) {
        // If queriedReminder doesn't exist, then a reminder corresponding to that reminderUUID doesn't exist yet.
        res.locals.hound.unauthenticated.unauthRemindersDict.push(unvalidatedReminderDictForQueriedReminder);
        return;
      }

      if (authDogs.findIndex((authDog) => authDog.authDog.dogUUID === queriedReminder.dogUUID) <= -1) {
        throw new HoundError(
          'Reminder has invalid permissions',
          validateAndAttachReminder,
          ERROR_CODES.PERMISSION.NO.REMINDER,
          undefined,
          `
          index ${index};
          authDogs.length ${authDogs.length}; masterUnvalidatedRemindersDict.length ${masterUnvalidatedDict.length};
          reminderPromises.length ${reminderPromises.length}; unvalidatedReminderDictsForPromises.length ${unvalidatedReminderDictsForPromises};
          unvalidatedReminderDictForQueriedReminder.reminderUUID ${unvalidatedReminderDictForQueriedReminder['reminderUUID']};
          queriedReminder.reminderId ${queriedReminder.reminderId}; queriedReminder.reminderUUID ${queriedReminder.reminderUUID}; queriedReminder.dogUUID ${queriedReminder.dogUUID}
          `,
        );
      }

      if (queriedReminder.reminderIsDeleted === 1) {
        // the reminder has been found but its been deleted
        throw new HoundError('Reminder has been deleted', validateAndAttachReminder, ERROR_CODES.FAMILY.DELETED.REMINDER);
      }

      // reminderUUID has been validated. Save it to authenticated
      res.locals.hound.authenticated.authReminders.push(
        {
          authReminder: queriedReminder,
          unauthNewReminderDict: unvalidatedReminderDictForQueriedReminder,
        },
      );
    });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }

  return next();
}

export {
  validateAndAttachReminder,
};
