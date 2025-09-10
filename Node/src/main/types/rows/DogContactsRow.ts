const dogContactsColumns = `
  dc.contactId,
  dc.contactUUID,
  dc.dogUUID,
  dc.contactType,
  dc.contactName,
  dc.contactPolicyNumber,
  dc.contactAddress1,
  dc.contactAddress2,
  dc.contactCity,
  dc.contactState,
  dc.contactZip,
  dc.contactPhone,
  dc.contactEmail,
  dc.contactWebsite,
  dc.contactNotes,
  dc.contactCreated,
  dc.contactCreatedBy,
  dc.contactLastModified,
  dc.contactLastModifiedBy,
  dc.contactIsDeleted
`;

// contactType is a string enum stored in the database

type DogContactsRow = {
  contactId: number
  contactUUID: string
  dogUUID: string
  contactType: string
  contactName: string
  contactPolicyNumber: string | null | undefined
  contactAddress1: string | null | undefined
  contactAddress2: string | null | undefined
  contactCity: string | null | undefined
  contactState: string | null | undefined
  contactZip: string | null | undefined
  contactPhone: string | null | undefined
  contactEmail: string | null | undefined
  contactWebsite: string | null | undefined
  contactNotes: string | null | undefined
  contactCreated: Date
  contactCreatedBy: string
  contactLastModified: Date | null | undefined
  contactLastModifiedBy: string | null | undefined
  contactIsDeleted: number
};

type NotYetCreatedDogContactsRow = Omit<DogContactsRow,
  'contactId' | 'contactIsDeleted' | 'contactCreated' | 'contactLastModified' | 'contactLastModifiedBy'>;

type NotYetUpdatedDogContactsRow = Omit<DogContactsRow,
  'contactIsDeleted' | 'contactCreated' | 'contactCreatedBy' | 'contactLastModified'>;

export {
  type DogContactsRow,
  type NotYetCreatedDogContactsRow,
  type NotYetUpdatedDogContactsRow,
  dogContactsColumns,
};
