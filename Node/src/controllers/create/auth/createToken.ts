import type { ResultSetHeader } from 'mysql2';
import type { Queryable } from '../../../main/types/Queryable.js';
import { databaseQuery } from '../../../main/database/databaseQuery.js';
import { DURATION } from '../../../main/config/constants.js';

async function createRefreshToken(
  connection: Queryable,
  userId: string,
  tokenHash: string,
  userAgent?: string,
  ip?: string,
): Promise<string> {
  const refreshTokenId = crypto.randomUUID();

  await databaseQuery<ResultSetHeader>(
    connection,
    `INSERT INTO refreshTokens
      (refreshTokenId, userId, tokenHash, createdAt, expiresAt, userAgent, ip)
      VALUES (?, ?, ?, UTC_TIMESTAMP(3), DATE_ADD(UTC_TIMESTAMP(3), INTERVAL ${DURATION.REFRESH_TOKEN_EXPIRY_DAYS} DAY), ?, INET6_ATON(?))`,
    [refreshTokenId, userId, tokenHash, userAgent, ip],
  );
  return refreshTokenId;
}

export { createRefreshToken };
