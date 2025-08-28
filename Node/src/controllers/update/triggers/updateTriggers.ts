import { type NotYetUpdatedDogTriggersRow } from '../../../main/types/rows/DogTriggersRow.js';
import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { updateSingleTriggerLogReaction } from './updateTriggerLogReaction.js';
import { updateSingleTriggerReminderResult } from './updateTriggerReminderResult.js';
import { updateSingleTriggerActivation } from './updateTriggerActivation.js';
import { updateDogsLastModified } from '../dogs/updateDogs.js';

async function updateSingleTrigger(
  databaseConnection: Queryable,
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
        trigger.triggerLastModifiedBy,
        trigger.triggerUUID,
      ],
    ),
    updateSingleTriggerLogReaction(databaseConnection, trigger),
    updateSingleTriggerReminderResult(databaseConnection, trigger),
    updateSingleTriggerActivation(databaseConnection, trigger),
  );

  await Promise.all(promises);

  await updateDogsLastModified(databaseConnection, trigger.triggerLastModifiedBy, [trigger.dogUUID]);
}

async function updateMultipleTriggers(
  databaseConnection: Queryable,
  triggers: NotYetUpdatedDogTriggersRow[],
): Promise<void> {
  const promises: Promise<void>[] = triggers.map((t) => updateSingleTrigger(databaseConnection, t));
  await Promise.all(promises);
}

export { updateSingleTrigger, updateMultipleTriggers };
