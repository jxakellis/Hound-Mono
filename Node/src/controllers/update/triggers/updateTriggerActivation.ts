import { type NotYetUpdatedDogTriggersRow } from '../../../main/types/rows/DogTriggersRow.js';
import { type Queryable } from '../../../main/database/databaseQuery.js';
import { getTriggerActivationsForTriggerUUID } from '../../get/triggers/getTriggerActivation.js';
import { createSingleTriggerActivation } from '../../create/triggers/createTriggerActivation.js';

async function updateSingleTriggerActivation(
  databaseConnection: Queryable,
  trigger: NotYetUpdatedDogTriggersRow,
): Promise<void> {
  // DONT allow deletion of activations, only the addition of them
  const existingActivations = await getTriggerActivationsForTriggerUUID(databaseConnection, trigger.triggerUUID);
  const newActivations = trigger.triggerActivations;

  function activationKey(activation: { activationDate: Date }): number {
    // The database stores activation times with second precision. Comparing the
    // full ISO string (which includes milliseconds) causes nearly identical
    // timestamps to be treated as unique, resulting in duplicate activations.
    // Convert the date to epoch seconds so that values that occur within the
    // same second are considered equal.
    return Math.floor(activation.activationDate.getTime() / 1000);
  }

  const existingKeys = existingActivations.map(activationKey);

  const toAddActivations = newActivations.filter((newActivation) => !existingKeys.includes(activationKey(newActivation)));

  const promises: Promise<unknown>[] = [];

  toAddActivations.forEach((toAddActivation) => {
    promises.push(createSingleTriggerActivation(databaseConnection, {
      triggerUUID: trigger.triggerUUID,
      activationDate: toAddActivation.activationDate,
    }));
  });

  await Promise.all(promises);
}

async function updateMultipleTriggerActivations(
  databaseConnection: Queryable,
  triggers: NotYetUpdatedDogTriggersRow[],
): Promise<void> {
  const promises: Promise<void>[] = triggers.map((t) => updateSingleTriggerActivation(databaseConnection, t));
  await Promise.all(promises);
}

export { updateSingleTriggerActivation, updateMultipleTriggerActivations };
