const dogContactTypeColumns = `
  dct.contactTypeId,
  dct.internalValue,
  dct.readableValue,
  dct.emoji,
  dct.sortOrder,
  dct.policyNumberEnabled,
  dct.addressEnabled,
  dct.phoneEnabled,
  dct.emailEnabled,
  dct.websiteEnabled,
  dct.notesEnabled
`;

// NOTE: database booleans (tinyint(1)) are returned as numbers 0 or 1
// rather than true/false booleans. Therefore, use number instead of boolean.
type DogContactTypeRow = {
  contactTypeId: number
  internalValue: string
  readableValue: string
  emoji: string
  sortOrder: number
  policyNumberEnabled: number
  addressEnabled: number
  phoneEnabled: number
  emailEnabled: number
  websiteEnabled: number
  notesEnabled: number
};

export {
  type DogContactTypeRow,
  dogContactTypeColumns,
};
