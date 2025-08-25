import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { type DogLogLikeRow, dogLogLikeColumns } from '../../../main/types/rows/DogLogLikeRow.js';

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

async function getLogLikesForLogUUID(databaseConnection: Queryable, logUUID: string): Promise<DogLogLikeRow[]> {
  return getLogLikesForLogUUIDs(databaseConnection, [logUUID]);
}

export { getLogLikesForLogUUID, getLogLikesForLogUUIDs };
