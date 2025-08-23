import { createPreviousFamilyForFamilyId } from '../../../controllers/create/family/createPreviousFamily.js';
import { createPreviousFamilyMemberForFamilyId, createPreviousFamilyMemberForUserId } from '../../../controllers/create/family/createPreviousFamilyMember.js';
import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';

import { getFamilyMembersForFamilyId, getFamilyForUserId } from '../../get/family/getFamily.js';

import { createFamilyMemberLeaveNotification } from '../../../main/tools/notifications/alert/createFamilyNotification.js';
import { createUserKickedNotification } from '../../../main/tools/notifications/alert/createUserKickedNotification.js';
import { type TransactionsRow } from '../../../main/types/rows/TransactionsRow.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { SUBSCRIPTION } from '../../../main/config/constants.js';
import { removeUserFromAllReminderNotifications } from '../reminders/deleteReminderRecipientFamily.js';
import { deleteTransactionLinksForFamilyId } from '../transactions/deleteTransactionLink.js';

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

  const promises = [
    deleteTransactionLinksForFamilyId(databaseConnection, familyId),
    createPreviousFamilyForFamilyId(databaseConnection, familyId),
    createPreviousFamilyMemberForFamilyId(databaseConnection, familyId, 'familyDeleted'),
  ];
  await Promise.all(promises);

  await databaseQuery(
    databaseConnection,
    `DELETE dtrr, dtlr, dt, drr, dr, dl, d
    FROM dogs d
    LEFT JOIN dogLogs dl ON d.dogUUID = dl.dogUUID
    LEFT JOIN dogReminders dr ON d.dogUUID = dr.dogUUID
    LEFT JOIN dogReminderRecipient drr ON dr.reminderUUID = drr.reminderUUID
    LEFT JOIN dogTriggers dt ON d.dogUUID = dt.dogUUID
    LEFT JOIN dogTriggerLogReaction dtlr ON dt.triggerUUID = dtlr.triggerUUID
    LEFT JOIN dogTriggerReminderResult dtrr ON dt.triggerUUID = dtrr.triggerUUID
    WHERE d.familyId = ?`,
    [familyId],
  );

  await databaseQuery(
    databaseConnection,
    'DELETE fm FROM familyMembers fm WHERE fm.familyId = ?',
    [familyId],
  );

  await databaseQuery(
    databaseConnection,
    'DELETE f FROM families f WHERE f.familyId = ?',
    [familyId],
  );

  await Promise.all(promises);
}

async function leaveFamilyHelper(databaseConnection: Queryable, userId: string): Promise<void> {
  const family = await getFamilyForUserId(databaseConnection, userId);
  await databaseQuery(
    databaseConnection,
    `INSERT INTO previousFamilyMembers
                      (
                        familyId, userId, familyMemberJoinDate, userFirstName, userLastName, familyMemberLeaveDate, familyMemberLeaveReason
                        ) 
                        SELECT fm.familyId, fm.userId, fm.familyMemberJoinDate, u.userFirstName, u.userLastName, UTC_TIMESTAMP(3), 'userLeft' 
                        FROM familyMembers fm
                        JOIN users u ON fm.userId = u.userId
                        WHERE fm.userId = ?`,
    [userId],
  );

  await databaseQuery(
    databaseConnection,
    'DELETE familyMembers WHERE userId = ?',
    [userId],
  );
  if (family !== undefined) {
    await removeUserFromAllReminderNotifications(databaseConnection, family.familyId, userId);
  }
}

async function kickFamilyMember(databaseConnection: Queryable, userId: string, familyId: string, kickedUserId: string): Promise<void> {
  if (userId === kickedUserId) {
    throw new HoundError('You can\'t kick yourself from your own family', kickFamilyMember, ERROR_CODES.VALUE.INVALID);
  }

  const family = await getFamilyForUserId(databaseConnection, userId);

  if (family === undefined || family === null) {
    throw new HoundError('family missing', kickFamilyMember, ERROR_CODES.VALUE.MISSING);
  }

  if (family.familyHeadUserId !== userId) {
    throw new HoundError('You are not the family head. Only the family head can kick family members', kickFamilyMember, ERROR_CODES.PERMISSION.INVALID.FAMILY);
  }

  await createPreviousFamilyMemberForUserId(databaseConnection, kickedUserId, 'userKicked');

  await databaseQuery(
    databaseConnection,
    'DELETE familyMembers WHERE userId = ?',
    [kickedUserId],
  );

  await removeUserFromAllReminderNotifications(databaseConnection, familyId, userId);

  await createFamilyMemberLeaveNotification(databaseConnection, kickedUserId, familyId);
  await createUserKickedNotification(kickedUserId);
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
    await leaveFamilyHelper(databaseConnection, userId);
    await createFamilyMemberLeaveNotification(databaseConnection, userId, familyId);
  }
}

export { deleteOrLeaveFamily, kickFamilyMember };
