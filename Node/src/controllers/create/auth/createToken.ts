import crypto from 'crypto';
import type { ResultSetHeader } from 'mysql2';
import type { Queryable } from '../../../main/types/Queryable.js';
import { databaseQuery } from '../../../main/database/databaseQuery.js';
import { ENV } from '../../../main/config/env.js';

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
      VALUES (?, ?, ?, UTC_TIMESTAMP(3), DATE_ADD(UTC_TIMESTAMP(3), INTERVAL ${ENV.HOUND_REFRESH_TOKEN_EXPIRES_IN_SECS} SECOND), ?, INET6_ATON(?))`,
    [refreshTokenId, userId, tokenHash, userAgent, ip],
  );
  return refreshTokenId;
}

export { createRefreshToken };
