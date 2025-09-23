import { DatabasePools, getPoolConnection } from '../../../database/databaseConnections.js';
import { databaseQuery } from '../../../database/databaseQuery.js';
import { userConfigurationColumns, type UserConfigurationRow } from '../../../types/rows/UserConfigurationRow.js';

async function getUserToken(userId: string): Promise<UserConfigurationRow | undefined> {
  const generalPoolConnection = await getPoolConnection(DatabasePools.general);

  try {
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

async function getAllFamilyMemberTokens(familyId: string): Promise<UserConfigurationRow[]> {
  const generalPoolConnection = await getPoolConnection(DatabasePools.general);

  try {
    const result = await databaseQuery<UserConfigurationRow[]>(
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

async function getOtherFamilyMemberTokens(userId: string, familyId: string): Promise<UserConfigurationRow[]> {
  const generalPoolConnection = await getPoolConnection(DatabasePools.general);

  try {
    const result = await databaseQuery<UserConfigurationRow[]>(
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

async function getFamilyMemberTokensForUserIds(familyId: string, userIds: string[]): Promise<UserConfigurationRow[]> {
  if (userIds.length === 0) return [];
  const generalPoolConnection = await getPoolConnection(DatabasePools.general);

  try {
    const result = await databaseQuery<UserConfigurationRow[]>(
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
