import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { SUBSCRIPTION } from '../../../main/config/constants.js';
import { type TransactionsRow, transactionsColumns } from '../../../main/types/rows/TransactionsRow.js';
import { getTransactionLinksForTransactionIds } from './getTransactionLinks.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { getPrivateUsersForAppAccountTokens } from '../users/getUser.js';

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

async function getOrphanedTransactionIds(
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

async function getValidTransactionsForOriginalTransactionIdsHelper(
  databaseConnection: Queryable,
  originalTransactionIds: number[],
): Promise<Map<number, Set<number>>> {
  if (originalTransactionIds.length === 0) return new Map();

  const results = await databaseQuery<{ originalTransactionId: number; transactionId: number }[]>(
    databaseConnection,
    `SELECT t.originalTransactionId, t.transactionId
     FROM transactions t
     WHERE t.originalTransactionId IN (?)
       AND t.revocationReason IS NULL
     ORDER BY purchaseDate DESC, expiresDate DESC`,
    [originalTransactionIds],
  );

  const byOrigTransId = new Map<number, Set<number>>();
  for (let i = 0; i < results.length; i += 1) {
    const row = results[i];
    if (!byOrigTransId.has(row.originalTransactionId)) {
      byOrigTransId.set(row.originalTransactionId, new Set<number>());
    }
    byOrigTransId.get(row.originalTransactionId)!.add(row.transactionId);
  }
  return byOrigTransId;
}

type TransactionUserLookup = {
  transactionId: number;
  originalTransactionId: number;
  appAccountToken: string;
};

type TransactionUserResult = {
  transactionId: number;
  userId?: string;
};

async function getTransactionsOwners(
  databaseConnection: Queryable,
  lookups: TransactionUserLookup[],
): Promise<TransactionUserResult[]> {
  if (lookups.length === 0) return [];

  // Gather unique ids/tokens once.
  const uniqueTransactionIds = Array.from(new Set(lookups.map((l) => l.transactionId)));
  const uniqueOriginalTransactionIds = Array.from(new Set(lookups.map((l) => l.originalTransactionId)));
  const uniqueAppAccountTokens = Array.from(
    new Set(lookups.map((l) => l.appAccountToken).filter((t): t is string => t !== undefined && t !== null && t !== '')),
  );

  // Direct links: transactionId -> userId.
  const directLinks = await getTransactionLinksForTransactionIds(databaseConnection, uniqueTransactionIds);
  const directUserIdByTransactionId = new Map<number, string>();
  for (let i = 0; i < directLinks.length; i += 1) {
    const tl = directLinks[i];
    if (!directUserIdByTransactionId.has(tl.transactionId)) {
      directUserIdByTransactionId.set(tl.transactionId, tl.userId);
    }
  }

  // OriginalTransactionId -> Set<transactionId>.
  const originalTransactionIdToTransactionIds = await getValidTransactionsForOriginalTransactionIdsHelper(
    databaseConnection,
    uniqueOriginalTransactionIds,
  );

  // transactionId -> originalTransactionId.
  const transactionIdToOriginalTransactionId = new Map<number, number>();
  originalTransactionIdToTransactionIds.forEach((txSet, originalTransactionId) => {
    txSet.forEach((txId) => transactionIdToOriginalTransactionId.set(txId, originalTransactionId));
  });

  // Collect all sibling transactionIds we might need links for (only for unresolved inputs).
  const siblingTransactionIds = new Set<number>();
  lookups.forEach((lookup) => {
    const { transactionId, originalTransactionId } = lookup;

    if (directUserIdByTransactionId.has(transactionId)) return;

    const txSet = originalTransactionIdToTransactionIds.get(originalTransactionId);
    if (txSet !== undefined && txSet !== null) txSet.forEach((txId) => siblingTransactionIds.add(txId));
  });

  // Fetch links for siblings in one call.
  const siblingLinks = await getTransactionLinksForTransactionIds(databaseConnection, Array.from(siblingTransactionIds));
  const transactionIdToUserId = new Map<number, string>();
  siblingLinks.forEach((siblingLink) => {
    if (transactionIdToUserId.has(siblingLink.transactionId)) return;
    transactionIdToUserId.set(siblingLink.transactionId, siblingLink.userId);
  });

  // For each originalTransactionId, collect the set of linked userIds from its sibling transactions.
  const originalTransactionIdToUserIds = new Map<number, Set<string>>();
  transactionIdToUserId.forEach((userId, transactionId) => {
    const originalTransactionId = transactionIdToOriginalTransactionId.get(transactionId);
    if (originalTransactionId === undefined || originalTransactionId === null) return;
    if (!originalTransactionIdToUserIds.has(originalTransactionId)) originalTransactionIdToUserIds.set(originalTransactionId, new Set<string>());
    originalTransactionIdToUserIds.get(originalTransactionId)!.add(userId);
  });

  const appAccountTokenToUser = await getPrivateUsersForAppAccountTokens(databaseConnection, uniqueAppAccountTokens);

  // Build results in input order using precedence: direct > siblings (unique) > token > undefined.
  const results: TransactionUserResult[] = [];
  lookups.forEach((lookup) => {
    const { transactionId, originalTransactionId, appAccountToken } = lookup;

    // transaction's transactionId is linked to a userId
    const directUserId = directUserIdByTransactionId.get(transactionId);
    if (directUserId !== undefined && directUserId !== null) {
      results.push({ transactionId, userId: directUserId });
      return;
    }

    // transaction's  originalTransactionId is linked to other transactions (siblings of this transaction) with userIds
    const siblingUserIds = originalTransactionIdToUserIds.get(originalTransactionId);
    if (siblingUserIds !== undefined && siblingUserIds !== null) {
      if (siblingUserIds.size === 1) {
        results.push({ transactionId, userId: Array.from(siblingUserIds)[0] });
        return;
      }
      if (siblingUserIds.size > 1) {
        throw new HoundError(
          `Impossible condition reached. Found multiple userIds [${Array.from(siblingUserIds).join(', ')}] for ${transactionId} transactionId and ${originalTransactionId} originalTransactionId`,
          getTransactionsOwners,
          ERROR_CODES.VALUE.INVALID,
        );
      }
    }

    // transaction's appAccountToken is linked to to a user
    const appAccountTokenUser = (appAccountToken !== undefined && appAccountToken !== null && appAccountToken !== '')
      ? appAccountTokenToUser.get(appAccountToken)
      : undefined;
    if (appAccountTokenUser !== undefined && appAccountTokenUser !== null) {
      results.push({ transactionId, userId: appAccountTokenUser.userId });
      return;
    }

    // Nothing found.
    results.push({ transactionId, userId: undefined });
  });

  return results;
}

export {
  getActiveTransactionForFamilyId,
  getValidTransactionsForFamilyId,
  getOrphanedTransactionIds,
  getTransactionsOwners,
};
