import { DatabasePools, getPoolConnection } from '../../../database/databaseConnections.js';
import { databaseQuery } from '../../../database/databaseQuery.js';
import { type UserConfigurationWithPartialPrivateUsers } from '../../../types/rows/CompositeRow.js';
import { userConfigurationColumns, type UserConfigurationRow } from '../../../types/rows/UserConfigurationRow.js';

/**
 *  Takes a userId
 *  Returns the userNotificationToken and (optionally) userConfigurationNotificationSound of the user if they have a defined userNotificationToken and are notificationEnabled
 *  If an error is encountered, creates and throws custom error
 */
async function getUserToken(userId: string): Promise<UserConfigurationRow | undefined> {
  // This pool connection is obtained manually here. Therefore we must also release it manually.
  // Therefore, we need to be careful in our usage of this pool connection, as if errors get thrown, then it could escape the block and be unused
  const generalPoolConnection = await getPoolConnection(DatabasePools.general);
  try {
    // retrieve userNotificationToken, userConfigurationNotificationSound, and isLoudNotification of a user with the userId, non-null userNotificationToken, and userConfigurationIsNotificationEnabled
    const result = await databaseQuery<UserConfigurationRow[]>(
      generalPoolConnection,
      `SELECT ${userConfigurationColumns}
    FROM userConfiguration uc
    WHERE uc.userId = ? AND uc.userNotificationToken IS NOT NULL AND uc.userConfigurationIsNotificationEnabled = 1
    LIMIT 1`,
      [userId],
    );

    return result.safeIndex(0);
  }
  finally {
    generalPoolConnection.release();
  }
}

/**
 *  Takes a familyId
 *  Returns the userNotificationToken of users that are in the family, have a defined userNotificationToken, and are notificationEnabled
 * If an error is encountered, creates and throws custom error
 */
async function getAllFamilyMemberTokens(familyId: string): Promise<UserConfigurationWithPartialPrivateUsers[]> {
  // This pool connection is obtained manually here. Therefore we must also release it manually.
  // Therefore, we need to be careful in our usage of this pool connection, as if errors get thrown, then it could escape the block and be unused
  const generalPoolConnection = await getPoolConnection(DatabasePools.general);

  try {
    // retrieve userNotificationToken that fit the criteria
    const result = await databaseQuery<UserConfigurationWithPartialPrivateUsers[]>(
      generalPoolConnection,
      `SELECT ${userConfigurationColumns}
    FROM userConfiguration uc
    JOIN familyMembers fm ON uc.userId = fm.userId
    WHERE fm.familyId = ? AND uc.userNotificationToken IS NOT NULL AND uc.userConfigurationIsNotificationEnabled = 1`,
      [familyId],
    );

    return result;
  }
  finally {
    generalPoolConnection.release();
  }
}

/**
 *  Takes a userId and familyId
 *  Returns the userNotificationToken of users that aren't the userId, are in the family, have a defined userNotificationToken, and are notificationEnabled
 * If an error is encountered, creates and throws custom error
 */
async function getOtherFamilyMemberTokens(userId: string, familyId: string): Promise<UserConfigurationWithPartialPrivateUsers[]> {
  // This pool connection is obtained manually here. Therefore we must also release it manually.
  // Therefore, we need to be careful in our usage of this pool connection, as if errors get thrown, then it could escape the block and be unused
  const generalPoolConnection = await getPoolConnection(DatabasePools.general);

  try {
    // retrieve userNotificationToken that fit the criteria
    const result = await databaseQuery<UserConfigurationWithPartialPrivateUsers[]>(
      generalPoolConnection,
      `SELECT ${userConfigurationColumns}
    FROM userConfiguration uc
    JOIN familyMembers fm ON uc.userId = fm.userId
    WHERE uc.userId != ? AND fm.familyId = ? AND uc.userNotificationToken IS NOT NULL AND uc.userConfigurationIsNotificationEnabled = 1`,
      [userId, familyId],
    );

    return result;
  }
  finally {
    generalPoolConnection.release();
  }
}

async function getFamilyMemberTokensForUserIds(familyId: string, userIds: string[]): Promise<UserConfigurationWithPartialPrivateUsers[]> {
  if (userIds.length === 0) return [];
  const generalPoolConnection = await getPoolConnection(DatabasePools.general);
  try {
    const result = await databaseQuery<UserConfigurationWithPartialPrivateUsers[]>(
      generalPoolConnection,
      `SELECT ${userConfigurationColumns}
    FROM userConfiguration uc
    JOIN familyMembers fm ON uc.userId = fm.userId
    WHERE fm.familyId = ? AND uc.userId IN (?) AND uc.userNotificationToken IS NOT NULL AND uc.userConfigurationIsNotificationEnabled = 1`,
      [familyId, userIds],
    );

    return result;
  }
  finally {
    generalPoolConnection.release();
  }
}

export {
  getUserToken, getAllFamilyMemberTokens, getOtherFamilyMemberTokens, getFamilyMemberTokensForUserIds,
};
