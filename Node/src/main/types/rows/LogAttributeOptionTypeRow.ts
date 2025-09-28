const logAttributeOptionTypeColumns = `
  laot.logAttributeOptionTypeId,
  laot.logAttributeTypeId,
  laot.internalValue,
  laot.readableValue,
  laot.sortOrder
`;

type LogAttributeOptionTypeRow = {
  logAttributeOptionTypeId: number;
  logAttributeTypeId: number;
  internalValue: string;
  readableValue: string;
  sortOrder: number;
};

export {
  type LogAttributeOptionTypeRow,
  logAttributeOptionTypeColumns,
};
