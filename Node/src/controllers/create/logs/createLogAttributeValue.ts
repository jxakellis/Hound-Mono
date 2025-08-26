import { type Queryable, type SQLPrimitiveType, databaseQuery } from '../../../main/database/databaseQuery.js';
import { formatUnknownString } from '../../../main/format/formatObject.js';
import { type NotYetCreatedDogLogAttributeValueRow } from '../../../main/types/rows/DogLogAttributeValueRow.js';
import { LENGTH } from '../../../main/config/constants.js';

async function createMultipleLogAttributeValues(
  databaseConnection: Queryable,
  values: NotYetCreatedDogLogAttributeValueRow[],
): Promise<void> {
  if (values.length === 0) return;
  // TODO TEST MULTIPLE
  const params2D: SQLPrimitiveType[][] = values.map((value) => [
    value.logUUID,
    value.logAttributeTypeId,
    value.valueType,
    value.logAttributeOptionId,
    formatUnknownString(value?.valueText, LENGTH.LOG.NOTE),
    value.valueNumber,
    value.valueBoolean,
    value.valueDateTime,
  ]);

  await databaseQuery<void>(
    databaseConnection,
    `INSERT INTO dogLogAttributeValue
     (logUUID, logAttributeTypeId, valueType, logAttributeOptionId, valueText, valueNumber, valueBoolean, valueDateTime)
     VALUES ?`,
    [params2D],
  );
}

async function createSingleLogAttributeValue(
  databaseConnection: Queryable,
  value: NotYetCreatedDogLogAttributeValueRow,
): Promise<void> {
  await createMultipleLogAttributeValues(databaseConnection, [value]);
}

export { createSingleLogAttributeValue, createMultipleLogAttributeValues };
