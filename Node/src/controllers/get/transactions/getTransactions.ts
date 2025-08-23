import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { SUBSCRIPTION } from '../../../main/config/constants.js';
import { type TransactionsRow, transactionsColumns } from '../../../main/types/rows/TransactionsRow.js';
import { getTransactionLinkForTransactionId, getTransactionLinksForTransactionIds } from './getTransactionLinks.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { getPublicUserForAppAccountToken } from '../users/getUser.js';

async function getActiveTransactionForFamilyId(databaseConnection: Queryable, familyId: string): Promise<TransactionsRow> {
  const results = await databaseQuery<TransactionsRow[]>(
    databaseConnection,
    // For mrp, we only select transactions that aren't expired, then
    // For mrp, for each productId, we give a rowNumber of 1 to the row that has the greatest (most recent) purchaseDate, then
    // For mrp, for each transaction, we then rank their productId's by level of importance. If importanceA > importanceB, then A is a upgrade and take priority.
    `WITH mostRecentlyPurchasedForEachProductId AS (
        SELECT
            ${transactionsColumns},
            ROW_NUMBER() OVER (PARTITION BY productId ORDER BY purchaseDate DESC) AS rowNumberByProductId,
            CASE
                WHEN productId = 'com.jonathanxakellis.hound.twofamilymemberstwodogs.monthly' THEN 1
                WHEN productId = 'com.jonathanxakellis.hound.fourfamilymembersfourdogs.monthly' THEN 2
                WHEN productId = 'com.jonathanxakellis.hound.sixfamilymemberssixdogs.monthly' THEN 3
                WHEN productId = 'com.jonathanxakellis.hound.tenfamilymemberstendogs.monthly' THEN 4
                WHEN productId = 'com.jonathanxakellis.hound.sixfamilymembers.onemonth' THEN 5
                WHEN productId = 'com.jonathanxakellis.hound.sixfamilymembers.sixmonth' THEN 6
                WHEN productId = 'com.jonathanxakellis.hound.sixfamilymembers.oneyear' THEN 7
                ELSE 0
            END AS productIdCorrespondingRank
        FROM transactions t
        JOIN transactionLinks tl ON t.transactionId = tl.transactionId
        WHERE tl.familyId = ?
        AND t.revocationReason IS NULL AND (TIMESTAMPDIFF(MICROSECOND, UTC_TIMESTAMP(3), expiresDate) >= 0)
    )
    SELECT ${transactionsColumns}
    FROM mostRecentlyPurchasedForEachProductId AS t
    WHERE t.rowNumberByProductId = 1
    ORDER BY t.productIdCorrespondingRank DESC
    LIMIT 1`,
    [familyId],
  );

  const subscription = results.safeIndex(0);

  if (subscription === undefined || subscription === null) {
    return SUBSCRIPTION.DEFAULT_SUBSCRIPTION_OPTION;
  }

  subscription.isActive = 1;
  return subscription;
}

async function getValidTransactionsForOriginalTransactionId(databaseConnection: Queryable, originalTransactionId: number): Promise<TransactionsRow[]> {
  const results = await databaseQuery<TransactionsRow[]>(
    databaseConnection,
    `SELECT ${transactionsColumns}
    FROM transactions t
    WHERE t.originalTransactionId = ? AND t.revocationReason IS NULL
    ORDER BY purchaseDate DESC, expiresDate DESC`,
    [originalTransactionId],
  );

  return results;
}

async function getValidTransactionsForFamilyId(databaseConnection: Queryable, familyId: string): Promise<TransactionsRow[]> {
  const results = await databaseQuery<TransactionsRow[]>(
    databaseConnection,
    `SELECT ${transactionsColumns}
    FROM transactions t
    JOIN transactionLinks tl ON t.transactionId = tl.transactionId
    WHERE tl.familyId = ? AND t.revocationReason IS NULL
    ORDER BY purchaseDate DESC, expiresDate DESC`,
    [familyId],
  );

  // Don't use .familyActiveSubscription property: Want to make sure this function always returns the most updated/accurate information
  const familyActiveSubscription = await getActiveTransactionForFamilyId(databaseConnection, familyId);

  for (let i = 0; i < results.length; i += 1) {
    const subscription = results[i];
    subscription.isActive = (subscription.transactionId === familyActiveSubscription.transactionId) ? 1 : 0;
  }

  return results;
}

async function getTransactionIdsWithoutLinksForAppAccountToken(
  databaseConnection: Queryable,
  appAccountToken: string,
): Promise<number[]> {
  const results = await databaseQuery<{ transactionId: number }[]>(
    databaseConnection,
    `SELECT DISTINCT t.transactionId
    FROM transactions t
    JOIN appStoreServerNotifications assn ON assn.transactionInfoTransactionId = t.transactionId
    LEFT JOIN transactionLinks tl ON tl.transactionId = t.transactionId
    WHERE tl.transactionId IS NULL AND assn.transactionInfoAppAccountToken = ?`,
    [appAccountToken],
  );

  return results.map((row) => row.transactionId);
}

async function getTransactionUserId(databaseConnection: Queryable, transactionId: number, originalTransactionId: number, appAccountToken: string): Promise<string | undefined> {
  const tlResult = await getTransactionLinkForTransactionId(databaseConnection, transactionId);
  if (tlResult !== undefined && tlResult !== null) {
    return tlResult.userId;
  }

  const otResults = await getValidTransactionsForOriginalTransactionId(databaseConnection, originalTransactionId);
  const tlResults = await getTransactionLinksForTransactionIds(databaseConnection, otResults.map((t) => t.transactionId));

  if (tlResults.length > 0) {
    const userIds = Array.from(new Set(tlResults.map((tl) => tl.userId)));

    if (userIds.length !== 1) {
      throw new HoundError(
        `Impossible condition reached. Found ${userIds.join(', ')} userIds for ${transactionId} transactionId and ${originalTransactionId} originalTransactionId`,
        getTransactionUserId,
        ERROR_CODES.VALUE.INVALID,
      );
    }

    return userIds[0];
  }

  const user = await getPublicUserForAppAccountToken(databaseConnection, appAccountToken);
  if (user !== undefined && user !== null) {
    return user.userId;
  }

  return undefined;
}

export {
  getActiveTransactionForFamilyId,
  getValidTransactionsForOriginalTransactionId,
  getValidTransactionsForFamilyId,
  getTransactionIdsWithoutLinksForAppAccountToken,
  getTransactionUserId,
};
