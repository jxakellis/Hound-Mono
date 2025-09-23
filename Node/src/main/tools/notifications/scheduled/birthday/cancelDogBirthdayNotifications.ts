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
    getScheduledJobKeys({
      subsystem: SCHEDULED_JOB_SUBSYSTEM.DOG_BIRTHDAY,
      identifiers: {
        familyId,
        dogUUID,
      },
    }).forEach((jobKey) => cancelScheduledJob(jobKey, { reason: 'Cancel dog birthday notifications for dog' }));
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
    getScheduledJobKeys({
      subsystem: SCHEDULED_JOB_SUBSYSTEM.DOG_BIRTHDAY,
      identifiers: {
        familyId,
        userId,
      },
    }).forEach((jobKey) => cancelScheduledJob(jobKey, { reason: 'Cancel dog birthday notifications for user' }));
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
    cancelScheduledJobs({
      subsystem: SCHEDULED_JOB_SUBSYSTEM.DOG_BIRTHDAY,
      identifiers: {
        familyId,
      },
    }, { reason: 'Cancel dog birthday notifications for family' });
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
  cancelScheduledJobs({ subsystem: SCHEDULED_JOB_SUBSYSTEM.DOG_BIRTHDAY }, { reason: 'Cancel all dog birthday notifications' });
}

export {
  cancelDogBirthdayNotificationsForDog,
  cancelDogBirthdayNotificationsForUser,
  cancelDogBirthdayNotificationsForFamily,
  cancelAllDogBirthdayNotifications,
};
