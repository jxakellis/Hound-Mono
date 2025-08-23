import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { databaseQuery } from '../../../main/database/databaseQuery.js';
import type { Queryable } from '../../../main/types/Queryable.js';
import { getTransactionLinkForTransactionId } from '../../get/transactions/getTransactionLinks.js';

async function createTransactionLinkIfNotExists(databaseConnection: Queryable, transactionId: number, userId: string, familyId: string): Promise<void> {
  const existingLink = await getTransactionLinkForTransactionId(databaseConnection, transactionId);

  if (existingLink !== undefined) {
    if (existingLink.userId !== userId) {
      throw new HoundError('Transaction belongs to a different user', createTransactionLinkIfNotExists, ERROR_CODES.FAMILY.SUBSCRIPTION.DIFFERENT_ACCOUNT);
    }
    if (existingLink.familyId !== familyId) {
      throw new HoundError('Transaction belongs to a different family', createTransactionLinkIfNotExists, ERROR_CODES.FAMILY.SUBSCRIPTION.DIFFERENT_ACCOUNT);
    }
    // link already exists and its valid
    return;
  }

  await databaseQuery(
    databaseConnection,
    'INSERT INTO transactionLinks (transactionId, userId, familyId) VALUES (?, ?, ?)',
    [transactionId, userId, familyId],
  );
}

export { createTransactionLinkIfNotExists };
