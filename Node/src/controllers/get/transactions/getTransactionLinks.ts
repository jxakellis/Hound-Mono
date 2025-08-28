import { databaseQuery } from '../../../main/database/databaseQuery.js';
import type { Queryable } from '../../../main/types/Queryable.js';
import { transactionLinksColumns, type TransactionLinksRow } from '../../../main/types/rows/TransactionLinkRow.js';

async function getTransactionLinksForTransactionIds(
  databaseConnection: Queryable,
  transactionIds: number[],
): Promise<TransactionLinksRow[]> {
  const uniqueTransactionIds = Array.from(new Set(transactionIds));
  if (uniqueTransactionIds.length === 0) {
    return [];
  }
  const results = await databaseQuery<TransactionLinksRow[]>(
    databaseConnection,
    `SELECT ${transactionLinksColumns}
           FROM transactionLinks tl
          WHERE tl.transactionId IN (?)`,
    [uniqueTransactionIds],
  );
  return results;
}

async function getTransactionLinkForTransactionId(
  databaseConnection: Queryable,
  transactionId: number,
): Promise<TransactionLinksRow | undefined> {
  return (await getTransactionLinksForTransactionIds(databaseConnection, [transactionId])).safeIndex(0);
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
