import { type NotYetCreatedDogTriggersRow } from '../../../main/types/rows/DogTriggersRow.js';

import { type Queryable, type ResultSetHeader, databaseQuery } from '../../../main/database/databaseQuery.js';
import { LIMIT } from '../../../main/config/constants.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import { getAllTriggersForDogUUID } from '../../../controllers/get/triggers/getTriggers.js';
import { createTriggerReminderResult } from './createTriggerReminderResult.js';
import { createSingleTriggerLogReaction } from './createTriggerLogReaction.js';
import { createSingleTriggerActivation } from './createTriggerActivation.js';

async function createTriggerForTrigger(
  databaseConnection: Queryable,
  trigger: NotYetCreatedDogTriggersRow,
): Promise<void> {
  const notDeletedTriggers = await getAllTriggersForDogUUID(databaseConnection, trigger.dogUUID, false, undefined);

  if (notDeletedTriggers.length >= LIMIT.NUMBER_OF_TRIGGERS_PER_DOG) {
    throw new HoundError(`Dog trigger limit of ${LIMIT.NUMBER_OF_TRIGGERS_PER_DOG} exceeded`, createTriggerForTrigger, ERROR_CODES.FAMILY.LIMIT.TRIGGER_TOO_LOW);
  }

  await databaseQuery<ResultSetHeader>(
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
          VALUES (
            ?,
            ?,
            ?,
            ?,
            ?, ?, ?, ?,
            ?, ?,
            UTC_TIMESTAMP(3), ?,
            0
            )`,
    [
      trigger.dogUUID,
      trigger.triggerUUID,
      trigger.triggerType,
      trigger.triggerTimeDelay,
      trigger.triggerFixedTimeType, trigger.triggerFixedTimeTypeAmount, trigger.triggerFixedTimeHour, trigger.triggerFixedTimeMinute,
      trigger.triggerManualCondition, trigger.triggerAlarmCreatedCondition,
      trigger.triggerCreatedBy,
    ],
  );

  const promises: Promise<unknown>[] = [];

  trigger.triggerLogReactions?.forEach((triggerLogReaction) => {
    promises.push(createSingleTriggerLogReaction(
      databaseConnection,
      {
        triggerUUID: trigger.triggerUUID,
        logActionTypeId: triggerLogReaction.logActionTypeId,
        logCustomActionName: triggerLogReaction.logCustomActionName,
      },
    ));
  });

  promises.push(createTriggerReminderResult(databaseConnection, {
    triggerUUID: trigger.triggerUUID,
    reminderActionTypeId: trigger.triggerReminderResult.reminderActionTypeId,
    reminderCustomActionName: trigger.triggerReminderResult.reminderCustomActionName,
  }));

  trigger.triggerActivations?.forEach((triggerActivation) => {
    promises.push(createSingleTriggerActivation(databaseConnection, {
      triggerUUID: trigger.triggerUUID,
      activationDate: triggerActivation.activationDate,
    }));
  });

  await Promise.all(promises);
}

async function createTriggersForTriggers(
  databaseConnection: Queryable,
  triggers: NotYetCreatedDogTriggersRow[],
): Promise<void> {
  const promises: Promise<void>[] = [];
  triggers.forEach((trigger) => {
    promises.push(createTriggerForTrigger(
      databaseConnection,
      trigger,
    ));
  });

  await Promise.all(promises);
}

export { createTriggersForTriggers };
