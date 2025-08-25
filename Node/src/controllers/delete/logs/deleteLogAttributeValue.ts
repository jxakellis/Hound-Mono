import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';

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

async function deleteSingleLogAttributeValue(
  databaseConnection: Queryable,
  attributeValueId: number,
): Promise<void> {
  await deleteMultipleLogAttributeValues(databaseConnection, [attributeValueId]);
}

export {
  deleteSingleLogAttributeValue,
  deleteMultipleLogAttributeValues,
};
