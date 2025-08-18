const previousFamiliesColumns = `
pf.familyId,
pf.userId,
pf.familyCode,
pf.familyAccountCreationDate,
pf.familyAccountDeletionDate
`;

type PreviousFamiliesRow = {
    // NOTE: database booleans (tinyint(1)) are returned as 0 or 1 numbers, not booleans. therefore, we have to use number instead of boolean
    familyId: string
    userId: string
    familyCode: string
    familyAccountCreationDate: Date
    familyAccountDeletionDate: Date
};

export {
  type PreviousFamiliesRow,
  previousFamiliesColumns,
};
