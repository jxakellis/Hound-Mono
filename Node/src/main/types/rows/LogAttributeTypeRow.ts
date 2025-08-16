const logAttributeTypeColumns = `
  latt.logAttributeTypeId,
  latt.internalValue,
  latt.readableValue,
  latt.valueType,
  latt.sortOrder
`;

type LogAttributeValueType = 'option' | 'text' | 'number' | 'boolean' | 'datetime'

type LogAttributeTypeRow = {
  // NOTE: database booleans (tinyint(1)) are returned as 0 or 1 numbers, not booleans. therefore, we have to use number instead of boolean
  logAttributeTypeId: number;
  internalValue: string;
  readableValue: string;
  valueType: LogAttributeValueType;
  sortOrder: number;
};

export {
  type LogAttributeTypeRow,
  type LogAttributeValueType,
  logAttributeTypeColumns,
};
