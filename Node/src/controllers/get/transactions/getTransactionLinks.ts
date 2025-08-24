import { databaseQuery } from '../../../main/database/databaseQuery.js';
import type { Queryable } from '../../../main/types/Queryable.js';
import { transactionLinksColumns, type TransactionLinksRow } from '../../../main/types/rows/TransactionLinkRow.js';

async function getTransactionLinkForTransactionId(
  databaseConnection: Queryable,
  transactionId: number,
): Promise<TransactionLinksRow | undefined> {
  const result = await databaseQuery<TransactionLinksRow[]>(
    databaseConnection,
    `SELECT ${transactionLinksColumns}
           FROM transactionLinks tl
          WHERE tl.transactionId = ?
          LIMIT 1`,
    [transactionId],
  );
  return result.safeIndex(0);
}

async function getTransactionLinksForTransactionIds(
  databaseConnection: Queryable,
  transactionIds: number[],
): Promise<TransactionLinksRow[]> {
  if (transactionIds.length === 0) {
    return [];
  }
  const results = await databaseQuery<TransactionLinksRow[]>(
    databaseConnection,
    `SELECT ${transactionLinksColumns}
           FROM transactionLinks tl
          WHERE tl.transactionId IN (?)`,
    [transactionIds],
  );
  return results;
}

async function getTransactionLinksForUserId(
  databaseConnection: Queryable,
  userId: string,
): Promise<TransactionLinksRow[]> {
  return databaseQuery<TransactionLinksRow[]>(
    databaseConnection,
    `SELECT ${transactionLinksColumns}
           FROM transactionLinks tl
          WHERE tl.userId = ?`,
    [userId],
  );
}

async function getTransactionLinksForFamilyId(
  databaseConnection: Queryable,
  familyId: string,
): Promise<TransactionLinksRow[]> {
  return databaseQuery<TransactionLinksRow[]>(
    databaseConnection,
    `SELECT ${transactionLinksColumns}
           FROM transactionLinks tl
          WHERE tl.familyId = ?`,
    [familyId],
  );
}

export {
  getTransactionLinkForTransactionId,
  getTransactionLinksForTransactionIds,
  getTransactionLinksForUserId,
  getTransactionLinksForFamilyId,
};
