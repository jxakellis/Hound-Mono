import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { type DogLogLikeRow, dogLogLikeColumns } from '../../../main/types/rows/DogLogLikeRow.js';

async function getLogLikesForLogUUID(databaseConnection: Queryable, logUUID: string): Promise<DogLogLikeRow[]> {
  return databaseQuery<DogLogLikeRow[]>(
    databaseConnection,
    `SELECT ${dogLogLikeColumns}
       FROM dogLogLike dll
      WHERE dll.logUUID = ?`,
    [logUUID],
  );
}

async function getLogLikesForLogUUIDs(databaseConnection: Queryable, logUUIDs: string[]): Promise<DogLogLikeRow[]> {
  if (logUUIDs.length === 0) return [];
  return databaseQuery<DogLogLikeRow[]>(
    databaseConnection,
    `SELECT ${dogLogLikeColumns}
       FROM dogLogLike dll
      WHERE dll.logUUID IN (?)`,
    [logUUIDs],
  );
}

export { getLogLikesForLogUUID, getLogLikesForLogUUIDs };
