import { type NotYetUpdatedDogTriggersRow } from '../../../main/types/rows/DogTriggersRow.js';
import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { updateSingleTriggerLogReaction } from './updateTriggerLogReaction.js';
import { updateSingleTriggerReminderResult } from './updateTriggerReminderResult.js';
import { updateSingleTriggerActivation } from './updateTriggerActivation.js';
import { updateDogsLastModified } from '../dogs/updateDogs.js';
import { validateMutationCount } from '../../../main/tools/validate/validateMutationCount.js';

async function updateSingleTrigger(
  databaseConnection: Queryable,
  userId: string,
  trigger: NotYetUpdatedDogTriggersRow,
): Promise<void> {
  const promises: Promise<unknown>[] = [];

  promises.push(
    databaseQuery(
      databaseConnection,
      `UPDATE dogTriggers
           SET triggerType                  = ?,
               triggerTimeDelay             = ?,
               triggerFixedTimeType         = ?,
               triggerFixedTimeTypeAmount   = ?,
               triggerFixedTimeHour      = ?,
               triggerFixedTimeMinute    = ?,
               triggerManualCondition       = ?,
               triggerAlarmCreatedCondition = ?,
               triggerLastModified          = UTC_TIMESTAMP(3),
               triggerLastModifiedBy        = ?
         WHERE triggerUUID = ?`,
      [
        trigger.triggerType,
        trigger.triggerTimeDelay,
        trigger.triggerFixedTimeType,
        trigger.triggerFixedTimeTypeAmount,
        trigger.triggerFixedTimeHour,
        trigger.triggerFixedTimeMinute,
        trigger.triggerManualCondition,
        trigger.triggerAlarmCreatedCondition,
        userId,
        trigger.triggerUUID,
      ],
    ),
    updateSingleTriggerLogReaction(databaseConnection, trigger),
    updateSingleTriggerReminderResult(databaseConnection, trigger),
    updateSingleTriggerActivation(databaseConnection, trigger),
  );

  await Promise.all(promises);

  await updateDogsLastModified(databaseConnection, userId, [trigger.dogUUID]);
}

async function updateMultipleTriggers(
  databaseConnection: Queryable,
  userId: string,
  triggers: NotYetUpdatedDogTriggersRow[],
): Promise<void> {
  validateMutationCount(triggers.length, updateMultipleTriggers);
  const promises: Promise<void>[] = triggers.map((t) => updateSingleTrigger(databaseConnection, userId, t));
  await Promise.all(promises);
}

export { updateSingleTrigger, updateMultipleTriggers };
