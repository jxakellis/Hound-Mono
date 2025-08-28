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
      // TODO API TRANSACTIONS have this error caught by the frontend and recognized for a custom message. it should a simple hound error that triggers a banner (like all other hound errors). for context, this should be cause by a user hitting the restore transactions button. thus, the message should be something to the effect of "unable to restore purchases. Your active subscription(s) are linked to a different account or family". dont say that verbatim but that the general idea
      throw new HoundError('Transaction belongs to a different user', createTransactionLinkIfNotExists, ERROR_CODES.FAMILY.SUBSCRIPTION.DIFFERENT_ACCOUNT);
    }
    if (existingLink.familyId !== familyId) {
      throw new HoundError('Transaction belongs to a different family', createTransactionLinkIfNotExists, ERROR_CODES.FAMILY.SUBSCRIPTION.DIFFERENT_ACCOUNT);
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
    throw new HoundError('User already linked to a different family', createTransactionLinkIfNotExists, ERROR_CODES.FAMILY.SUBSCRIPTION.DIFFERENT_ACCOUNT);
  }

  if (familyLinks.some((tl) => tl.userId !== userId)) {
    throw new HoundError('Family already linked to a different user', createTransactionLinkIfNotExists, ERROR_CODES.FAMILY.SUBSCRIPTION.DIFFERENT_ACCOUNT);
  }

  await databaseQuery(
    databaseConnection,
    'INSERT INTO transactionLinks (transactionId, userId, familyId) VALUES (?, ?, ?)',
    [transactionId, userId, familyId],
  );
}

export { createTransactionLinkIfNotExists };
