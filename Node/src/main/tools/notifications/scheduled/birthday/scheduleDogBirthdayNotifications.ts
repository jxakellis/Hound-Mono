import { DateTime } from 'luxon';
import { scheduleLogger } from '../../../../logging/loggers.js';
import { schedule, getScheduledJobCount, hasSchedulerCapacity } from '../schedule.js';
import { DatabasePools, getPoolConnection } from '../../../../database/databaseConnections.js';
import { databaseQuery } from '../../../../database/databaseQuery.js';
import { logServerError } from '../../../../logging/logServerError.js';
import { sendNotificationForFamilyMembers } from '../../sendHoundNotification/sendNotification.js';
import { LIMIT, NOTIFICATION } from '../../../../config/constants.js';
import { HoundError } from '../../../../config/errors.js';
import { type DogsRow, dogsColumns } from '../../../../types/rows/DogsRow.js';
import { type StringKeyDict } from '../../../../types/StringKeyDict.js';
import {
  DOG_BIRTHDAY_NOTIFICATION_HOUR, DOG_BIRTHDAY_NOTIFICATION_MILLISECOND, DOG_BIRTHDAY_NOTIFICATION_MINUTE, DOG_BIRTHDAY_NOTIFICATION_SECOND,
} from './dogBirthdayConstants.js';
import { cancelDogBirthdayNotificationsForDog } from './cancelDogBirthdayNotifications.js';
import {
  SCHEDULED_JOB_SUBSYSTEM,
  type ScheduledJobKeyMetadata,
  cancelScheduledJob,
  createScheduledJobKey,
  formatScheduledJobSummary,
  registerScheduledJob,
  unregisterScheduledJob,
} from '../scheduledJobKeyRegistry.js';

type FamilyMemberTimeZoneRow = {
  userId: string
  userConfigurationUsesDeviceTimeZone: number | null
  userConfigurationUserTimeZone: string | null
  userConfigurationDeviceTimeZone: string | null
};

function determineUserTimeZone(row: FamilyMemberTimeZoneRow): string | undefined {
  const prioritizedTimeZones: (string | null | undefined)[] = [];
  const usesDeviceTimeZone = row.userConfigurationUsesDeviceTimeZone === 1;

  if (usesDeviceTimeZone === true) {
    prioritizedTimeZones.push(row.userConfigurationDeviceTimeZone, row.userConfigurationUserTimeZone);
  }
  else {
    prioritizedTimeZones.push(row.userConfigurationUserTimeZone, row.userConfigurationDeviceTimeZone);
  }

  const normalizedCandidates = prioritizedTimeZones.filter((timeZone): timeZone is string => (
    timeZone !== undefined && timeZone !== null
  ));

  const validCandidate = normalizedCandidates.find((timeZone) => {
    const zoneCheck = DateTime.utc().setZone(timeZone);
    return zoneCheck.isValid === true;
  });

  return validCandidate;
}

function clampDayForMonth(year: number, month: number, day: number, zone: string): number {
  const reference = DateTime.fromObject({ year, month, day: 1 }, { zone });

  if (reference.isValid === false) {
    return day;
  }

  return Math.min(day, reference.daysInMonth);
}

function computeNextExecution(
  dogBirthday: string,
  userTimeZone: string,
  referenceDate?: DateTime,
): Date | undefined {
  const parsedBirthday = DateTime.fromISO(dogBirthday, { zone: userTimeZone });

  if (parsedBirthday.isValid === false) {
    return undefined;
  }

  const evaluationBase = (referenceDate ?? DateTime.utc()).setZone(userTimeZone);

  if (evaluationBase.isValid === false) {
    return undefined;
  }

  const clampedDayThisYear = clampDayForMonth(evaluationBase.year, parsedBirthday.month, parsedBirthday.day, userTimeZone);

  let candidate = DateTime.fromObject(
    {
      year: evaluationBase.year,
      month: parsedBirthday.month,
      day: clampedDayThisYear,
      hour: DOG_BIRTHDAY_NOTIFICATION_HOUR,
      minute: DOG_BIRTHDAY_NOTIFICATION_MINUTE,
      second: DOG_BIRTHDAY_NOTIFICATION_SECOND,
      millisecond: DOG_BIRTHDAY_NOTIFICATION_MILLISECOND,
    },
    { zone: userTimeZone },
  );

  if (candidate.isValid === false || candidate <= evaluationBase) {
    const nextYear = evaluationBase.year + 1;
    const clampedDayNextYear = clampDayForMonth(nextYear, parsedBirthday.month, parsedBirthday.day, userTimeZone);
    candidate = DateTime.fromObject(
      {
        year: nextYear,
        month: parsedBirthday.month,
        day: clampedDayNextYear,
        hour: DOG_BIRTHDAY_NOTIFICATION_HOUR,
        minute: DOG_BIRTHDAY_NOTIFICATION_MINUTE,
        second: DOG_BIRTHDAY_NOTIFICATION_SECOND,
        millisecond: DOG_BIRTHDAY_NOTIFICATION_MILLISECOND,
      },
      { zone: userTimeZone },
    );
  }

  if (candidate.isValid === false) {
    return undefined;
  }

  return candidate.toUTC().toJSDate();
}

function scheduleSingleDogBirthdayJob(
  familyId: string,
  dogUUID: string,
  dogName: string,
  dogBirthday: string,
  userId: string,
  userTimeZone: string,
  referenceDate?: DateTime,
): void {
  const jobMetadata: ScheduledJobKeyMetadata = {
    subsystem: SCHEDULED_JOB_SUBSYSTEM.DOG_BIRTHDAY,
    identifiers: {
      familyId,
      dogUUID,
      userId,
    },
  };
  const jobKey = createScheduledJobKey(jobMetadata);
  const executionDate = computeNextExecution(dogBirthday, userTimeZone, referenceDate);
  const existingJob = schedule.scheduledJobs[jobKey];

  if (executionDate === undefined) {
    scheduleLogger.debug(`Failed to compute execution for ${jobKey}`);

    if (existingJob !== undefined && existingJob !== null) {
      cancelScheduledJob(jobKey, { reason: 'Unable to compute execution' });
    }
    else {
      unregisterScheduledJob(jobKey, { reason: 'Unable to compute execution', jobFound: false });
    }

    return;
  }

  if (existingJob !== undefined && existingJob !== null) {
    cancelScheduledJob(jobKey, { reason: 'Rescheduling dog birthday notification' });
  }

  const alertTitle = `🎂 Happy birthday, ${dogName}!`;
  const alertBody = `Give ${dogName} some extra love today`;
  const customPayload: StringKeyDict = {
    dogUUID,
    dogBirthday,
  };

  if (hasSchedulerCapacity() === false) {
    const scheduledJobCount = getScheduledJobCount();
    const summary = formatScheduledJobSummary(jobMetadata);
    const debugInfo = `Job key: ${jobKey}. Summary: ${summary}. Active jobs: ${scheduledJobCount}. Limit: ${LIMIT.NUMBER_OF_SCHEDULED_JOBS_ALLOWED}.`;

    scheduleLogger.error(
      `Unable to schedule ${summary} as ${jobKey}. Active job count ${scheduledJobCount} reached limit ${LIMIT.NUMBER_OF_SCHEDULED_JOBS_ALLOWED}.`,
    );
    logServerError(
      new HoundError(
        'scheduleSingleDogBirthdayJob scheduler capacity reached',
        scheduleSingleDogBirthdayJob,
        undefined,
        undefined,
        debugInfo,
      ),
    );
    unregisterScheduledJob(jobKey, { reason: 'Scheduler capacity reached', jobFound: false });
    return;
  }

  const job = schedule.scheduleJob(jobKey, executionDate, () => {
    try {
      scheduleLogger.debug(`Executing ${jobKey}`);
      sendNotificationForFamilyMembers(
        familyId,
        [userId],
        NOTIFICATION.CATEGORY.DOG.BIRTHDAY,
        alertTitle,
        alertBody,
        customPayload,
      );
    }
    catch (error) {
      logServerError(
        new HoundError(
          'scheduleSingleDogBirthdayJob callback',
          scheduleSingleDogBirthdayJob,
          undefined,
          error,
        ),
      );
    }
    finally {
      unregisterScheduledJob(jobKey, { reason: 'Job executed', jobFound: true });
      const nextReference = DateTime.fromJSDate(executionDate, { zone: 'utc' }).plus({ seconds: 1 });
      scheduleSingleDogBirthdayJob(
        familyId,
        dogUUID,
        dogName,
        dogBirthday,
        userId,
        userTimeZone,
        nextReference,
      );
    }
  });

  if (job !== undefined && job !== null) {
    registerScheduledJob(jobKey, jobMetadata, { runAt: executionDate });
  }
}

async function scheduleDogBirthdayNotificationsForDog(
  familyId: string,
  dogUUID: string,
  prefetchedDog?: DogsRow,
): Promise<void> {
  try {
    await cancelDogBirthdayNotificationsForDog(familyId, dogUUID);

    const generalPoolConnection = await getPoolConnection(DatabasePools.general);

    let dog: DogsRow | undefined;
    let familyMembers: FamilyMemberTimeZoneRow[] = [];

    try {
      if (prefetchedDog !== undefined && prefetchedDog !== null) {
        dog = prefetchedDog;
      }
      else {
        const dogs = await databaseQuery<DogsRow[]>(
          generalPoolConnection,
          `SELECT ${dogsColumns}
          FROM dogs d
          WHERE d.familyId = ? AND d.dogUUID = ? AND d.dogIsDeleted = 0
          LIMIT 1`,
          [familyId, dogUUID],
        );

        dog = dogs.safeIndex(0);
      }

      if (dog === undefined || dog === null || dog.dogBirthday === undefined || dog.dogBirthday === null) {
        return;
      }

      const { dogBirthday } = dog;
      const { dogName } = dog;

      familyMembers = await databaseQuery<FamilyMemberTimeZoneRow[]>(
        generalPoolConnection,
        `SELECT fm.userId,
          uc.userConfigurationUsesDeviceTimeZone,
          uc.userConfigurationUserTimeZone,
          uc.userConfigurationDeviceTimeZone
        FROM familyMembers fm
        LEFT JOIN userConfiguration uc ON fm.userId = uc.userId
        WHERE fm.familyId = ?`,
        [familyId],
      );

      familyMembers.forEach((member) => {
        const userTimeZone = determineUserTimeZone(member);

        if (userTimeZone === undefined) {
          scheduleLogger.debug(`Skipping dog birthday notification for ${member.userId}; invalid time zone`);
          return;
        }

        scheduleSingleDogBirthdayJob(
          familyId,
          dog?.dogUUID ?? dogUUID,
          dogName,
          dogBirthday,
          member.userId,
          userTimeZone,
        );
      });
    }
    finally {
      generalPoolConnection.release();
    }
  }
  catch (error) {
    logServerError(
      new HoundError(
        'scheduleDogBirthdayNotificationsForDog',
        scheduleDogBirthdayNotificationsForDog,
        undefined,
        error,
      ),
    );
  }
}

async function scheduleDogBirthdayNotificationsForUser(familyId: string, userId: string): Promise<void> {
  try {
    scheduleLogger.debug(`Scheduling dog birthday notifications for user ${userId} in family ${familyId}`);

    const generalPoolConnection = await getPoolConnection(DatabasePools.general);
    let dogs: DogsRow[] = [];

    try {
      dogs = await databaseQuery<DogsRow[]>(
        generalPoolConnection,
        `SELECT ${dogsColumns}
        FROM dogs d
        WHERE d.familyId = ? AND d.dogIsDeleted = 0 AND d.dogBirthday IS NOT NULL`,
        [familyId],
      );
    }
    finally {
      generalPoolConnection.release();
    }

    await Promise.all(
      dogs.map(async (dog) => scheduleDogBirthdayNotificationsForDog(familyId, dog.dogUUID, dog)),
    );
  }
  catch (error) {
    logServerError(
      new HoundError(
        'scheduleDogBirthdayNotificationsForUser',
        scheduleDogBirthdayNotificationsForUser,
        undefined,
        error,
      ),
    );
  }
}

export {
  scheduleDogBirthdayNotificationsForDog,
  scheduleDogBirthdayNotificationsForUser,
};
