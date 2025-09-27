import { scheduleLogger } from '../../../../logging/loggers.js';
import { useReusableGeneralConnection } from '../../../../database/databaseConnections.js';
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

    let dogs: DogsRow[] = [];

    await useReusableGeneralConnection(async (generalConnection) => {
      dogs = await databaseQuery<DogsRow[]>(
        generalConnection,
        `SELECT ${dogsColumns}
        FROM dogs d
        WHERE d.dogIsDeleted = 0 AND d.dogBirthday IS NOT NULL`,
      );
    });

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
