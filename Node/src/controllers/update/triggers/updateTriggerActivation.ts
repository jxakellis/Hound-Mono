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

  function activationKey(activation: { activationDate: Date }): string {
    return activation.activationDate.toISOString();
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
