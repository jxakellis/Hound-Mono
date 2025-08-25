import { type Queryable, type ResultSetHeader, databaseQuery } from '../../../main/database/databaseQuery.js';
import { formatUnknownString } from '../../../main/format/formatObject.js';
import { type NotYetCreatedDogLogAttributeValueRow } from '../../../main/types/rows/DogLogAttributeValueRow.js';
import { LENGTH } from '../../../main/config/constants.js';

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

async function createMultipleLogAttributeValues(
  databaseConnection: Queryable,
  values: NotYetCreatedDogLogAttributeValueRow[],
): Promise<void> {
  const promise = values.map((v) => createSingleLogAttributeValue(databaseConnection, v));
  await Promise.all(promise);
}

export { createSingleLogAttributeValue, createMultipleLogAttributeValues };
