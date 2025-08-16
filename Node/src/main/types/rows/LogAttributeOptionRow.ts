const logAttributeOptionColumns = `
  lao.logAttributeOptionId,
  lao.logAttributeTypeId,
  lao.internalValue,
  lao.readableValue,
  lao.sortOrder
`;

type LogAttributeOptionRow = {
  // NOTE: database booleans (tinyint(1)) are returned as 0 or 1 numbers, not booleans. therefore, we have to use number instead of boolean
  logAttributeOptionId: number;
  logAttributeTypeId: number;
  internalValue: string;
  readableValue: string;
  sortOrder: number;
};

export {
  type LogAttributeOptionRow,
  logAttributeOptionColumns,
};
