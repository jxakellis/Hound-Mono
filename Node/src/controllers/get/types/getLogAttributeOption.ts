import { logAttributeOptionColumns, type LogAttributeOptionRow } from '../../../main/types/rows/LogAttributeOptionRow.js';
import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { CACHE_KEYS, getCached, setCached } from '../../../main/database/databaseCache.js';

async function getAllLogAttributeOptions(
  databaseConnection: Queryable,
): Promise<LogAttributeOptionRow[]> {
  const cached = getCached(CACHE_KEYS.LOG_ATTRIBUTE_OPTIONS);
  if (cached !== undefined && cached !== null) {
    return cached;
  }

  const logAttributeOptionRows = await databaseQuery<LogAttributeOptionRow[]>(
    databaseConnection,
    `SELECT ${logAttributeOptionColumns}
         FROM logAttributeOption lao`,
  );

  setCached(CACHE_KEYS.LOG_ATTRIBUTE_OPTIONS, logAttributeOptionRows);
  return logAttributeOptionRows;
}

async function getLogAttributeOptionForId(
  databaseConnection: Queryable,
  logAttributeOptionId: number,
): Promise<LogAttributeOptionRow | undefined> {
  const logAttributes = await getAllLogAttributeOptions(databaseConnection);

  const logAttribute = logAttributes.find((ra) => ra.logAttributeOptionId === logAttributeOptionId);

  return logAttribute;
}

export { getAllLogAttributeOptions, getLogAttributeOptionForId };
