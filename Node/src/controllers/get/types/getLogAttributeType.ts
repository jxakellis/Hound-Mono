import { logAttributeTypeColumns, type LogAttributeTypeRow } from '../../../main/types/rows/LogAttributeTypeRow.js';
import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { CACHE_KEYS, getCached, setCached } from '../../../main/database/databaseCache.js';

async function getAllLogAttributeTypes(
  databaseConnection: Queryable,
): Promise<LogAttributeTypeRow[]> {
  const cached = getCached(CACHE_KEYS.LOG_ATTRIBUTE_TYPES);
  if (cached !== undefined && cached !== null) {
    return cached;
  }

  const logAttributeTypeRows = await databaseQuery<LogAttributeTypeRow[]>(
    databaseConnection,
    `SELECT ${logAttributeTypeColumns}
         FROM logAttributeType latt`,
  );

  setCached(CACHE_KEYS.LOG_ATTRIBUTE_TYPES, logAttributeTypeRows);
  return logAttributeTypeRows;
}

async function getLogAttributeTypeForId(
  databaseConnection: Queryable,
  logAttributeTypeId: number,
): Promise<LogAttributeTypeRow | undefined> {
  const logAttributes = await getAllLogAttributeTypes(databaseConnection);

  const logAttribute = logAttributes.find((ra) => ra.logAttributeTypeId === logAttributeTypeId);

  return logAttribute;
}

export { getAllLogAttributeTypes, getLogAttributeTypeForId };
