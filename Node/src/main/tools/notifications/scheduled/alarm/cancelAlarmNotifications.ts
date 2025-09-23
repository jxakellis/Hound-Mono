import { scheduleLogger } from '../../../../logging/loggers.js';
import { DatabasePools, getPoolConnection } from '../../../../database/databaseConnections.js';
import { databaseQuery } from '../../../../database/databaseQuery.js';

import { logServerError } from '../../../../logging/logServerError.js';
import { type DogRemindersRow, dogRemindersColumns } from '../../../../types/rows/DogRemindersRow.js';
import { HoundError } from '../../../../config/errors.js';
import { schedule } from '../schedule.js';

async function cancelJobForFamilyForReminder(familyId: string, reminderUUID: string): Promise<void> {
  // attempt to locate job that has the userId and reminderUUID
  const jobKey = `Family${familyId}Reminder${reminderUUID}`;
  const job = schedule.scheduledJobs[jobKey];

  if (job === undefined || job === null) {
    return;
  }

  scheduleLogger.debug(`Cancelling job: ${job}`);
  job.cancel();
  scheduleLogger.debug(`Cancelled job; count is now ${Object.keys(schedule.scheduledJobs).length}`);
}

async function cancelAlarmNotificationsForFamily(familyId: string): Promise<void> {
  try {
    scheduleLogger.debug(`cancelAlarmNotificationsForFamily ${familyId}`);

    // This pool connection is obtained manually here. Therefore we must also release it manually.
    // Therefore, we need to be careful in our usage of this pool connection, as if errors get thrown, then it could escape the block and be unused
    const generalPoolConnection = await getPoolConnection(DatabasePools.general);

    let reminders: DogRemindersRow[];
    try {
      // get all the reminders for the family
      reminders = await databaseQuery<DogRemindersRow[]>(
        generalPoolConnection,
        `SELECT ${dogRemindersColumns}
      FROM dogReminders dr
      JOIN dogs d ON dr.dogUUID = d.dogUUID
      WHERE d.familyId = ? AND d.dogIsDeleted = 0 AND dr.reminderIsDeleted = 0 `,
        [familyId],
      );
    }
    finally {
      generalPoolConnection.release();
    }

    reminders.forEach((reminder) => cancelJobForFamilyForReminder(familyId, reminder.reminderUUID));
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
  cancelJobForFamilyForReminder(familyId, reminderUUID);
}

export {
  cancelAlarmNotificationsForFamily, cancelAlarmNotificationsForReminder,
};
