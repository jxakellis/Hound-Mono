import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { databaseQuery, type SQLPrimitiveType } from '../../../main/database/databaseQuery.js';
import type { Queryable } from '../../../main/types/Queryable.js';
import { getFamilyForUserId } from '../../get/family/getFamily.js';
import {
  getTransactionLinksForFamilyId,
  getTransactionLinksForTransactionIds,
  getTransactionLinksForUserId,
} from '../../get/transactions/getTransactionLinks.js';

async function createTransactionLinksIfNotExists(
  databaseConnection: Queryable,
  transactionIds: number[],
  userId: string,
  familyId: string,
): Promise<void> {
  if (transactionIds.length === 0) return;
  const uniqueTransactionIds = Array.from(new Set(transactionIds));

  const existingLinks = await getTransactionLinksForTransactionIds(databaseConnection, uniqueTransactionIds);

  const family = await getFamilyForUserId(databaseConnection, userId);
  if (family === undefined || family === null || family.familyHeadUserId !== userId || family.familyId !== familyId) {
    throw new HoundError('You are not the family head', createTransactionLinksIfNotExists, ERROR_CODES.PERMISSION.INVALID.FAMILY);
  }

  existingLinks.forEach((existingLink) => {
    if (existingLink.userId !== userId) {
      throw new HoundError(
        'Unable to restore purchases; this subscription is linked to another account or family',
        createTransactionLinksIfNotExists,
        ERROR_CODES.FAMILY.SUBSCRIPTION.DIFFERENT_ACCOUNT,
      );
    }
    if (existingLink.familyId !== familyId) {
      throw new HoundError(
        'Unable to restore purchases; this subscription is linked to another account or family',
        createTransactionLinksIfNotExists,
        ERROR_CODES.FAMILY.SUBSCRIPTION.DIFFERENT_ACCOUNT,
      );
    }
  });

  const [userLinks, familyLinks] = await Promise.all([
    getTransactionLinksForUserId(databaseConnection, userId),
    getTransactionLinksForFamilyId(databaseConnection, familyId),
  ]);

  if (userLinks.some((tl) => tl.familyId !== familyId)) {
    throw new HoundError(
      'Unable to restore purchases; this subscription is linked to another account or family',
      createTransactionLinksIfNotExists,
      ERROR_CODES.FAMILY.SUBSCRIPTION.DIFFERENT_ACCOUNT,
    );
  }

  if (familyLinks.some((tl) => tl.userId !== userId)) {
    throw new HoundError(
      'Unable to restore purchases; this subscription is linked to another account or family',
      createTransactionLinksIfNotExists,
      ERROR_CODES.FAMILY.SUBSCRIPTION.DIFFERENT_ACCOUNT,
    );
  }

  const existingTransactionIds = new Set<number>(existingLinks.map((el) => el.transactionId));

  const params2D: SQLPrimitiveType[][] = uniqueTransactionIds
    .filter((tId) => !existingTransactionIds.has(tId))
    .map((transactionId) => [transactionId, userId, familyId]);

  if (params2D.length === 0) return;

  // There can sometimes be a race condition between frontend /transaction call and ASSN notification for creating a transaction
  // The above checks can be valid at the same time but by the time the transactions are commited it can be invalid, thus add ON DUPLICATE to fix
  await databaseQuery(
    databaseConnection,
    `INSERT INTO transactionLinks (transactionId, userId, familyId) VALUES ?
    ON DUPLICATE KEY UPDATE userId = VALUES(userId), familyId = VALUES(familyId)`,
    [params2D],
  );
}

export { createTransactionLinksIfNotExists };
