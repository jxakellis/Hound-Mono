const privateUsersColumns = `
u.userId,
u.userAppAccountToken,
u.userEmail,
u.userFirstName,
u.userLastName
`;

// TODO rename userIdentifier and sub to appleSub and googleSub
type PrivateUsersRow = {
    // NOTE: database booleans (tinyint(1)) are returned as 0 or 1 numbers, not booleans. therefore, we have to use number instead of boolean
    userId: string
    userAppAccountToken: string
    userEmail?: string
    userFirstName?: string
    userLastName?: string
};

const publicUsersColumns = `
u.userId,
u.userFirstName,
u.userLastName
`;

type PublicUsersRow = {
    // NOTE: database booleans (tinyint(1)) are returned as 0 or 1 numbers, not booleans. therefore, we have to use number instead of boolean
    userId: string
    userFirstName?: string
    userLastName?: string
};

export {
  type PrivateUsersRow,
  privateUsersColumns,
  type PublicUsersRow,
  publicUsersColumns,
};
