import { dogContactTypeColumns, type DogContactTypeRow } from '../../../main/types/rows/DogContactTypeRow.js';
import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { CACHE_KEYS, getCached, setCached } from '../../../main/database/databaseCache.js';

async function getAllDogContactTypes(
  databaseConnection: Queryable,
): Promise<DogContactTypeRow[]> {
  const cached = getCached(CACHE_KEYS.DOG_CONTACT_TYPES);
  if (cached !== undefined && cached !== null) {
    return cached;
  }

  const rows = await databaseQuery<DogContactTypeRow[]>(
    databaseConnection,
    `SELECT ${dogContactTypeColumns}
      FROM dogContactType dct
      ORDER BY dct.sortOrder`,
  );

  setCached(CACHE_KEYS.DOG_CONTACT_TYPES, rows);
  return rows;
}

async function getDogContactTypeForId(
  databaseConnection: Queryable,
  contactTypeId: number,
): Promise<DogContactTypeRow | undefined> {
  const rows = await getAllDogContactTypes(databaseConnection);
  return rows.find((r) => r.contactTypeId === contactTypeId);
}

export { getAllDogContactTypes, getDogContactTypeForId };
