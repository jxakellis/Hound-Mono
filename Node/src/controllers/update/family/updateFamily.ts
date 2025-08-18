import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { createFamilyMemberJoinNotification, createFamilyLockedNotification } from '../../../main/tools/notifications/alert/createFamilyNotification.js';
import { type FamiliesRow, familiesColumns } from '../../../main/types/rows/FamiliesRow.js';

import { getFamilyMembersForFamilyId, getFamilyForUserId } from '../../get/family/getFamily.js';
import { getActiveTransaction } from '../../get/getTransactions.js';
import { addUserToAllReminderNotifications } from '../reminders/updateReminderRecipientFamily.js';

/**
* Helper method for createFamilyForUserId, goes through checks to attempt to add user to desired family
*/
async function addFamilyMember(databaseConnection: Queryable, userId: string, forFamilyCode: string): Promise<void> {
  const familyCode = forFamilyCode.toUpperCase();

  // retrieve information about the family linked to the familyCode
  const familiesResult = await databaseQuery<FamiliesRow[]>(
    databaseConnection,
    `SELECT ${familiesColumns}
    FROM families f
    WHERE familyCode = ?
    LIMIT 1`,
    [familyCode],
  );

  const familyForFamilyCode = familiesResult.safeIndex(0);

  // make sure the familyCode was valid by checking if it matched a family
  if (familyForFamilyCode === undefined || familyForFamilyCode === null) {
    // result length is zero so there are no families with that familyCode
    throw new HoundError('familyForFamilyCode missing; familyCode is not linked to any family', addFamilyMember, ERROR_CODES.FAMILY.JOIN.FAMILY_CODE_INVALID);
  }

  // the familyCode is valid and linked to an UNLOCKED family
  const userCurrentFamily = await getFamilyForUserId(databaseConnection, userId);

  if (userCurrentFamily !== undefined && userCurrentFamily !== null) {
    throw new HoundError('You are already in a family', addFamilyMember, ERROR_CODES.FAMILY.JOIN.IN_FAMILY_ALREADY);
  }

  // Don't use .familyActiveSubscription property: the property wasn't assigned to the request due to the user not being in a family (only assigned with familyId is path param)
  const familyActiveSubscription = await getActiveTransaction(databaseConnection, familyForFamilyCode.familyHeadUserId);
  const familyMembers = await getFamilyMembersForFamilyId(databaseConnection, familyForFamilyCode.familyId);

  if (familyActiveSubscription === undefined || familyActiveSubscription === null) {
    throw new HoundError('familyActiveSubscription missing', addFamilyMember, ERROR_CODES.VALUE.MISSING);
  }

  // the family is either at the limit of family members is exceeds the limit, therefore no new users can join
  if (familyMembers.length >= familyActiveSubscription.numberOfFamilyMembers) {
    throw new HoundError(`Family member limit of ${familyActiveSubscription.numberOfFamilyMembers} exceeded`, addFamilyMember, ERROR_CODES.FAMILY.LIMIT.FAMILY_MEMBER_TOO_LOW);
  }

  // familyCode validated and user is not a family member in any family
  // insert the user into the family as a family member.
  await databaseQuery(
    databaseConnection,
    `INSERT INTO familyMembers
      (
        userId,
        familyId,
        familyMemberJoinDate
        )
        VALUES (
          ?,
          ?,
          UTC_TIMESTAMP(3)
          )`,
    [
      userId,
      familyForFamilyCode.familyId,
      // none, default value
    ],
  );

  await addUserToAllReminderNotifications(databaseConnection, familyForFamilyCode.familyId, userId);

  const { offerIdentifier, transactionId } = familyActiveSubscription;

  if (offerIdentifier !== undefined && offerIdentifier !== null) {
    // A new family member joined a family with a subscription that has an offer code, keep track that offer identifier was utilized
    await databaseQuery(
      databaseConnection,
      `UPDATE transactions
              SET didUtilizeOfferIdentifier = 1
              WHERE transactionId = ?`,
      [transactionId],
    );
  }

  await createFamilyMemberJoinNotification(databaseConnection, userId, familyForFamilyCode.familyId);
}

export { addFamilyMember };
