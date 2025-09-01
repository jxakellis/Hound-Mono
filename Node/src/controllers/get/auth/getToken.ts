import type { Queryable } from '../../../main/types/Queryable.js';
import { hashRefreshToken, refreshTokenColumns, type RefreshTokenRow } from '../../../main/types/rows/RefreshTokenRow.js';
import { databaseQuery } from '../../../main/database/databaseQuery.js';

async function getRefreshToken(
  databaseConnection: Queryable,
  refreshToken: string,
): Promise<RefreshTokenRow | undefined> {
  const tokenHash = hashRefreshToken(refreshToken);

  const rows = await databaseQuery<RefreshTokenRow[]>(
    databaseConnection,
    `SELECT ${refreshTokenColumns} FROM refreshTokens rt WHERE rt.tokenHash = ? LIMIT 1`,
    [tokenHash],
  );

  return rows.safeIndex(0);
}

export { getRefreshToken };
