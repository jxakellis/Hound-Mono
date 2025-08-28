import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { type PrivateUsersWithConfigRow } from '../../../main/types/rows/CompositeRow.js';
import { userConfigurationColumns } from '../../../main/types/rows/UserConfigurationRow.js';
import { type PublicUsersRow, privateUsersColumns, publicUsersColumns } from '../../../main/types/rows/UsersRow.js';

async function getPrivateUsersWithConfigRow(databaseConnection: Queryable, userId: string): Promise<PrivateUsersWithConfigRow | undefined> {
  // TODO FUTURE DEPREC <= 4.2.0 remove fm.familyId
  const result = await databaseQuery<PrivateUsersWithConfigRow[]>(
    databaseConnection,
    `SELECT ${privateUsersColumns}, fm.familyId, ${userConfigurationColumns}
    FROM users u
    JOIN userConfiguration uc ON u.userId = uc.userId
    LEFT JOIN familyMembers fm ON u.userId = fm.userId
    WHERE u.userId = ?
    LIMIT 1`,
    [userId],
  );

  return result.safeIndex(0);
}

async function getPublicUserForUserId(databaseConnection: Queryable, userId?: string): Promise<PublicUsersRow | undefined> {
  const result = await databaseQuery<PublicUsersRow[]>(
    databaseConnection,
    `SELECT ${publicUsersColumns}
    FROM users u
    WHERE u.userId = ?
    LIMIT 1`,
    [userId],
  );

  return result.safeIndex(0);
}

async function getPublicUserForUserIdentifier(databaseConnection: Queryable, userIdentifier?: string): Promise<PublicUsersRow | undefined> {
  const result = await databaseQuery<PublicUsersRow[]>(
    databaseConnection,
    `SELECT ${publicUsersColumns}
    FROM users u
    WHERE u.userIdentifier = ?
    LIMIT 1`,
    [userIdentifier],
  );

  return result.safeIndex(0);
}

async function getPublicUserForSub(databaseConnection: Queryable, sub?: string): Promise<PublicUsersRow | undefined> {
  const result = await databaseQuery<PublicUsersRow[]>(
    databaseConnection,
    `SELECT ${publicUsersColumns}
    FROM users u
    WHERE u.sub = ?
    LIMIT 1`,
    [sub],
  );

  return result.safeIndex(0);
}

async function getPublicUserForAppAccountToken(databaseConnection: Queryable, appAccountToken?: string): Promise<PublicUsersRow | undefined> {
  const result = await databaseQuery<PublicUsersRow[]>(
    databaseConnection,
    `SELECT ${publicUsersColumns}
    FROM users u
    WHERE u.userAppAccountToken = ?
    LIMIT 1`,
    [appAccountToken],
  );

  return result.safeIndex(0);
}

export {
  getPrivateUsersWithConfigRow, getPublicUserForUserId, getPublicUserForUserIdentifier, getPublicUserForSub, getPublicUserForAppAccountToken,
};
