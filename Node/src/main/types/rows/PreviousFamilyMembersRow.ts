const previousFamilyMembersColumns = `
pfm.familyId,
pfm.userId,
pfm.familyMemberJoinDate,
pfm.userFirstName,
pfm.userLastName,
pfm.familyMemberLeaveDate,
pfm.familyMemberLeaveReason
`;

type FamilyMemberLeaveReasonType = 'userLeft' | 'userKicked' | 'familyDeleted';

type PreviousFamilyMembersRow = {
    // NOTE: database booleans (tinyint(1)) are returned as 0 or 1 numbers, not booleans. therefore, we have to use number instead of boolean
    familyId: string
    userId: string
    familyMemberJoinDate: Date
    userFirstName: string | null | undefined
    userLastName: string | null | undefined
    familyMemberLeaveDate: Date
    familyMemberLeaveReason: FamilyMemberLeaveReasonType
};

export {
  type PreviousFamilyMembersRow,
  type FamilyMemberLeaveReasonType,
  previousFamilyMembersColumns,
};
