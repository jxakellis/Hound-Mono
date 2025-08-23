import { databaseQuery, type Queryable } from '../../../main/database/databaseQuery.js';

async function createPreviousFamilyForFamilyId(databaseConnection: Queryable, familyId: string): Promise<void> {
  await databaseQuery(
    databaseConnection,
    `INSERT INTO previousFamilies
    (
        familyId, familyHeadUserId, familyCode, familyAccountCreationDate, familyAccountDeletionDate
    )
    SELECT familyId, familyHeadUserId, familyCode, familyAccountCreationDate, UTC_TIMESTAMP(3)
    FROM families f
    WHERE familyId = ?`,
    [familyId],
  );
}

export { createPreviousFamilyForFamilyId };
