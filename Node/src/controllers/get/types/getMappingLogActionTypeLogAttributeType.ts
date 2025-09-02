import { mappingLogActionTypeLogAttributeTypeColumns, type MappingLogActionTypeLogAttributeTypeRow } from '../../../main/types/rows/MappingLogActionTypeLogAttributeTypeRow.js';
import { CACHE_KEYS, getCached, setCached } from '../../../main/database/databaseCache.js';
import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';

async function getAllMappingLogActionTypeLogAttributeType(
  databaseConnection: Queryable,
): Promise<MappingLogActionTypeLogAttributeTypeRow[]> {
  const cached = getCached(CACHE_KEYS.MAPPING_LOG_ACTION_LOG_ATTRIBUTE_TYPES);
  if (cached !== undefined && cached !== null) {
    return cached;
  }

  const mappingLogActionTypeLogAttributeTypeRows = await databaseQuery<MappingLogActionTypeLogAttributeTypeRow[]>(
    databaseConnection,
    `SELECT ${mappingLogActionTypeLogAttributeTypeColumns}
         FROM mappingLogActionTypeLogAttributeType mlatlat`,
  );

  setCached(CACHE_KEYS.MAPPING_LOG_ACTION_LOG_ATTRIBUTE_TYPES, mappingLogActionTypeLogAttributeTypeRows);

  return mappingLogActionTypeLogAttributeTypeRows;
}

export { getAllMappingLogActionTypeLogAttributeType };
