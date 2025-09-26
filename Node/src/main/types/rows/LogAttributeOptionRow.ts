const logAttributeOptionTypeColumns = `
  laot.logAttributeOptionTypeId,
  laot.logAttributeOptionTypeId as logAttributeOptionId,
  laot.logAttributeTypeId,
  laot.internalValue,
  laot.readableValue,
  laot.sortOrder
`;

// TODO FUTURE DEPRECIATE remove logAttributeOptionId 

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