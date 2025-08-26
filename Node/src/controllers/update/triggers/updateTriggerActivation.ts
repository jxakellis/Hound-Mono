import { type NotYetUpdatedDogTriggersRow } from '../../../main/types/rows/DogTriggersRow.js';
import { type Queryable } from '../../../main/database/databaseQuery.js';
import { getTriggerActivationsForTriggerUUID } from '../../get/triggers/getTriggerActivation.js';
import { createSingleTriggerActivation } from '../../create/triggers/createTriggerActivation.js';
import { SERVER } from '../../../main/config/constants.js';

/** Returns true if `ms` is within `thresholdMs` of any value in `sortedMsList` (list needn't be sorted). */
function isWithinThreshold(ms: number, msList: number[], thresholdMs = SERVER.DATE_EQUALITY_TOLERANCE_MS): boolean {
  for (let i = 0; i < msList.length; i += 1) {
    if (Math.abs(ms - msList[i]) <= thresholdMs) return true;
  }
  return false;
}

async function updateSingleTriggerActivation(
  databaseConnection: Queryable,
  trigger: NotYetUpdatedDogTriggersRow,
): Promise<void> {
  const existingActivations = await getTriggerActivationsForTriggerUUID(databaseConnection, trigger.triggerUUID);
  const newActivations = trigger.triggerActivations;

  const acceptedActivationTimesMs: number[] = existingActivations.map((a) => a.activationDate.getTime());

  const toAdd: { activationDate: Date }[] = [];
  newActivations.forEach((na) => {
    const ms = na.activationDate.getTime();

    // Only add if sufficiently far from any existing/accepted activation
    const collides = isWithinThreshold(ms, acceptedActivationTimesMs, SERVER.DATE_EQUALITY_TOLERANCE_MS);
    if (!collides) {
      toAdd.push({ activationDate: na.activationDate });
      // Add to the accepted set so intra-batch near-duplicates don't double-insert
      acceptedActivationTimesMs.push(ms);
    }
  });

  if (toAdd.length === 0) return;

  await Promise.all(
    toAdd.map(({ activationDate }) => createSingleTriggerActivation(databaseConnection, {
      triggerUUID: trigger.triggerUUID,
      activationDate,
    })),
  );
}

async function updateMultipleTriggerActivations(
  databaseConnection: Queryable,
  triggers: NotYetUpdatedDogTriggersRow[],
): Promise<void> {
  await Promise.all(triggers.map((t) => updateSingleTriggerActivation(databaseConnection, t)));
}

export { updateSingleTriggerActivation, updateMultipleTriggerActivations };
