import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { type PrivateCombinedUsersInformation } from '../../../main/types/rows/CompositeRow.js';
import { userConfigurationColumns } from '../../../main/types/rows/UserConfigurationRow.js';
import { type PublicUsersRow, privateUsersColumns, publicUsersColumns } from '../../../main/types/rows/UsersRow.js';

/**
* If the query is successful, returns the user for the userIdentifier.
 *  If a problem is encountered, creates and throws custom error
 */
async function getPrivateCombinedUsersInformation(databaseConnection: Queryable, userId: string): Promise<PrivateCombinedUsersInformation | undefined> {
  const result = await databaseQuery<PrivateCombinedUsersInformation[]>(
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
  getPrivateCombinedUsersInformation, getPublicUserForUserId, getPublicUserForUserIdentifier, getPublicUserForSub, getPublicUserForAppAccountToken,
};
