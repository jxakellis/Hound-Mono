import { type Queryable, type ResultSetHeader, databaseQuery } from '../../../main/database/databaseQuery.js';
import { LENGTH } from '../../../main/config/constants.js';
import { formatKnownString, formatUnknownString } from '../../../main/format/formatObject.js';
import type { NotYetCreatedDogContactsRow } from '../../../main/types/rows/DogContactsRow.js';
import { updateDogsLastModified } from '../../update/dogs/updateDogs.js';

async function createDogContact(
  databaseConnection: Queryable,
  userId: string,
  contact: NotYetCreatedDogContactsRow,
): Promise<void> {
  await databaseQuery<ResultSetHeader>(
    databaseConnection,
    `INSERT INTO dogContacts (
      dogUUID,
      contactUUID,
      contactTypeId,
      contactName,
      contactPolicyNumber,
      contactAddress1,
      contactAddress2,
      contactCity,
      contactState,
      contactZip,
      contactPhone,
      contactEmail,
      contactWebsite,
      contactNotes,
      contactCreated,
      contactCreatedBy
    ) VALUES (
      ?,?,?,?,?,?,?,?,?,?,?,?,?,?,UTC_TIMESTAMP(3),?
    )`,
    [
      contact.dogUUID,
      formatKnownString(contact.contactUUID, LENGTH.DOG_CONTACT.UUID),
      contact.contactTypeId,
      formatKnownString(contact.contactName, LENGTH.DOG_CONTACT.NAME),
      formatUnknownString(contact.contactPolicyNumber, LENGTH.DOG_CONTACT.POLICY_NUMBER),
      formatUnknownString(contact.contactAddress1, LENGTH.DOG_CONTACT.ADDRESS),
      formatUnknownString(contact.contactAddress2, LENGTH.DOG_CONTACT.ADDRESS),
      formatUnknownString(contact.contactCity, LENGTH.DOG_CONTACT.CITY),
      formatUnknownString(contact.contactState, LENGTH.DOG_CONTACT.STATE),
      formatUnknownString(contact.contactZip, LENGTH.DOG_CONTACT.ZIP),
      formatUnknownString(contact.contactPhone, LENGTH.DOG_CONTACT.PHONE),
      formatUnknownString(contact.contactEmail, LENGTH.DOG_CONTACT.EMAIL),
      formatUnknownString(contact.contactWebsite, LENGTH.DOG_CONTACT.WEBSITE),
      formatUnknownString(contact.contactNotes, LENGTH.DOG_CONTACT.NOTES),
      contact.contactCreatedBy,
    ],
  );

  await updateDogsLastModified(databaseConnection, userId, [contact.dogUUID]);
}

export { createDogContact };
