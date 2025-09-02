import { alertLogger } from '../../../logging/loggers.js';

import { logServerError } from '../../../logging/logServerError.js';
import { getLogForLogUUID } from '../../../../controllers/get/logs/getLogs.js';
import { getPublicUserForUserId } from '../../../../controllers/get/users/getUser.js';
import { sendNotificationForUser } from '../apn/sendNotification.js';
import { formatFirstLastName } from '../../../format/formatFirstLastName.js';
import { NOTIFICATION } from '../../../config/constants.js';
import { HoundError } from '../../../config/errors.js';
import { getAllLogActionTypes } from '../../../../controllers/get/types/getLogActionType.js';
import { convertActionTypeToFinalReadable } from '../../../../main/format/formatActionType.js';
import type { Queryable } from '../../../../main/types/Queryable.js';
import { getDogForDogUUID } from '../../../../controllers/get/dogs/getDogs.js';

async function createLogLikeNotification(databaseConnection: Queryable, likerUserId: string, dogUUID: string, logUUID: string): Promise<void> {
  try {
    alertLogger.debug(`createLogLikeNotification ${likerUserId}, ${logUUID}`);

    const log = await getLogForLogUUID(databaseConnection, logUUID, false);
    const dog = await getDogForDogUUID(databaseConnection, dogUUID, false, false);

    if (log === undefined || log === null) {
      throw new Error(`log ${logUUID} not found`);
    }
    if (dog === undefined || dog === null) {
      throw new Error(`dog ${dogUUID} not found`);
    }

    const [liker, logActionTypes] = await Promise.all([
      getPublicUserForUserId(databaseConnection, likerUserId),
      getAllLogActionTypes(databaseConnection),
    ]);

    if (log.logCreatedBy === likerUserId) {
      return;
    }

    const logActionType = logActionTypes.find((lat) => lat.logActionTypeId === log.logActionTypeId);
    if (logActionType === undefined || logActionType === null) {
      throw new Error(`logActionType ${log.logActionTypeId} not found`);
    }

    const abbreviatedFullName = formatFirstLastName(true, liker?.userFirstName ?? undefined, liker?.userLastName ?? undefined);
    const formattedLogAction = convertActionTypeToFinalReadable(logActionType, true, log.logCustomActionName);
    const { dogName } = dog;

    // Maximum possible length of message: 3 (raw) + 32 (variable) = 35 ( > ALERT_TITLE_LIMIT )
    const alertTitle = `❤️ ${formattedLogAction}`;

    // Maximum possible length of message: 8 (raw) + 34 (variable) = 42 ( <= ALERT_BODY_LIMIT )
    const alertBody = `${abbreviatedFullName} liked ${dogName}'s log`;

    const customPayload = { dogUUID, logUUID };

    sendNotificationForUser(
      log.logCreatedBy,
      NOTIFICATION.CATEGORY.LOG.LIKED,
      alertTitle,
      alertBody,
      customPayload,
    );
  }
  catch (error) {
    logServerError(
      new HoundError(
        'createLogLikeNotification',
        createLogLikeNotification,
        undefined,
        error,
      ),
    );
  }
}

export { createLogLikeNotification };
