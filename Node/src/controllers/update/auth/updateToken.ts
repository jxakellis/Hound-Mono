import type { ResultSetHeader } from 'mysql2';
import { databaseQuery } from '../../../main/database/databaseQuery.js';
import { generateRefreshTokenString, hashRefreshToken, signUserIdToAccessToken } from '../../../main/types/rows/RefreshTokenRow.js';
import type { Queryable } from '../../../main/types/Queryable.js';
import { createRefreshToken } from '../../create/auth/createToken.js';

async function rotateRefreshToken(
  connection: Queryable,
  current: { refreshTokenId: string; userId: string },
  userAgent?: string,
  ip?: string,
): Promise<{ accessToken: string; refreshToken: string }> {
  const refreshToken = generateRefreshTokenString();
  const tokenHash = hashRefreshToken(refreshToken);
  const newId = await createRefreshToken(connection, current.userId, tokenHash, userAgent, ip);
  await databaseQuery<ResultSetHeader>(
    connection,
    'UPDATE refreshTokens SET revokedAt = UTC_TIMESTAMP(3), replacedBy = ? WHERE refreshTokenId = ? AND revokedAt IS NULL',
    [newId, current.refreshTokenId],
  );
  const accessToken = signUserIdToAccessToken(current.userId);
  return { accessToken, refreshToken };
}

async function revokeSingleTokensForUser(connection: Queryable, userId: string, refreshToken: string): Promise<void> {
  const tokenHash = hashRefreshToken(refreshToken);
  await databaseQuery<ResultSetHeader>(
    connection,
    'UPDATE refreshTokens SET revokedAt = UTC_TIMESTAMP(3) WHERE userId = ? AND tokenHash = ? AND revokedAt IS NULL',
    [userId, tokenHash],
  );
}

async function revokeAllTokensForUser(connection: Queryable, userId: string): Promise<void> {
  await databaseQuery<ResultSetHeader>(
    connection,
    'UPDATE refreshTokens SET revokedAt = UTC_TIMESTAMP(3) WHERE userId = ? AND revokedAt IS NULL',
    [userId],
  );
}

export { rotateRefreshToken, revokeSingleTokensForUser, revokeAllTokensForUser };
