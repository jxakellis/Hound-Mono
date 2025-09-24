import { scheduleAlarmNotificationsForFamily } from './scheduleAlarmNotification.js';

import { logServerError } from '../../../../logging/logServerError.js';
import { DatabasePools, getPoolConnection } from '../../../../database/databaseConnections.js';
import { databaseQuery } from '../../../../database/databaseQuery.js';
import { type DogsRow, dogsColumns } from '../../../../types/rows/DogsRow.js';
import { type DogRemindersRow, dogRemindersColumns } from '../../../../types/rows/DogRemindersRow.js';
import { HoundError } from '../../../../config/errors.js';
import { scheduleLogger } from '../../../../../main/logging/loggers.js';

async function restoreAlarmNotificationsForAllFamilies(): Promise<void> {
  try {
    scheduleLogger.debug('restoreAlarmNotificationsForAllFamilies');

    const generalPoolConnection = await getPoolConnection(DatabasePools.general);
    let reminders: (DogsRow & DogRemindersRow)[];
    try {
      reminders = await databaseQuery<(
DogsRow & DogRemindersRow)[]>(
        generalPoolConnection,
        `SELECT ${dogsColumns}, ${dogRemindersColumns}
      FROM dogReminders dr
      JOIN dogs d ON d.dogUUID = dr.dogUUID
      WHERE d.dogIsDeleted = 0
      AND dr.reminderIsDeleted = 0
      AND dr.reminderExecutionDate IS NOT NULL
      AND dr.reminderExecutionDate >= UTC_TIMESTAMP(3)`,
        );
    }
    finally {
      generalPoolConnection.release();
    }

    scheduleLogger.info(`restoreAlarmNotificationsForAllFamilies: restoring ${reminders.length} alarm notifications`);

    await Promise.all(
      reminders.map(async (reminder) => scheduleAlarmNotificationsForFamily(reminder.familyId, reminder.reminderUUID, reminder.reminderExecutionDate ?? undefined)),
    );
  }
  catch (error) {
    logServerError(
      new HoundError(
        'restoreAlarmNotificationsForAllFamilies',
        restoreAlarmNotificationsForAllFamilies,
        undefined,
        error,
      ),
    );
  }
}

export {
  restoreAlarmNotificationsForAllFamilies,
};
