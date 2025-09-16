import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { getDogUUIDsForContactUUIDs } from '../../get/dogContacts/getDogContacts.js';
import { updateDogsLastModified } from '../../update/dogs/updateDogs.js';
import { validateMutationCount } from '../../../main/tools/validate/validateMutationCount.js';

async function markDogContactsDeletedForUUIDs(
  databaseConnection: Queryable,
  contactUUIDs: string[],
  userId: string,
): Promise<void> {
  if (contactUUIDs.length === 0) return;
  validateMutationCount(contactUUIDs.length, markDogContactsDeletedForUUIDs);
  const dogUUIDs = await getDogUUIDsForContactUUIDs(databaseConnection, contactUUIDs);

  await databaseQuery(
    databaseConnection,
    `UPDATE dogContacts
      SET contactIsDeleted = 1,
        contactLastModified = UTC_TIMESTAMP(3),
        contactLastModifiedBy = ?
      WHERE contactUUID IN (?) AND contactIsDeleted = 0`,
    [userId, contactUUIDs],
  );

  await updateDogsLastModified(databaseConnection, userId, dogUUIDs);
}

async function markDogContactDeletedForUUID(
  databaseConnection: Queryable,
  contactUUID: string,
  userId: string,
): Promise<void> {
  await markDogContactsDeletedForUUIDs(databaseConnection, [contactUUID], userId);
}

export { markDogContactDeletedForUUID, markDogContactsDeletedForUUIDs };
