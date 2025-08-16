const mappingLogActionTypeLogAttributeTypeColumns = `
  mlatlat.mappingId,
  mlatlat.logActionTypeId,
  mlatlat.logAttributeTypeId
`;

type MappingLogActionTypeLogAttributeTypeRow = {
  // NOTE: database booleans (tinyint(1)) are returned as 0 or 1 numbers, not booleans. therefore, we have to use number instead of boolean
  mappingId: number;
  logActionTypeId: number;
  logAttributeTypeId: number;
};

export {
  type MappingLogActionTypeLogAttributeTypeRow,
  mappingLogActionTypeLogAttributeTypeColumns,
};
