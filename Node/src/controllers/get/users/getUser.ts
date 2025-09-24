import { hash } from '../../../main/format/hash.js';
import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { type PrivateUsersWithConfigRow } from '../../../main/types/rows/CompositeRow.js';
import { userConfigurationColumns } from '../../../main/types/rows/UserConfigurationRow.js';
import {
  type PrivateUsersRow, type PublicUsersRow, privateUsersColumns, publicUsersColumns,
} from '../../../main/types/rows/UsersRow.js';
import { updateUserAppleSubIfHashed } from '../../../controllers/update/users/updateUser.js';

async function getPrivateUsersWithConfigRow(databaseConnection: Queryable, userId: string): Promise<PrivateUsersWithConfigRow | undefined> {
  const result = await databaseQuery<PrivateUsersWithConfigRow[]>(
    databaseConnection,
    `SELECT ${privateUsersColumns}, ${userConfigurationColumns}
    FROM users u
    JOIN userConfiguration uc ON u.userId = uc.userId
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

async function getPublicUserForAppleSub(databaseConnection: Queryable, appleSub?: string): Promise<PublicUsersRow | undefined> {
  let result = await databaseQuery<PublicUsersRow[]>(
    databaseConnection,
    `SELECT ${publicUsersColumns}
    FROM users u
    WHERE u.appleSub = ?
    LIMIT 1`,
    [appleSub],
  );

  if ((result === undefined || result === null) && appleSub !== undefined && appleSub !== null) {
    // in legacy, we used to hash the appleSub b/c we thought it was confidential (it wasn't)
    // so we have to try to link old accounts that are still like that
    const legacyAppleSub = hash(appleSub);

    result = await databaseQuery<PublicUsersRow[]>(
      databaseConnection,
      `SELECT ${publicUsersColumns}
      FROM users u
      WHERE u.appleSub = ?
      LIMIT 1`,
      [legacyAppleSub],
    );

    if (result !== undefined && result !== null) {
      updateUserAppleSubIfHashed(databaseConnection, appleSub, legacyAppleSub);
    }
  }

  return result.safeIndex(0);
}

async function getPublicUserForGoogleSub(databaseConnection: Queryable, googleSub?: string): Promise<PublicUsersRow | undefined> {
  const result = await databaseQuery<PublicUsersRow[]>(
    databaseConnection,
    `SELECT ${publicUsersColumns}
    FROM users u
    WHERE u.googleSub = ?
    LIMIT 1`,
    [googleSub],
  );

  return result.safeIndex(0);
}

async function getPublicUserForFacebookSub(databaseConnection: Queryable, facebookSub?: string): Promise<PublicUsersRow | undefined> {
  const result = await databaseQuery<PublicUsersRow[]>(
    databaseConnection,
    `SELECT ${publicUsersColumns}
    FROM users u
    WHERE u.facebookSub = ?
    LIMIT 1`,
    [facebookSub],
  );

  return result.safeIndex(0);
}

async function getPrivateUsersForAppAccountTokens(databaseConnection: Queryable, appAccountTokens: string[]): Promise<Map<string, PrivateUsersRow>> {
  if (appAccountTokens.length === 0) return new Map();

  const rows = await databaseQuery<PrivateUsersRow[]>(
    databaseConnection,
    `SELECT ${privateUsersColumns}
    FROM users u
    WHERE u.userAppAccountToken IN (?)`,
    [appAccountTokens],
  );

  const map = new Map<string, PrivateUsersRow>();
  rows.forEach((user) => {
    if (user.userAppAccountToken !== null && user.userAppAccountToken !== undefined) {
      map.set(user.userAppAccountToken, user);
    }
  });
  return map;
}

async function getPrivateUserForAppAccountToken(databaseConnection: Queryable, appAccountToken?: string): Promise<PrivateUsersRow | undefined> {
  if (appAccountToken === undefined || appAccountToken === null) return undefined;

  return (await getPrivateUsersForAppAccountTokens(databaseConnection, [appAccountToken])).get(appAccountToken);
}

export {
  getPrivateUsersWithConfigRow,
  getPublicUserForUserId,
  getPublicUserForAppleSub,
  getPublicUserForGoogleSub,
  getPublicUserForFacebookSub,
  getPrivateUsersForAppAccountTokens,
  getPrivateUserForAppAccountToken,
};
