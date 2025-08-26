import { type Queryable, type ResultSetHeader, databaseQuery } from '../../../main/database/databaseQuery.js';
import type { NotYetCreatedDogTriggerActivationRow } from '../../../main/types/rows/DogTriggerActivationRow.js';

async function createMultipleTriggerActivations(
  databaseConnection: Queryable,
  activations: NotYetCreatedDogTriggerActivationRow[],
): Promise<void> {
  if (activations.length === 0) return;

  // TODO TEST MULTIPLE
  const formatted = activations.map((activation) => [
    activation.triggerUUID,
    activation.activationDate,
  ]);

  await databaseQuery<ResultSetHeader>(
    databaseConnection,
    'INSERT INTO dogTriggerActivation(triggerUUID, activationDate) VALUES ?',
    [formatted],
  );
}

async function createSingleTriggerActivation(
  databaseConnection: Queryable,
  activation: NotYetCreatedDogTriggerActivationRow,
): Promise<void> {
  await createMultipleTriggerActivations(databaseConnection, [activation]);
}

export { createSingleTriggerActivation, createMultipleTriggerActivations };
