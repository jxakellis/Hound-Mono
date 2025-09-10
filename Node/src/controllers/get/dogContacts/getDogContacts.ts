import { dogContactsColumns, type DogContactsRow } from '../../../main/types/rows/DogContactsRow.js';
import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';

async function getDogContactsForDogUUIDs(
  databaseConnection: Queryable,
  dogUUIDs: string[],
  includeDeletedContacts: boolean,
): Promise<DogContactsRow[]> {
  // TODO FIX this query so that it returns Promise<{ dogUUID: string; rows: DogContactsRow[] }[]>
  // TODO FIX this so it matches the pattern of reminders/logs/triggers of using previous dog manager sync
  let contacts = await databaseQuery<DogContactsRow[]>(
    databaseConnection,
    `SELECT ${dogContactsColumns}
      FROM dogContacts dc
      WHERE dc.dogUUID IN (?)`,
    [dogUUIDs],
  );

  if (includeDeletedContacts === false) {
    contacts = contacts.filter((contact) => contact.contactIsDeleted === 0);
  }

  return contacts;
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

export { getDogContactsForDogUUIDs, getDogContactForUUID };
