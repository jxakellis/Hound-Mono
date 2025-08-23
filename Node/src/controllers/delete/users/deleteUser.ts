import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';

import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';

import { getFamilyForUserId } from '../../get/family/getFamily.js';

import { getActiveTransactionForFamilyId } from '../../get/transactions/getTransactions.js';
import { deleteOrLeaveFamily } from '../family/deleteFamily.js';

async function deleteUserForUserId(databaseConnection: Queryable, userId: string): Promise<void> {
  const family = await getFamilyForUserId(databaseConnection, userId);

  if (family !== undefined && family !== null) {
    const familyActiveSubscription = await getActiveTransactionForFamilyId(databaseConnection, family.familyId);

    if (familyActiveSubscription === undefined || familyActiveSubscription === null) {
      throw new HoundError('familyActiveSubscription missing', deleteUserForUserId, ERROR_CODES.VALUE.MISSING);
    }

    await deleteOrLeaveFamily(databaseConnection, userId, family.familyId, familyActiveSubscription);
  }

  await databaseQuery(
    databaseConnection,
    `INSERT INTO previousUsers
    (
      userId,
      userIdentifier, sub,
      userApplicationUsername,
      userEmail, userEmailVerified,
      userFirstName, userLastName,
      userAccountCreationDate,
      userLatestRequestDate,
      userAccountDeletionDate
      )
      SELECT
      userId,
      userIdentifier, sub,
      userAppAccountToken,
      userEmail, userEmailVerified,
      userFirstName, userLastName,
      userAccountCreationDate,
      UTC_TIMESTAMP(3),
      UTC_TIMESTAMP(3)
      FROM users u
      WHERE userId = ?`,
    [userId],
  );

  await databaseQuery(
    databaseConnection,
    'DELETE uc FROM userConfiguration uc WHERE uc.userId = ?',
    [userId],
  );

  // this must come second due to FK constraint
  await databaseQuery(
    databaseConnection,
    'DELETE u FROM users u WHERE u.userId = ?',
    [userId],
  );
}

export { deleteUserForUserId };
