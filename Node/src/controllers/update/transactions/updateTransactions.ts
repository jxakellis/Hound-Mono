import { databaseQuery } from '../../../main/database/databaseQuery.js';
import type { Queryable } from '../../../main/types/Queryable.js';

async function clearRenewalStatusFromOldTransactions(databaseConnection: Queryable, userId: string): Promise<void> {
  // Find all other transactions for a userId
  // If it is the most recent, leave its autoRenewStatus alone.
  // Otherwise, it isn't the most recent so can't be renewing and set its renewing to 0.
  await databaseQuery(
    databaseConnection,
    `
    UPDATE transactions t
    JOIN transactionLinks tl ON tl.transactionId = t.transactionId
    JOIN (
      SELECT t.transactionId, t.autoRenewProductId, t.autoRenewStatus
      FROM transactions t
      JOIN transactionLinks tl ON tl.transactionId = t.transactionId
      WHERE tl.userId = ? AND t.revocationReason IS NULL
      ORDER BY purchaseDate DESC
      LIMIT 1
    ) mostRecentTransaction
    SET t.autoRenewStatus =
      CASE
      WHEN t.transactionId = mostRecentTransaction.transactionId THEN mostRecentTransaction.autoRenewStatus
      ELSE 0
    END,
    t.autoRenewProductId =
      CASE
      WHEN t.transactionId = mostRecentTransaction.transactionId AND mostRecentTransaction.autoRenewStatus = 1 THEN mostRecentTransaction.autoRenewProductId
      ELSE t.productId
    END
    WHERE tl.userId = ?`,
    [userId, userId],
  );
}

export { clearRenewalStatusFromOldTransactions };
