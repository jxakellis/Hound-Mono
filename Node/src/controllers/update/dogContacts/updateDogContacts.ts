import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { formatKnownString, formatUnknownString } from '../../../main/format/formatObject.js';
import type { NotYetUpdatedDogContactsRow } from '../../../main/types/rows/DogContactsRow.js';
import { LENGTH } from '../../../main/config/constants.js';
import { updateDogsLastModified } from '../dogs/updateDogs.js';

async function updateDogContact(databaseConnection: Queryable, contact: NotYetUpdatedDogContactsRow): Promise<void> {
  await databaseQuery(
    databaseConnection,
    `UPDATE dogContacts
      SET contactTypeId = ?,
        contactName = ?,
        contactPolicyNumber = ?,
        contactAddress1 = ?,
        contactAddress2 = ?,
        contactCity = ?,
        contactState = ?,
        contactZip = ?,
        contactPhone = ?,
        contactEmail = ?,
        contactWebsite = ?,
        contactNotes = ?,
        contactLastModified = UTC_TIMESTAMP(3),
        contactLastModifiedBy = ?
      WHERE contactUUID = ?`,
    [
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
      contact.contactLastModifiedBy,
      contact.contactUUID,
    ],
  );

  await updateDogsLastModified(databaseConnection, contact.contactLastModifiedBy, [contact.dogUUID]);
}

export { updateDogContact };
