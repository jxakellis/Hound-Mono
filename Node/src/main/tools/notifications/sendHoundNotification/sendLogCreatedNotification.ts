import { alertLogger } from '../../../logging/loggers.js';

import { logServerError } from '../../../logging/logServerError.js';
import { getDogForDogUUID } from '../../../../controllers/get/dogs/getDogs.js';
import { getPublicUserForUserId } from '../../../../controllers/get/users/getUser.js';
import { sendNotificationForAllFamilyExcludingUser } from './sendNotification.js';
import { formatFirstLastName } from '../../../format/formatFirstLastName.js';
import { NOTIFICATION } from '../../../config/constants.js';
import { HoundError } from '../../../config/errors.js';
import { getAllLogActionTypes } from '../../../../controllers/get/types/getLogActionType.js';
import { convertActionTypeToFinalReadable } from '../../../format/formatActionType.js';
import type { Queryable } from '../../../types/Queryable.js';

/**
 * Sends an alert to all of the family members that one of them has logged something.
 */
async function sendLogCreatedNotification(
  databaseConnection: Queryable,
  userId: string,
  familyId: string,
  dogUUID: string,
  logUUID: string,
  logActionTypeId: number,
  logCustomActionName?: string,
): Promise<void> {
  try {
    alertLogger.debug(
      `sendLogCreatedNotification ${userId}, ${familyId}, ${dogUUID}, ${logUUID}, ${logActionTypeId}, ${logCustomActionName}`,
    );
    const [user, notDeletedDog, logActionTypes] = await Promise.all([
      getPublicUserForUserId(databaseConnection, userId),
      getDogForDogUUID(databaseConnection, dogUUID, false, false, undefined),
      getAllLogActionTypes(databaseConnection),
    ]);

    const logActionType = logActionTypes.find((lat) => lat.logActionTypeId === logActionTypeId);

    if (logActionType === undefined || logActionType === null) {
      throw new Error(`logActionType ${logActionTypeId} not found`);
    }

    const abbreviatedFullName = formatFirstLastName(true, user?.userFirstName ?? undefined, user?.userLastName ?? undefined);
    const formattedLogAction = convertActionTypeToFinalReadable(logActionType, true, logCustomActionName);

    // now we can construct the messages
    // Maximum possible length of message: 3 (raw) + 32 (variable) = 35 ( > ALERT_TITLE_LIMIT )
    const alertTitle = `📝 ${notDeletedDog?.dogName}`;

    // Maximum possible length of message: 8 (raw) + 34 (variable) + 32 (variable) = 74 ( <= ALERT_BODY_LIMIT )
    const alertBody = `${abbreviatedFullName} logged ${formattedLogAction}`;

    // Include identifiers so the client can resolve the log when a notification action is taken.
    const customPayload: { dogUUID: string; logUUID: string } = { dogUUID, logUUID };

    // we now have the messages and can send our APN
    sendNotificationForAllFamilyExcludingUser(
      userId,
      familyId,
      NOTIFICATION.CATEGORY.LOG.CREATED,
      alertTitle,
      alertBody,
      customPayload,
    );
  }
  catch (error) {
    logServerError(
      new HoundError(
        'sendLogCreatedNotification',
        sendLogCreatedNotification,
        undefined,
        error,
      ),
    );
  }
}

export { sendLogCreatedNotification };
