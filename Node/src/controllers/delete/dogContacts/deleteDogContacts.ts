import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';

async function markDogContactDeletedForUUID(
  databaseConnection: Queryable,
  contactUUID: string,
  userId: string,
): Promise<void> {
  await databaseQuery(
    databaseConnection,
    `UPDATE dogContacts
      SET contactIsDeleted = 1,
        contactLastModified = UTC_TIMESTAMP(3),
        contactLastModifiedBy = ?
      WHERE contactUUID = ?`,
    [userId, contactUUID],
  );
}

async function markDogContactsDeletedForUUIDs(
  databaseConnection: Queryable,
  contactUUIDs: string[],
  userId: string,
): Promise<void> {
  const promises = contactUUIDs.map((uuid) => databaseQuery(
    databaseConnection,
    `UPDATE dogContacts
      SET contactIsDeleted = 1,
        contactLastModified = UTC_TIMESTAMP(3),
        contactLastModifiedBy = ?
      WHERE contactUUID = ?`,
    [userId, uuid],
  ));
  await Promise.all(promises);
}

export { markDogContactDeletedForUUID, markDogContactsDeletedForUUIDs };
