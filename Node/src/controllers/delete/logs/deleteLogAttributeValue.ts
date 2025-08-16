import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';

async function deleteSingleLogAttributeValue(
  databaseConnection: Queryable,
  attributeValueId: number,
): Promise<void> {
  await databaseQuery(
    databaseConnection,
    'DELETE FROM dogLogAttributeValue WHERE attributeValueId = ?',
    [attributeValueId],
  );
}

async function deleteMultipleLogAttributeValues(
  databaseConnection: Queryable,
  attributeValueIds: number[],
): Promise<void> {
  if (attributeValueIds.length === 0) return;
  await databaseQuery(
    databaseConnection,
    'DELETE FROM dogLogAttributeValue WHERE attributeValueId IN (?)',
    [attributeValueIds],
  );
}

export {
  deleteSingleLogAttributeValue,
  deleteMultipleLogAttributeValues,
};
