const logActionTypeColumns = `
lat.logActionTypeId,
lat.internalValue,
lat.readableValue,
lat.emoji,
lat.sortOrder,
0 AS isDefault,
lat.allowsCustom
`;

// TODO FUTURE DEPREC <= 4.2.0 remove isDefault
type LogActionTypeRow = {
    // NOTE: database booleans (tinyint(1)) are returned as 0 or 1 numbers, not booleans. therefore, we have to use number instead of boolean
    logActionTypeId: number
    internalValue: string
    readableValue: string
    emoji: string
    sortOrder: number
    allowsCustom: number
};

export {
  type LogActionTypeRow,
  logActionTypeColumns,
};
