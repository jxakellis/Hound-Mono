import type { NotYetCreatedDogLogLikeRow } from '../../../main/types/rows/DogLogLikeRow.js';
import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';

async function createMultipleLogLikes(
  databaseConnection: Queryable,
  likes: NotYetCreatedDogLogLikeRow[],
): Promise<void> {
  // TODO TEST MULTIPLE
  if (likes.length === 0) return;
  const tuple = '(?, ?, UTC_TIMESTAMP(3))';
  const sql = Array(likes.length).fill(tuple).join(',');

  const params = likes.flatMap((l) => [l.logUUID, l.userId]);

  await databaseQuery<void>(
    databaseConnection,
    `INSERT INTO dogLogLike (logUUID, userId, likeCreated) VALUES ${sql}`,
    params,
  );
}

async function createSingleLogLike(
  databaseConnection: Queryable,
  like: NotYetCreatedDogLogLikeRow,
): Promise<void> {
  await createMultipleLogLikes(databaseConnection, [like]);
}

export { createSingleLogLike, createMultipleLogLikes };
