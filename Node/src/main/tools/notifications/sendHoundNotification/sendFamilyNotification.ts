import { alertLogger } from '../../../logging/loggers.js';

import { logServerError } from '../../../logging/logServerError.js';
import { getPublicUserForUserId } from '../../../../controllers/get/users/getUser.js';
import { sendNotificationForAllFamilyExcludingUser } from './sendNotification.js';
import { formatFirstLastName } from '../../../format/formatFirstLastName.js';
import { NOTIFICATION } from '../../../config/constants.js';
import { HoundError } from '../../../config/errors.js';
import type { Queryable } from '../../../types/Queryable.js';

async function abbreviatedFullNameForUserId(databaseConnection: Queryable, userId: string): Promise<string> {
  const result = await getPublicUserForUserId(databaseConnection, userId);
  return formatFirstLastName(true, result?.userFirstName ?? undefined, result?.userLastName ?? undefined);
}

/**
 * Sends an alert to all of the family members that a new member has joined
 */
async function sendFamilyMemberJoinNotification(databaseConnection: Queryable, excludingUserId: string, familyId: string): Promise<void> {
  try {
    alertLogger.debug(`sendFamilyMemberJoinNotification ${excludingUserId}, ${familyId}`);

    const abbreviatedFullName = await abbreviatedFullNameForUserId(databaseConnection, excludingUserId);

    // now we can construct the messages
    // Maximum possible length of message: 30 (raw) + 0 (variable) = 30 ( <= ALERT_TITLE_LIMIT )
    const alertTitle = '🧍 A family member has joined!';

    // Maximum possible length of message: 31 (raw) + 34 (variable) = 65 ( <= ALERT_BODY_LIMIT )
    const alertBody = `Welcome ${abbreviatedFullName} into your Hound family`;

    // we now have the messages and can send our APN
    sendNotificationForAllFamilyExcludingUser(excludingUserId, familyId, NOTIFICATION.CATEGORY.FAMILY.JOIN, alertTitle, alertBody, {});
  }
  catch (error) {
    logServerError(
      new HoundError(
        'sendFamilyMemberJoinNotification',
        sendFamilyMemberJoinNotification,
        undefined,
        error,
      ),
    );
  }
}

/**
 * Sends an alert to all of the family members that one of them has left
 */
async function sendFamilyMemberLeaveNotification(databaseConnection: Queryable, excludingUserId: string, familyId: string): Promise<void> {
  try {
    alertLogger.debug(`sendFamilyMemberLeaveNotification ${excludingUserId}, ${familyId}`);

    const abbreviatedFullName = await abbreviatedFullNameForUserId(databaseConnection, excludingUserId);

    // now we can construct the messages
    // Maximum possible length of message: 28 (raw) + 0 (variable) = 28 ( <= ALERT_TITLE_LIMIT )
    const alertTitle = '🧍 A family member has left!';

    // Maximum possible length of message: 39 (raw) + 34 (variable) = 73 ( <= ALERT_BODY_LIMIT )
    const alertBody = `${abbreviatedFullName} has parted ways with your Hound family`;

    // we now have the messages and can send our APN
    sendNotificationForAllFamilyExcludingUser(excludingUserId, familyId, NOTIFICATION.CATEGORY.FAMILY.LEAVE, alertTitle, alertBody, {});
  }
  catch (error) {
    logServerError(
      new HoundError(
        'sendFamilyMemberLeaveNotification',
        sendFamilyMemberLeaveNotification,
        undefined,
        error,
      ),
    );
  }
}

export {
  sendFamilyMemberJoinNotification,
  sendFamilyMemberLeaveNotification,
};
