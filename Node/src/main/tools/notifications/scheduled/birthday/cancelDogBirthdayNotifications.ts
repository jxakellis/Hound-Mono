import { scheduleLogger } from '../../../../logging/loggers.js';
import { logServerError } from '../../../../logging/logServerError.js';
import { HoundError } from '../../../../config/errors.js';
import {
  SCHEDULED_JOB_SUBSYSTEM,
  cancelScheduledJob,
  cancelScheduledJobs,
  getScheduledJobKeys,
} from '../scheduledJobKeyRegistry.js';

async function cancelDogBirthdayNotificationsForDog(familyId: string, dogUUID: string): Promise<void> {
  try {
    scheduleLogger.debug(`cancelDogBirthdayNotificationsForDog ${familyId}, ${dogUUID}`);

    getScheduledJobKeys({
      subsystem: SCHEDULED_JOB_SUBSYSTEM.DOG_BIRTHDAY,
      identifiers: {
        familyId,
        dogUUID,
      },
    }).forEach((jobKey) => cancelScheduledJob(jobKey));
  }
  catch (error) {
    logServerError(
      new HoundError(
        'cancelDogBirthdayNotificationsForDog',
        cancelDogBirthdayNotificationsForDog,
        undefined,
        error,
      ),
    );
  }
}

async function cancelDogBirthdayNotificationsForUser(familyId: string, userId: string): Promise<void> {
  try {
    scheduleLogger.debug(`cancelDogBirthdayNotificationsForUser ${familyId}, ${userId}`);

    getScheduledJobKeys({
      subsystem: SCHEDULED_JOB_SUBSYSTEM.DOG_BIRTHDAY,
      identifiers: {
        familyId,
        userId,
      },
    }).forEach((jobKey) => cancelScheduledJob(jobKey));
  }
  catch (error) {
    logServerError(
      new HoundError(
        'cancelDogBirthdayNotificationsForUser',
        cancelDogBirthdayNotificationsForUser,
        undefined,
        error,
      ),
    );
  }
}

async function cancelDogBirthdayNotificationsForFamily(familyId: string): Promise<void> {
  try {
    scheduleLogger.debug(`cancelDogBirthdayNotificationsForFamily ${familyId}`);

    cancelScheduledJobs({
      subsystem: SCHEDULED_JOB_SUBSYSTEM.DOG_BIRTHDAY,
      identifiers: {
        familyId,
      },
    });
  }
  catch (error) {
    logServerError(
      new HoundError(
        'cancelDogBirthdayNotificationsForFamily',
        cancelDogBirthdayNotificationsForFamily,
        undefined,
        error,
      ),
    );
  }
}

function cancelAllDogBirthdayNotifications(): void {
  cancelScheduledJobs({ subsystem: SCHEDULED_JOB_SUBSYSTEM.DOG_BIRTHDAY });
}

export {
  cancelDogBirthdayNotificationsForDog,
  cancelDogBirthdayNotificationsForUser,
  cancelDogBirthdayNotificationsForFamily,
  cancelAllDogBirthdayNotifications,
};
