const privateUsersColumns = `
u.userId,
u.userAppAccountToken,
u.userEmail,
u.userFirstName,
u.userLastName
`;

type PrivateUsersRow = {
    // NOTE: database booleans (tinyint(1)) are returned as 0 or 1 numbers, not booleans. therefore, we have to use number instead of boolean
    userId: string
    userAppAccountToken: string
    userEmail: string | null | undefined
    userFirstName: string | null | undefined
    userLastName: string | null | undefined
};

const publicUsersColumns = `
u.userId,
u.userFirstName,
u.userLastName
`;

type PublicUsersRow = {
    // NOTE: database booleans (tinyint(1)) are returned as 0 or 1 numbers, not booleans. therefore, we have to use number instead of boolean
    userId: string
    userFirstName: string | null | undefined
    userLastName: string | null | undefined
};

export {
  type PrivateUsersRow,
  privateUsersColumns,
  type PublicUsersRow,
  publicUsersColumns,
};
