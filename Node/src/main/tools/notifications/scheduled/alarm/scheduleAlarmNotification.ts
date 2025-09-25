import { getReminderNotificationUsersForReminderUUID } from '../../../../../controllers/get/reminders/getReminderRecipient.js';
import { getAllReminderActionTypes } from '../../../../../controllers/get/types/getReminderActionType.js';
import { DatabasePools, getPoolConnection } from '../../../../database/databaseConnections.js';
import { databaseQuery } from '../../../../database/databaseQuery.js';

import { schedule, getScheduledJobCount, hasSchedulerCapacity } from '../schedule.js';
import {
  SCHEDULED_JOB_SUBSYSTEM,
  type ScheduledJobKeyMetadata,
  createScheduledJobKey,
  formatScheduledJobSummary,
  registerScheduledJob,
  unregisterScheduledJob,
} from '../scheduledJobKeyRegistry.js';

import { sendNotificationForFamilyMembers } from '../../sendHoundNotification/sendNotification.js';

import { logServerError } from '../../../../logging/logServerError.js';
import { scheduleLogger } from '../../../../logging/loggers.js';
import { cancelAlarmNotificationsForReminder } from './cancelAlarmNotifications.js';
import { convertActionTypeToFinalReadable } from '../../../../format/formatActionType.js';
import { type DogsRow, dogsColumns } from '../../../../types/rows/DogsRow.js';
import { type DogRemindersRow, dogRemindersColumns } from '../../../../types/rows/DogRemindersRow.js';
import { LIMIT, NOTIFICATION } from '../../../../config/constants.js';
import { HoundError } from '../../../../config/errors.js';

async function sendAPNNotificationForFamilyHelper(familyId: string, reminderUUID: string): Promise<void> {
  try {
    const generalPoolConnection = await getPoolConnection(DatabasePools.general);

    try {
      const [reminderActionTypes, reminders] = await Promise.all([
        getAllReminderActionTypes(generalPoolConnection),
        databaseQuery<(
          DogsRow & DogRemindersRow)[]>(
          generalPoolConnection,
          `SELECT ${dogsColumns}, ${dogRemindersColumns}
              FROM dogReminders dr
              JOIN dogs d ON dr.dogUUID = d.dogUUID
              WHERE d.dogUUID IS NOT NULL AND dr.reminderUUID = ? AND d.dogIsDeleted = 0 AND dr.reminderIsDeleted = 0 AND dr.reminderExecutionDate IS NOT NULL
              LIMIT 1`,
          [reminderUUID],
          ),
      ]);

      const reminder = reminders.safeIndex(0);

      if (reminder === undefined || reminder === null) {
        return;
      }

      // Maximum possible length of message: 2 (raw) + 32 (variable) = 34 (> ALERT_TITLE_LIMIT)
      const alertTitle = `⏱ ${reminder.dogName}`;

      const reminderAction = reminderActionTypes.find((rat) => rat.reminderActionTypeId === reminder.reminderActionTypeId);

      if (reminderAction === undefined || reminderAction === null) {
        throw new Error(`Reminder action type ${reminder.reminderActionTypeId} not found`);
      }

      // Maximum possible length of message: 17 (raw) + 32 (variable) = 49 (<= ALERT_BODY_LIMIT)
      let alertBody = `Lend a hand with ${convertActionTypeToFinalReadable(reminderAction, true, reminder.reminderCustomActionName)}`;

      if (reminder.snoozeExecutionInterval !== undefined && reminder.snoozeExecutionInterval !== null && reminder.snoozeExecutionInterval > 0) {
        // Maximum possible length of message: 45 (raw) + 32 (variable) = 77 (<= ALERT_BODY_LIMIT)
        alertBody = `It's been a bit, remember to lend a hand with ${convertActionTypeToFinalReadable(reminderAction, true, reminder.reminderCustomActionName)}`;
      }

      const notificationRows = await getReminderNotificationUsersForReminderUUID(generalPoolConnection, reminderUUID);
      const userIds = notificationRows.map((n) => n.userId);

      const customPayload = { dogUUID: reminder.dogUUID, reminderUUID, reminderLastModified: reminder.reminderLastModified ?? reminder.reminderCreated };

      if (userIds.length > 0) {
        sendNotificationForFamilyMembers(familyId, userIds, NOTIFICATION.CATEGORY.REMINDER.ALARM, alertTitle, alertBody, customPayload);
      }
    }
    finally {
      generalPoolConnection.release();
    }
  }
  catch (error) {
    logServerError(
      new HoundError(
        'sendAPNNotificationForFamilyHelper',
        sendAPNNotificationForFamilyHelper,
        undefined,
        error,
      ),
    );
  }
}

async function scheduleAlarmNotificationsForFamily(familyId: string, reminderUUID: string, reminderExecutionDate?: Date): Promise<void> {
  try {
    await cancelAlarmNotificationsForReminder(familyId, reminderUUID);

    if (reminderExecutionDate === undefined || reminderExecutionDate === null) {
      return;
    }

    if (new Date() >= reminderExecutionDate) {
      sendAPNNotificationForFamilyHelper(familyId, reminderUUID);
    }
    else {
      const jobMetadata: ScheduledJobKeyMetadata = {
        subsystem: SCHEDULED_JOB_SUBSYSTEM.ALARM,
        identifiers: {
          familyId,
          reminderUUID,
        },
      };
      const jobKey = createScheduledJobKey(jobMetadata);

      if (hasSchedulerCapacity() === false) {
        const scheduledJobCount = getScheduledJobCount();
        const summary = formatScheduledJobSummary(jobMetadata);
        const debugInfo = `Job key: ${jobKey}. Summary: ${summary}. Active jobs: ${scheduledJobCount}. Limit: ${LIMIT.NUMBER_OF_SCHEDULED_JOBS_ALLOWED}.`;

        scheduleLogger.error(
          `Unable to schedule ${summary} as ${jobKey}. Active job count ${scheduledJobCount} reached limit ${LIMIT.NUMBER_OF_SCHEDULED_JOBS_ALLOWED}.`,
        );
        logServerError(
          new HoundError(
            'scheduleAlarmNotificationsForFamily scheduler capacity reached',
            scheduleAlarmNotificationsForFamily,
            undefined,
            undefined,
            debugInfo,
          ),
        );
        unregisterScheduledJob(jobKey, { reason: 'Scheduler capacity reached', jobFound: false });
        return;
      }

      const job = schedule.scheduleJob(jobKey, reminderExecutionDate, async () => {
        try {
          sendAPNNotificationForFamilyHelper(familyId, reminderUUID);
        }
        finally {
          unregisterScheduledJob(jobKey, { reason: 'Job executed', jobFound: true });
        }
      });

      if (job !== undefined && job !== null) {
        registerScheduledJob(jobKey, jobMetadata, { runAt: reminderExecutionDate });
      }
    }
  }
  catch (error) {
    logServerError(
      new HoundError(
        'scheduleAlarmNotificationsForFamily',
        scheduleAlarmNotificationsForFamily,
        undefined,
        error,
      ),
    );
  }
}

export {
  scheduleAlarmNotificationsForFamily,
};
