import { databaseQuery, type Queryable } from '../../../main/database/databaseQuery.js';
import type { FamilyMemberLeaveReasonType } from '../../../main/types/rows/PreviousFamilyMembersRow.js';

async function createPreviousFamilyMemberForUserId(databaseConnection: Queryable, userId: string, reason: FamilyMemberLeaveReasonType): Promise<void> {
  await databaseQuery(
    databaseConnection,
    `INSERT INTO previousFamilyMembers
    (
        familyId, userId, familyMemberJoinDate, userFirstName, userLastName, familyMemberLeaveDate, familyMemberLeaveReason
    ) 
    SELECT fm.familyId, fm.userId, fm.familyMemberJoinDate, u.userFirstName, u.userLastName, UTC_TIMESTAMP(3), ? 
    FROM familyMembers fm
    JOIN users u ON fm.userId = u.userId
    WHERE fm.userId = ?`,
    [reason, userId],
  );
}

async function createPreviousFamilyMemberForFamilyId(databaseConnection: Queryable, familyId: string, reason: FamilyMemberLeaveReasonType): Promise<void> {
  await databaseQuery(
    databaseConnection,
    `INSERT INTO previousFamilyMembers
    (
        familyId, userId, familyMemberJoinDate, userFirstName, userLastName, familyMemberLeaveDate, familyMemberLeaveReason
    ) 
    SELECT fm.familyId, fm.userId, fm.familyMemberJoinDate, u.userFirstName, u.userLastName, UTC_TIMESTAMP(3), ? 
    FROM familyMembers fm
    JOIN users u ON fm.userId = u.userId
    WHERE fm.familyId = ?`,
    [reason, familyId],
  );
}

export { createPreviousFamilyMemberForUserId, createPreviousFamilyMemberForFamilyId };
