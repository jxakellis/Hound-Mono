import { scheduleLogger } from '../../../../logging/loggers.js';
import { DatabasePools, getPoolConnection } from '../../../../database/databaseConnections.js';
import { databaseQuery } from '../../../../database/databaseQuery.js';
import { logServerError } from '../../../../logging/logServerError.js';
import { HoundError } from '../../../../config/errors.js';
import { type DogsRow, dogsColumns } from '../../../../types/rows/DogsRow.js';
import { scheduleDogBirthdayNotificationsForDog } from './scheduleDogBirthdayNotifications.js';
import { cancelAllDogBirthdayNotifications } from './cancelDogBirthdayNotifications.js';

async function restoreDogBirthdayNotificationsForAllFamilies(): Promise<void> {
  try {
    scheduleLogger.debug('restoreDogBirthdayNotificationsForAllFamilies');

    cancelAllDogBirthdayNotifications();

    const generalPoolConnection = await getPoolConnection(DatabasePools.general);
    let dogs: DogsRow[] = [];

    try {
      dogs = await databaseQuery<DogsRow[]>(
        generalPoolConnection,
        `SELECT ${dogsColumns}
        FROM dogs d
        WHERE d.dogIsDeleted = 0 AND d.dogBirthday IS NOT NULL`,
      );
    }
    finally {
      generalPoolConnection.release();
    }

    scheduleLogger.info(`restoreDogBirthdayNotificationsForAllFamilies: restoring ${dogs.length} dog birthday notifications`);

    await Promise.all(
      dogs.map(async (dog) => scheduleDogBirthdayNotificationsForDog(dog.familyId, dog.dogUUID, dog)),
    );
  }
  catch (error) {
    logServerError(
      new HoundError(
        'restoreDogBirthdayNotificationsForAllFamilies',
        restoreDogBirthdayNotificationsForAllFamilies,
        undefined,
        error,
      ),
    );
  }
}

export {
  restoreDogBirthdayNotificationsForAllFamilies,
};
