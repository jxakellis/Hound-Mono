import { createPreviousFamilyMemberForFamilyId, createPreviousFamilyMemberForUserId } from '../../../controllers/create/family/createPreviousFamilyMember.js';
import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';

import { getFamilyMembersForFamilyId, getFamilyForUserId } from '../../get/family/getFamily.js';

import { sendFamilyMemberLeaveNotification } from '../../../main/tools/notifications/sendHoundNotification/sendFamilyNotification.js';
import { sendUserKickedNotification } from '../../../main/tools/notifications/sendHoundNotification/sendUserKickedNotification.js';
import { type TransactionsRow } from '../../../main/types/rows/TransactionsRow.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { SUBSCRIPTION } from '../../../main/config/constants.js';
import {
  cancelDogBirthdayNotificationsForFamily,
  cancelDogBirthdayNotificationsForUser,
} from '../../../main/tools/notifications/scheduled/birthday/cancelDogBirthdayNotifications.js';
import { cancelAlarmNotificationsForFamily } from '../../../main/tools/notifications/scheduled/alarm/cancelAlarmNotifications.js';

async function deleteFamilyHelper(databaseConnection: Queryable, familyId: string, familyActiveSubscription: TransactionsRow): Promise<void> {
  const familyMembers = await getFamilyMembersForFamilyId(databaseConnection, familyId);

  if (familyMembers.length > 1) {
    throw new HoundError('Family still contains multiple members', deleteFamilyHelper, ERROR_CODES.FAMILY.LEAVE.STILL_FAMILY_MEMBERS);
  }

  /*
  If the active subscription's productId isn't DEFAULT_SUBSCRIPTION_PRODUCT_ID, that means the family has an active subscription
  If the active subscription is auto-renewal status is true or undefined, then we can't let the user delete their family.
  This is because the subscription could auto-renew after the user left their existing family.
  This would cause problems, as if they are in a new family as a non-family head or are in no family, as the subscription cannot attach anywhere.

  Only accept if there is no active subscription or the active subscription isn't auto-renewing
  */

  if (familyActiveSubscription.productId !== SUBSCRIPTION.DEFAULT_SUBSCRIPTION_PRODUCT_ID
    && familyActiveSubscription.autoRenewStatus === 1) {
    throw new HoundError('Family still has an auto-renewing, active subscription', deleteFamilyHelper, ERROR_CODES.FAMILY.LEAVE.SUBSCRIPTION_ACTIVE);
  }

  //  The user has no active subscription or manually stopped their subscription from renewing
  //  They will forfeit the rest of their active subscription (if it exists) by deleting their family.
  //  However, they are safe from an accidental renewal

  await createPreviousFamilyMemberForFamilyId(databaseConnection, familyId, 'familyDeleted');

  // dogs, family members, and all sub-nested things will be deleted when the family is deleted
  await databaseQuery(
    databaseConnection,
    'DELETE f FROM families f WHERE f.familyId = ?',
    [familyId],
  );

  await cancelDogBirthdayNotificationsForFamily(familyId);
  await cancelAlarmNotificationsForFamily(familyId);
}

async function leaveFamilyHelper(databaseConnection: Queryable, userId: string, familyId: string): Promise<void> {
  await createPreviousFamilyMemberForUserId(databaseConnection, userId, 'userLeft');

  // user is automatically removed from reminder notifications by FKs
  await databaseQuery(
    databaseConnection,
    'DELETE f FROM familyMembers f WHERE f.userId = ?',
    [userId],
  );

  await cancelDogBirthdayNotificationsForUser(familyId, userId);
  await sendFamilyMemberLeaveNotification(databaseConnection, userId, familyId);
}

async function kickFamilyMember(databaseConnection: Queryable, familyHeadUserId: string, familyId: string, kickedUserId: string): Promise<void> {
  if (familyHeadUserId === kickedUserId) {
    throw new HoundError('You can\'t kick yourself from your own family', kickFamilyMember, ERROR_CODES.VALUE.INVALID);
  }

  const family = await getFamilyForUserId(databaseConnection, familyHeadUserId);

  if (family === undefined || family === null) {
    throw new HoundError('family missing', kickFamilyMember, ERROR_CODES.VALUE.MISSING);
  }

  if (family.familyHeadUserId !== familyHeadUserId) {
    throw new HoundError('You are not the family head. Only the family head can kick family members', kickFamilyMember, ERROR_CODES.PERMISSION.INVALID.FAMILY);
  }

  await createPreviousFamilyMemberForUserId(databaseConnection, kickedUserId, 'userKicked');

  // user is automatically removed from reminder notifications by FKs
  await databaseQuery(
    databaseConnection,
    'DELETE fm FROM familyMembers fm WHERE fm.userId = ?',
    [kickedUserId],
  );

  await cancelDogBirthdayNotificationsForUser(familyId, kickedUserId);
  await sendFamilyMemberLeaveNotification(databaseConnection, kickedUserId, familyId);
  await sendUserKickedNotification(kickedUserId);
}

async function deleteOrLeaveFamily(databaseConnection: Queryable, userId: string, familyId: string, familyActiveSubscription: TransactionsRow): Promise<void> {
  const family = await getFamilyForUserId(databaseConnection, userId);

  if (family === undefined || family === null) {
    throw new HoundError('family missing', deleteOrLeaveFamily, ERROR_CODES.VALUE.MISSING);
  }

  if (family.familyHeadUserId === userId) {
    await deleteFamilyHelper(databaseConnection, familyId, familyActiveSubscription);
  }
  else {
    await leaveFamilyHelper(databaseConnection, userId, familyId);
  }
}

export { deleteOrLeaveFamily, kickFamilyMember };
