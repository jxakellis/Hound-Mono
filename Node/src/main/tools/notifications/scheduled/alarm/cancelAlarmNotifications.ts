import { logServerError } from '../../../../logging/logServerError.js';
import { HoundError } from '../../../../config/errors.js';
import {
  SCHEDULED_JOB_SUBSYSTEM,
  type ScheduledJobKeyMetadata,
  cancelScheduledJob,
  cancelScheduledJobs,
  createScheduledJobKey,
} from '../scheduledJobKeyRegistry.js';

async function cancelAlarmNotificationsForFamily(familyId: string): Promise<void> {
  try {
    cancelScheduledJobs({
      subsystem: SCHEDULED_JOB_SUBSYSTEM.ALARM,
      identifiers: { familyId },
    }, { reason: 'Cancel alarm notifications for family' });
  }
  catch (error) {
    logServerError(
      new HoundError(
        'cancelAlarmNotificationsForFamily',
        cancelAlarmNotificationsForFamily,
        undefined,
        error,
      ),
    );
  }
}

async function cancelAlarmNotificationsForReminder(familyId: string, reminderUUID: string): Promise<void> {
  const jobMetadata: ScheduledJobKeyMetadata = {
    subsystem: SCHEDULED_JOB_SUBSYSTEM.ALARM,
    identifiers: {
      familyId,
      reminderUUID,
    },
  };
  const jobKey = createScheduledJobKey(jobMetadata);

  cancelScheduledJob(jobKey, { reason: 'Cancel alarm notifications for reminder' });
}

export {
  cancelAlarmNotificationsForFamily, cancelAlarmNotificationsForReminder,
};
