import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { getDogUUIDsForTriggerUUIDs } from '../../get/triggers/getTriggers.js';
import { updateDogsLastModified } from '../../update/dogs/updateDogs.js';
import { validateMutationCount } from '../../../main/tools/validate/validateMutationCount.js';

async function markTriggersDeletedForUUIDs(databaseConnection: Queryable, triggerUUIDs: string[], userId: string): Promise<void> {
  validateMutationCount(triggerUUIDs.length, markTriggersDeletedForUUIDs);
  const dogUUIDs = await getDogUUIDsForTriggerUUIDs(databaseConnection, triggerUUIDs);

  await databaseQuery(
    databaseConnection,
    `UPDATE dogTriggers
    SET triggerIsDeleted = 1, triggerLastModified = UTC_TIMESTAMP(3), triggerLastModifiedBy = ?
    WHERE triggerUUID IN (?) AND triggerIsDeleted = 0`,
    [userId, triggerUUIDs],
  );

  await updateDogsLastModified(databaseConnection, userId, dogUUIDs);
}

async function markAllTriggersDeletedForDogUUID(databaseConnection: Queryable, dogUUID: string, userId: string): Promise<void> {
  await databaseQuery(
    databaseConnection,
    `UPDATE dogTriggers
    SET triggerIsDeleted = 1, triggerLastModified = UTC_TIMESTAMP(3), triggerLastModifiedBy = ?
    WHERE dogUUID = ? AND triggerIsDeleted = 0`,
    [userId, dogUUID],
  );

  await updateDogsLastModified(databaseConnection, userId, [dogUUID]);
}

export { markTriggersDeletedForUUIDs, markAllTriggersDeletedForDogUUID };
