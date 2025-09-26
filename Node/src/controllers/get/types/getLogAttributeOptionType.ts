import {
  logAttributeOptionTypeColumns,
  type LogAttributeOptionTypeRow,
} from '../../../main/types/rows/LogAttributeOptionTypeRow.js';
import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { CACHE_KEYS, getCached, setCached } from '../../../main/database/databaseCache.js';

async function getAllLogAttributeOptionTypes(
  databaseConnection: Queryable,
): Promise<LogAttributeOptionTypeRow[]> {
  const cached = getCached(CACHE_KEYS.LOG_ATTRIBUTE_OPTION_TYPES);
  if (cached !== undefined && cached !== null) {
    return cached;
  }

  const logAttributeOptionRows = await databaseQuery<LogAttributeOptionTypeRow[]>(
    databaseConnection,
    `SELECT ${logAttributeOptionTypeColumns}
         FROM logAttributeOptionType laot`,
  );

  setCached(CACHE_KEYS.LOG_ATTRIBUTE_OPTION_TYPES, logAttributeOptionRows);
  return logAttributeOptionRows;
}

async function getLogAttributeOptionTypeForId(
  databaseConnection: Queryable,
  logAttributeOptionTypeId: number,
): Promise<LogAttributeOptionTypeRow | undefined> {
  const logAttributes = await getAllLogAttributeOptionTypes(databaseConnection);

  const logAttribute = logAttributes.find((ra) => ra.logAttributeOptionTypeId === logAttributeOptionTypeId);

  return logAttribute;
}

export { getAllLogAttributeOptionTypes, getLogAttributeOptionTypeForId };
