import { databaseQuery } from '../../../main/database/databaseQuery.js';
import type { Queryable } from '../../../main/types/Queryable.js';

async function deleteTransactionLinksForFamilyId(databaseConnection: Queryable, familyId: string): Promise<void> {
  await databaseQuery(
    databaseConnection,
    'DELETE FROM transactionLinks WHERE familyId = ?',
    [familyId],
  );
}

export { deleteTransactionLinksForFamilyId };
