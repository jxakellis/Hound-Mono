import { alertLogger } from '../../../logging/loggers.js';

import { logServerError } from '../../../logging/logServerError.js';
import { getPublicUserForUserId } from '../../../../controllers/get/users/getUser.js';
import { sendNotificationForAllFamilyExcludingUser } from '../apn/sendNotification.js';
import { formatFirstLastName } from '../../../format/formatFirstLastName.js';
import { NOTIFICATION } from '../../../config/constants.js';
import { HoundError } from '../../../config/errors.js';
import type { Queryable } from '../../../../main/types/Queryable.js';

/**
 * Helper function for createFamilyMemberJoinNotification, createFamilyMemberLeaveNotification, createFamilyLockedNotification, and createFamilyPausedNotification
 */
async function abbreviatedFullNameForUserId(databaseConnection: Queryable, userId: string): Promise<string> {
  const result = await getPublicUserForUserId(databaseConnection, userId);
  return formatFirstLastName(true, result?.userFirstName ?? undefined, result?.userLastName ?? undefined);
}

/**
 * Sends an alert to all of the family members that a new member has joined
 */
async function createFamilyMemberJoinNotification(databaseConnection: Queryable, userId: string, familyId: string): Promise<void> {
  try {
    alertLogger.debug(`createFamilyMemberJoinNotification ${userId}, ${familyId}`);

    const abbreviatedFullName = await abbreviatedFullNameForUserId(databaseConnection, userId);

    // now we can construct the messages
    // Maximum possible length of message: 30 (raw) + 0 (variable) = 30 ( <= ALERT_TITLE_LIMIT )
    const alertTitle = '🧍 A family member has joined!';

    // Maximum possible length of message: 31 (raw) + 34 (variable) = 65 ( <= ALERT_BODY_LIMIT )
    const alertBody = `Welcome ${abbreviatedFullName} into your Hound family`;

    // we now have the messages and can send our APN
    sendNotificationForAllFamilyExcludingUser(userId, familyId, NOTIFICATION.CATEGORY.FAMILY.JOIN, alertTitle, alertBody, {});
  }
  catch (error) {
    logServerError(
      new HoundError(
        'createFamilyMemberJoinNotification',
        createFamilyMemberJoinNotification,
        undefined,
        error,
      ),
    );
  }
}

/**
 * Sends an alert to all of the family members that one of them has left
 */
async function createFamilyMemberLeaveNotification(databaseConnection: Queryable, userId: string, familyId: string): Promise<void> {
  try {
    alertLogger.debug(`createFamilyMemberLeaveNotification ${userId}, ${familyId}`);

    const abbreviatedFullName = await abbreviatedFullNameForUserId(databaseConnection, userId);

    // now we can construct the messages
    // Maximum possible length of message: 28 (raw) + 0 (variable) = 28 ( <= ALERT_TITLE_LIMIT )
    const alertTitle = '🧍 A family member has left!';

    // Maximum possible length of message: 39 (raw) + 34 (variable) = 73 ( <= ALERT_BODY_LIMIT )
    const alertBody = `${abbreviatedFullName} has parted ways with your Hound family`;

    // we now have the messages and can send our APN
    sendNotificationForAllFamilyExcludingUser(userId, familyId, NOTIFICATION.CATEGORY.FAMILY.LEAVE, alertTitle, alertBody, {});
  }
  catch (error) {
    logServerError(
      new HoundError(
        'createFamilyMemberLeaveNotification',
        createFamilyMemberLeaveNotification,
        undefined,
        error,
      ),
    );
  }
}

export {
  createFamilyMemberJoinNotification,
  createFamilyMemberLeaveNotification,
};
