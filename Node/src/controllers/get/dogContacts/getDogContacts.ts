import { dogContactsColumns, type DogContactsRow } from '../../../main/types/rows/DogContactsRow.js';
import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';

async function getDogContactsForDogUUIDs(
  databaseConnection: Queryable,
  dogUUIDs: string[],
  includeDeletedContacts: boolean,
  previousDogManagerSynchronization?: Date,
): Promise<{ dogUUID: string; rows: DogContactsRow[] }[]> {
  if (dogUUIDs.length === 0) {
    return [];
  }

  let contacts = previousDogManagerSynchronization !== undefined && previousDogManagerSynchronization !== null
    ? await databaseQuery<DogContactsRow[]>(
      databaseConnection,
      `SELECT ${dogContactsColumns}
      FROM dogContacts dc
      WHERE dc.dogUUID IN (?)
        AND ((dc.contactLastModified IS NOT NULL AND dc.contactLastModified >= ?)
          OR (dc.contactLastModified IS NULL AND dc.contactCreated >= ?))`,
      [dogUUIDs, previousDogManagerSynchronization, previousDogManagerSynchronization],
    )
    : await databaseQuery<DogContactsRow[]>(
      databaseConnection,
      `SELECT ${dogContactsColumns}
      FROM dogContacts dc
      WHERE dc.dogUUID IN (?)`,
      [dogUUIDs],
    );

  if (includeDeletedContacts === false) {
    contacts = contacts.filter((contact) => contact.contactIsDeleted === 0);
  }

  const grouped: Record<string, DogContactsRow[]> = {};
  dogUUIDs.forEach((dogUUID) => {
    grouped[dogUUID] = [];
  });
  contacts.forEach((contact) => {
    if (grouped[contact.dogUUID] === undefined) {
      grouped[contact.dogUUID] = [];
    }
    grouped[contact.dogUUID].push(contact);
  });

  return Object.entries(grouped).map(([dogUUID, rows]) => ({ dogUUID, rows }));
}

async function getAllContactsForDogUUID(
  databaseConnection: Queryable,
  dogUUID: string,
  includeDeletedContacts: boolean,
  previousDogManagerSynchronization?: Date,
): Promise<DogContactsRow[]> {
  const result = await getDogContactsForDogUUIDs(
    databaseConnection,
    [dogUUID],
    includeDeletedContacts,
    previousDogManagerSynchronization,
  );
  return result.safeIndex(0)?.rows ?? [];
}

async function getDogContactForUUID(
  databaseConnection: Queryable,
  contactUUID: string,
  includeDeletedContacts: boolean,
): Promise<DogContactsRow | undefined> {
  let contacts = await databaseQuery<DogContactsRow[]>(
    databaseConnection,
    `SELECT ${dogContactsColumns}
      FROM dogContacts dc
      WHERE dc.contactUUID = ?
      LIMIT 1`,
    [contactUUID],
  );

  if (includeDeletedContacts === false) {
    contacts = contacts.filter((contact) => contact.contactIsDeleted === 0);
  }

  return contacts.safeIndex(0);
}

async function getDogContactsForUUIDs(
  databaseConnection: Queryable,
  contactUUIDs: string[],
  includeDeletedContacts: boolean,
): Promise<DogContactsRow[]> {
  if (contactUUIDs.length === 0) {
    return [];
  }

  let contacts = await databaseQuery<DogContactsRow[]>(
    databaseConnection,
    `SELECT ${dogContactsColumns}
      FROM dogContacts dc
      WHERE dc.contactUUID IN (?)`,
    [contactUUIDs],
  );

  if (includeDeletedContacts === false) {
    contacts = contacts.filter((contact) => contact.contactIsDeleted === 0);
  }

  return contacts;
}

async function getDogUUIDsForContactUUIDs(databaseConnection: Queryable, contactUUIDs: string[]): Promise<string[]> {
  if (contactUUIDs.length === 0) {
    return [];
  }

  const results = await databaseQuery<{ dogUUID: string }[]>(
    databaseConnection,
    'SELECT dogUUID FROM dogContacts WHERE contactUUID IN (?)',
    [contactUUIDs],
  );

  return [...new Set(results.map((r) => r.dogUUID))];
}

export {
  getDogContactsForDogUUIDs,
  getAllContactsForDogUUID,
  getDogContactForUUID,
  getDogContactsForUUIDs,
  getDogUUIDsForContactUUIDs,
};
