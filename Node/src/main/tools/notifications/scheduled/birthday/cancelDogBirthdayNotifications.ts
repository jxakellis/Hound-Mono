import { scheduleLogger } from '../../../../logging/loggers.js';
import { schedule } from '../schedule.js';
import { logServerError } from '../../../../logging/logServerError.js';
import { HoundError } from '../../../../config/errors.js';
import { DOG_BIRTHDAY_JOB_PREFIX } from './dogBirthdayConstants.js';

function isDogBirthdayJob(jobName: string): boolean {
  return jobName.startsWith(`${DOG_BIRTHDAY_JOB_PREFIX}-Family`);
}

function jobMatchesFamily(jobName: string, familyId: string): boolean {
  return jobName.startsWith(`${DOG_BIRTHDAY_JOB_PREFIX}-Family${familyId}-`);
}

function jobMatchesDog(jobName: string, familyId: string, dogUUID: string): boolean {
  return jobName.startsWith(`${DOG_BIRTHDAY_JOB_PREFIX}-Family${familyId}-Dog${dogUUID}-`);
}

function jobMatchesUser(jobName: string, userId: string): boolean {
  return jobName.endsWith(`-User${userId}`);
}

function cancelDogBirthdayJob(jobName: string): void {
  const job = schedule.scheduledJobs[jobName];

  if (job === undefined || job === null) {
    return;
  }

  scheduleLogger.debug(`Cancelling ${jobName}`);
  job.cancel();
}

async function cancelDogBirthdayNotificationsForDog(familyId: string, dogUUID: string): Promise<void> {
  try {
    scheduleLogger.debug(`cancelDogBirthdayNotificationsForDog ${familyId}, ${dogUUID}`);

    Object.keys(schedule.scheduledJobs)
      .filter((jobName) => jobMatchesDog(jobName, familyId, dogUUID))
      .forEach((jobName) => cancelDogBirthdayJob(jobName));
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

    Object.keys(schedule.scheduledJobs)
      .filter((jobName) => jobMatchesFamily(jobName, familyId) && jobMatchesUser(jobName, userId))
      .forEach((jobName) => cancelDogBirthdayJob(jobName));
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

    Object.keys(schedule.scheduledJobs)
      .filter((jobName) => jobMatchesFamily(jobName, familyId))
      .forEach((jobName) => cancelDogBirthdayJob(jobName));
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
  Object.keys(schedule.scheduledJobs)
    .filter((jobName) => isDogBirthdayJob(jobName))
    .forEach((jobName) => cancelDogBirthdayJob(jobName));
}

export {
  cancelDogBirthdayNotificationsForDog,
  cancelDogBirthdayNotificationsForUser,
  cancelDogBirthdayNotificationsForFamily,
  cancelAllDogBirthdayNotifications,
};
