const previousUsersColumns = `
pu.userId,
pu.userIdentifier,
pu.sub,
pu.userApplicationUsername,
pu.userEmail,
pu.userEmailVerified,
pu.userFirstName,
pu.userLastName,
pu.userNotificationToken,
pu.userAccountCreationDate,
pu.userAccountDeletionDate
`;

type PreviousUsersRow = {
    // NOTE: database booleans (tinyint(1)) are returned as 0 or 1 numbers, not booleans. therefore, we have to use number instead of boolean
    userId: string
    userIdentifier?: string
    sub?: string
    userApplicationUsername: string
    userEmail?: string
    userEmailVerified: number
    userFirstName?: string
    userLastName?: string
    userNotificationToken?: string
    userAccountCreationDate: string
    userAccountDeletionDate: string
};

export {
  type PreviousUsersRow,
  previousUsersColumns,
};
