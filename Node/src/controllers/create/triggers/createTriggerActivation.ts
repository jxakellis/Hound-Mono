import { type Queryable, type ResultSetHeader, databaseQuery } from '../../../main/database/databaseQuery.js';
import type { NotYetCreatedDogTriggerActivationRow } from '../../../main/types/rows/DogTriggerActivationRow.js';

async function createSingleTriggerActivation(
  databaseConnection: Queryable,
  activation: NotYetCreatedDogTriggerActivationRow,
): Promise<void> {
  await databaseQuery<ResultSetHeader>(
    databaseConnection,
    'INSERT INTO dogTriggerActivation(triggerUUID, activationDate) VALUES (?, ?)',
    [
      activation.triggerUUID,
      activation.activationDate,
    ],
  );
}

async function createMultipleTriggerActivations(
  databaseConnection: Queryable,
  activations: NotYetCreatedDogTriggerActivationRow[],
): Promise<void> {
  const promises: Promise<void>[] = [];
  activations.forEach((activation) => {
    promises.push(createSingleTriggerActivation(
      databaseConnection,
      activation,
    ));
  });
  await Promise.all(promises);
}

export { createSingleTriggerActivation, createMultipleTriggerActivations };
