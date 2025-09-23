import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { sendFamilyMemberJoinNotification } from '../../../main/tools/notifications/sendHoundNotification/sendFamilyNotification.js';
import { scheduleDogBirthdayNotificationsForUser } from '../../../main/tools/notifications/scheduled/birthday/scheduleDogBirthdayNotifications.js';

import { getFamilyMembersForFamilyId, getFamilyForUserId, getFamilyForFamilyCode } from '../../get/family/getFamily.js';
import { addUserToAllReminderNotifications } from '../reminders/updateReminderRecipientFamily.js';
import { getActiveTransactionForFamilyId } from '../../../controllers/get/transactions/getTransactions.js';

async function addFamilyMember(databaseConnection: Queryable, userId: string, forFamilyCode: string): Promise<void> {
  const familyCode = forFamilyCode.toUpperCase();

  const family = await getFamilyForFamilyCode(databaseConnection, familyCode);
  if (family === undefined || family === null) {
    throw new HoundError('familyForFamilyCode missing; familyCode is not linked to any family', addFamilyMember, ERROR_CODES.FAMILY.JOIN.FAMILY_CODE_INVALID);
  }

  const userCurrentFamily = await getFamilyForUserId(databaseConnection, userId);

  if (userCurrentFamily !== undefined && userCurrentFamily !== null) {
    throw new HoundError('You are already in a family', addFamilyMember, ERROR_CODES.FAMILY.JOIN.IN_FAMILY_ALREADY);
  }

  // Don't use .familyActiveSubscription property: the property wasn't assigned to the request due to the user not being in a family (only assigned with familyId is path param)
  const familyActiveSubscription = await getActiveTransactionForFamilyId(databaseConnection, family.familyId);
  const familyMembers = await getFamilyMembersForFamilyId(databaseConnection, family.familyId);

  if (familyActiveSubscription === undefined || familyActiveSubscription === null) {
    throw new HoundError('familyActiveSubscription missing', addFamilyMember, ERROR_CODES.VALUE.MISSING);
  }

  if (familyMembers.length >= familyActiveSubscription.numberOfFamilyMembers) {
    throw new HoundError(`Family member limit of ${familyActiveSubscription.numberOfFamilyMembers} exceeded`, addFamilyMember, ERROR_CODES.FAMILY.LIMIT.FAMILY_MEMBER_TOO_LOW);
  }

  await databaseQuery(
    databaseConnection,
    `INSERT INTO familyMembers
      (userId, familyId, familyMemberJoinDate)
      VALUES (?, ?, UTC_TIMESTAMP(3))`,
    [
      userId,
      family.familyId,
      // none, default value
    ],
  );

  await addUserToAllReminderNotifications(databaseConnection, family.familyId, userId);

  scheduleDogBirthdayNotificationsForUser(family.familyId, userId);

  const { offerIdentifier, transactionId } = familyActiveSubscription;

  if (offerIdentifier !== undefined && offerIdentifier !== null) {
    await databaseQuery(
      databaseConnection,
      'UPDATE transactions SET didUtilizeOfferIdentifier = 1 WHERE transactionId = ?',
      [transactionId],
    );
  }

  await sendFamilyMemberJoinNotification(databaseConnection, userId, family.familyId);
}

export { addFamilyMember };
