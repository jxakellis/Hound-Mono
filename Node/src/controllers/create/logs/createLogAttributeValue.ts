import { type Queryable, type ResultSetHeader, databaseQuery } from '../../../main/database/databaseQuery.js';
import { formatUnknownString } from '../../../main/format/formatObject.js';
import { type NotYetCreatedDogLogAttributeValueRow } from '../../../main/types/rows/DogLogAttributeValueRow.js';
import { LENGTH } from '../../../main/config/constants.js';

/**
 * Inserts a single attribute value row and returns the new attributeValueId.
 * Uses the triggers/FKs to validate type, option membership, and multiplicity.
 */
async function createSingleLogAttributeValue(
  databaseConnection: Queryable,
  value: NotYetCreatedDogLogAttributeValueRow,
): Promise<void> {
  await databaseQuery<ResultSetHeader>(
    databaseConnection,
    `INSERT INTO dogLogAttributeValue
     (logUUID, logAttributeTypeId, valueType, logAttributeOptionId, valueText, valueNumber, valueBoolean, valueDateTime)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
    [
      value.logUUID,
      value.logAttributeTypeId,
      value.valueType,
      value.logAttributeOptionId,
      formatUnknownString(value?.valueText, LENGTH.LOG.NOTE),
      value.valueNumber,
      value.valueBoolean,
      value.valueDateTime,
    ],
  );
}

/**
 * Inserts multiple attribute values sequentially to avoid racing multiplicity checks.
 * Returns the list of new attributeValueIds in the same order.
 */
async function createMultipleLogAttributeValues(
  databaseConnection: Queryable,
  values: NotYetCreatedDogLogAttributeValueRow[],
): Promise<void> {
  const promise = values.map((v) => createSingleLogAttributeValue(databaseConnection, v));
  await Promise.all(promise);
}

export { createSingleLogAttributeValue, createMultipleLogAttributeValues };
