import type { Queryable } from '../../../main/types/Queryable.js';
import { hashRefreshToken, type RefreshTokenRow } from '../../../main/types/rows/RefreshTokenRow.js';
import { databaseQuery } from '../../../main/database/databaseQuery.js';

async function getTokens(
  databaseConnection: Queryable,
  refreshToken: string,
): Promise<RefreshTokenRow[]> {
  const tokenHash = hashRefreshToken(refreshToken);

  const rows = await databaseQuery<RefreshTokenRow[]>(
    databaseConnection,
    'SELECT * FROM refreshTokens WHERE tokenHash = ? LIMIT 1',
    [tokenHash],
  );

  return rows;
}

export { getTokens };
