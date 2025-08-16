import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { type DogLogAttributeValueRow } from '../../../main/types/rows/DogLogAttributeValueRow.js';

/** Update a single attribute value by id. Sets the appropriate column per valueType and NULLs the rest. */
async function updateSingleLogAttributeValue(
  databaseConnection: Queryable,
  logAttributeValue: DogLogAttributeValueRow,
): Promise<void> {
  await databaseQuery(
    databaseConnection,
    `UPDATE dogLogAttributeValue
       SET logAttributeTypeId = ?,
           valueType = ?,
           logAttributeOptionId = ?,
           valueText = ?,
           valueNumber = ?,
           valueBoolean = ?,
           valueDateTime = ?
     WHERE attributeValueId = ?`,
    [
      logAttributeValue.logAttributeTypeId,
      logAttributeValue.valueType,
      logAttributeValue.logAttributeOptionId,
      logAttributeValue.valueText,
      logAttributeValue.valueNumber,
      logAttributeValue.valueBoolean,
      logAttributeValue.valueDateTime,
      logAttributeValue.attributeValueId,
    ],
  );
}

async function updateMultipleLogAttributeValues(
  databaseConnection: Queryable,
  logAttributeValues: DogLogAttributeValueRow[],
): Promise<void> {
  const promise = logAttributeValues.map((v) => updateSingleLogAttributeValue(databaseConnection, v));
  await Promise.all(promise);
}

export { updateSingleLogAttributeValue, updateMultipleLogAttributeValues };
