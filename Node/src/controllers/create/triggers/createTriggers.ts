import type { NotYetCreatedDogTriggerLogReactionRow } from '../../../main/types/rows/DogTriggerLogReactionRow.js';
import type { NotYetCreatedDogTriggerReminderResultRow } from '../../../main/types/rows/DogTriggerReminderResultRow.js';
import type { NotYetCreatedDogTriggerActivationRow } from '../../../main/types/rows/DogTriggerActivationRow.js';
import { type NotYetCreatedDogTriggersRow } from '../../../main/types/rows/DogTriggersRow.js';

import {
  type Queryable, type SQLPrimitiveType, databaseQuery,
} from '../../../main/database/databaseQuery.js';
import { LIMIT } from '../../../main/config/constants.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { getNumberOfTriggersForDogUUIDs } from '../../../controllers/get/triggers/getTriggers.js';
import { createMultipleTriggerReminderResults } from './createTriggerReminderResult.js';
import { createMultipleTriggerLogReactions } from './createTriggerLogReaction.js';
import { createMultipleTriggerActivations } from './createTriggerActivation.js';
import { updateDogsLastModified } from '../../../controllers/update/dogs/updateDogs.js';
import { validateMutationCount } from '../../../main/tools/validate/validateMutationCount.js';

async function createMultipleTriggers(
  databaseConnection: Queryable,
  userId: string,
  triggers: NotYetCreatedDogTriggersRow[],
): Promise<void> {
  if (triggers.length === 0) return;
  validateMutationCount(triggers.length, createMultipleTriggers);

  const dogsInBatch = Array.from(new Set(triggers.map((t) => t.dogUUID)));
  const existingCounts = await getNumberOfTriggersForDogUUIDs(databaseConnection, dogsInBatch);
  const existingByDog = new Map(existingCounts.map(({ dogUUID, count }) => [dogUUID, count]));

  const incomingByDog = new Map<string, number>();
  dogsInBatch.forEach((dogUUID) => incomingByDog.set(dogUUID, triggers.filter((t) => t.dogUUID === dogUUID).length));

  dogsInBatch.forEach((dogUUID) => {
    const existing = existingByDog.get(dogUUID) ?? 0;
    const incoming = incomingByDog.get(dogUUID) ?? 0;
    if (existing + incoming > LIMIT.NUMBER_OF_TRIGGERS_PER_DOG) {
      throw new HoundError(
        `Dog trigger limit of ${LIMIT.NUMBER_OF_TRIGGERS_PER_DOG} exceeded`,
        createMultipleTriggers,
        ERROR_CODES.FAMILY.LIMIT.TRIGGER_TOO_LOW,
      );
    }
  });
  const tuple = `(
            ?,
            ?,
            ?,
            ?,
            ?, ?, ?, ?,
            ?, ?,
            UTC_TIMESTAMP(3), ?,
            0
            )`;
  const sql = Array(triggers.length).fill(tuple).join(',');

  const paramsFlat: SQLPrimitiveType[] = triggers.flatMap((trigger) => [
    trigger.dogUUID,
    trigger.triggerUUID,
    trigger.triggerType,
    trigger.triggerTimeDelay,
    trigger.triggerFixedTimeType, trigger.triggerFixedTimeTypeAmount, trigger.triggerFixedTimeHour, trigger.triggerFixedTimeMinute,
    trigger.triggerManualCondition, trigger.triggerAlarmCreatedCondition,
    trigger.triggerCreatedBy,
  ]);

  await databaseQuery<void>(
    databaseConnection,
    `INSERT INTO dogTriggers(
          dogUUID,
          triggerUUID,
          triggerType,
          triggerTimeDelay,
          triggerFixedTimeType, triggerFixedTimeTypeAmount, triggerFixedTimeHour, triggerFixedTimeMinute,
          triggerManualCondition, triggerAlarmCreatedCondition,
          triggerCreated, triggerCreatedBy,
          triggerIsDeleted
          )
          VALUES ${sql}`,
    paramsFlat,
  );

  const promises: Promise<unknown>[] = [];

  const triggerLogReactions: NotYetCreatedDogTriggerLogReactionRow[] = triggers.flatMap((trigger) => trigger.triggerLogReactions?.map((triggerLogReaction) => ({
    triggerUUID: trigger.triggerUUID,
    logActionTypeId: triggerLogReaction.logActionTypeId,
    logCustomActionName: triggerLogReaction.logCustomActionName,
  })) ?? []);

  promises.push(createMultipleTriggerLogReactions(databaseConnection, triggerLogReactions));

  const triggerReminderResults: NotYetCreatedDogTriggerReminderResultRow[] = triggers.map((trigger) => ({
    triggerUUID: trigger.triggerUUID,
    reminderActionTypeId: trigger.triggerReminderResult.reminderActionTypeId,
    reminderCustomActionName: trigger.triggerReminderResult.reminderCustomActionName,
  }));

  promises.push(createMultipleTriggerReminderResults(databaseConnection, triggerReminderResults));

  const triggerActivations: NotYetCreatedDogTriggerActivationRow[] = triggers.flatMap((trigger) => trigger.triggerActivations?.map((triggerActivation) => ({
    triggerUUID: trigger.triggerUUID,
    activationDate: triggerActivation.activationDate,
  })) ?? []);

  promises.push(createMultipleTriggerActivations(databaseConnection, triggerActivations));

  await Promise.all(promises);

  await updateDogsLastModified(databaseConnection, userId, triggers.map((t) => t.dogUUID));
}

async function createSingleTrigger(
  databaseConnection: Queryable,
  userId: string,
  trigger: NotYetCreatedDogTriggersRow,
): Promise<void> {
  await createMultipleTriggers(databaseConnection, userId, [trigger]);
}

export { createSingleTrigger, createMultipleTriggers };
