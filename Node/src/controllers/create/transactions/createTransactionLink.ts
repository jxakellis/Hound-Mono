import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { databaseQuery } from '../../../main/database/databaseQuery.js';
import type { Queryable } from '../../../main/types/Queryable.js';
import { getFamilyForUserId } from '../../get/family/getFamily.js';
import {
  getTransactionLinkForTransactionId,
  getTransactionLinksForFamilyId,
  getTransactionLinksForUserId,
} from '../../get/transactions/getTransactionLinks.js';

async function createTransactionLinkIfNotExists(databaseConnection: Queryable, transactionId: number, userId: string, familyId: string): Promise<void> {
  const existingLink = await getTransactionLinkForTransactionId(databaseConnection, transactionId);

  if (existingLink !== undefined) {
    if (existingLink.userId !== userId) {
      throw new HoundError(
        'Unable to restore purchases; this subscription is linked to another account or family',
        createTransactionLinkIfNotExists,
        ERROR_CODES.FAMILY.SUBSCRIPTION.DIFFERENT_ACCOUNT,
      );
    }
    if (existingLink.familyId !== familyId) {
      throw new HoundError(
        'Unable to restore purchases; this subscription is linked to another account or family',
        createTransactionLinkIfNotExists,
        ERROR_CODES.FAMILY.SUBSCRIPTION.DIFFERENT_ACCOUNT,
      );
    }
    return;
  }

  const family = await getFamilyForUserId(databaseConnection, userId);

  if (family === undefined || family === null || family.familyHeadUserId !== userId || family.familyId !== familyId) {
    throw new HoundError('You are not the family head', createTransactionLinkIfNotExists, ERROR_CODES.PERMISSION.INVALID.FAMILY);
  }

  const [userLinks, familyLinks] = await Promise.all([
    getTransactionLinksForUserId(databaseConnection, userId),
    getTransactionLinksForFamilyId(databaseConnection, familyId),
  ]);

  if (userLinks.some((tl) => tl.familyId !== familyId)) {
    throw new HoundError(
      'Unable to restore purchases; this subscription is linked to another account or family',
      createTransactionLinkIfNotExists,
      ERROR_CODES.FAMILY.SUBSCRIPTION.DIFFERENT_ACCOUNT,
    );
  }

  if (familyLinks.some((tl) => tl.userId !== userId)) {
    throw new HoundError(
      'Unable to restore purchases; this subscription is linked to another account or family',
      createTransactionLinkIfNotExists,
      ERROR_CODES.FAMILY.SUBSCRIPTION.DIFFERENT_ACCOUNT,
    );
  }

  await databaseQuery(
    databaseConnection,
    'INSERT INTO transactionLinks (transactionId, userId, familyId) VALUES (?, ?, ?)',
    [transactionId, userId, familyId],
  );
}

export { createTransactionLinkIfNotExists };
