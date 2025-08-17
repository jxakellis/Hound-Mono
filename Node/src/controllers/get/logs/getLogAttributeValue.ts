import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { dogLogAttributeValueColumns, type DogLogAttributeValueRow } from '../../../main/types/rows/DogLogAttributeValueRow.js';

async function getLogAttributeValuesForLogUUID(
  databaseConnection: Queryable,
  logUUID: string,
): Promise<DogLogAttributeValueRow[]> {
  return databaseQuery<DogLogAttributeValueRow[]>(
    databaseConnection,
    `SELECT ${dogLogAttributeValueColumns}
       FROM dogLogAttributeValue dlav
      WHERE dlav.logUUID = ?`,
    [logUUID],
  );
}

async function getLogAttributeValuesForLogUUIDs(
  databaseConnection: Queryable,
  logUUIDs: string[],
): Promise<DogLogAttributeValueRow[]> {
  if (logUUIDs.length === 0) return [];
  return databaseQuery<DogLogAttributeValueRow[]>(
    databaseConnection,
    `SELECT ${dogLogAttributeValueColumns}
       FROM dogLogAttributeValue dlav
      WHERE dlav.logUUID IN (?)`,
    [logUUIDs],
  );
}

export { getLogAttributeValuesForLogUUID, getLogAttributeValuesForLogUUIDs };
