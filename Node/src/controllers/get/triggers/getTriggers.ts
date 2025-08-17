import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { type DogTriggersRow, dogTriggersColumns } from '../../../main/types/rows/DogTriggersRow.js';
import { getTriggerLogReactionsForTriggerUUID, getTriggerLogReactionsForTriggerUUIDs } from './getTriggerLogReaction.js';
import { getTriggerReminderResultForTriggerUUID, getTriggerReminderResultForTriggerUUIDs } from './getTriggerReminderResult.js';
import { getTriggerActivationsForTriggerUUID, getTriggerActivationsForTriggerUUIDs } from './getTriggerActivation.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';

/**
 * If you are querying a single element from the database, previousTriggerManagerSynchronization is not taken.
 * We always want to fetch the specified element along with its reaction lists.
 */
async function getTriggerForTriggerUUID(
  databaseConnection: Queryable,
  triggerUUID: string,
  includeDeletedTriggers: boolean,
): Promise<DogTriggersRow | undefined> {
  // Fetch base trigger row
  let triggers = await databaseQuery<DogTriggersRow[]>(
    databaseConnection,
    `SELECT ${dogTriggersColumns}
      FROM dogTriggers dt
      WHERE dt.triggerUUID = ?
      LIMIT 1`,
    [triggerUUID],
  );

  if (includeDeletedTriggers === false) {
    triggers = triggers.filter((possiblyDeletedTrigger) => possiblyDeletedTrigger.triggerIsDeleted === 0);
  }

  const trigger = triggers.safeIndex(0);
  if (trigger === undefined) {
    return undefined;
  }

  const [triggerLogReactions, triggerReminderResult, triggerActivations] = await Promise.all([
    getTriggerLogReactionsForTriggerUUID(databaseConnection, trigger.triggerUUID),
    getTriggerReminderResultForTriggerUUID(databaseConnection, trigger.triggerUUID),
    getTriggerActivationsForTriggerUUID(databaseConnection, trigger.triggerUUID),
  ]);

  trigger.triggerLogReactions = triggerLogReactions;
  if (triggerReminderResult === undefined) {
    throw new HoundError('Trigger reminder result missing', getTriggerForTriggerUUID, ERROR_CODES.VALUE.MISSING);
  }
  trigger.triggerReminderResult = triggerReminderResult;
  trigger.triggerActivations = triggerActivations;

  return trigger;
}

/**
 * If you are querying multiple elements from the database, previousTriggerManagerSynchronization is optionally taken.
 * We don't always want to fetch all the elements as it could be a lot of unnecessary data.
 */
async function getAllTriggersForDogUUID(
  databaseConnection: Queryable,
  dogUUID: string,
  includeDeletedTriggers: boolean,
  previousTriggerManagerSynchronization?: Date,
): Promise<DogTriggersRow[]> {
  // Base fetch
  let triggers = previousTriggerManagerSynchronization !== undefined
    ? await databaseQuery<DogTriggersRow[]>(
      databaseConnection,
      `SELECT ${dogTriggersColumns}
             FROM dogTriggers dt
            WHERE dt.dogUUID = ?
              AND TIMESTAMPDIFF(MICROSECOND, COALESCE(triggerLastModified, triggerCreated), ?) <= 0`,
      [dogUUID, previousTriggerManagerSynchronization],
    )
    : await databaseQuery<DogTriggersRow[]>(
      databaseConnection,
      `SELECT ${dogTriggersColumns}
             FROM dogTriggers dt
            WHERE dt.dogUUID = ?`,
      [dogUUID],
    );

  if (includeDeletedTriggers === false) {
    triggers = triggers.filter((possiblyDeletedTriggers) => possiblyDeletedTriggers.triggerIsDeleted === 0);
  }

  const triggerUUIDs = triggers.map((t) => t.triggerUUID);

  if (triggerUUIDs.length === 0) {
    return triggers;
  }

  const [allLogReactions, allReminderResults, allActivations] = await Promise.all([
    getTriggerLogReactionsForTriggerUUIDs(databaseConnection, triggerUUIDs),
    getTriggerReminderResultForTriggerUUIDs(databaseConnection, triggerUUIDs),
    getTriggerActivationsForTriggerUUIDs(databaseConnection, triggerUUIDs),
  ]);

  triggers.forEach((trigger) => {
    const updatedTrigger = { ...trigger };
    updatedTrigger.triggerLogReactions = allLogReactions.filter((r) => r.triggerUUID === trigger.triggerUUID);
    [updatedTrigger.triggerReminderResult] = allReminderResults.filter((r) => r.triggerUUID === trigger.triggerUUID);
    updatedTrigger.triggerActivations = allActivations.filter((r) => r.triggerUUID === trigger.triggerUUID);
    Object.assign(trigger, updatedTrigger);
  });

  return triggers;
}

export { getTriggerForTriggerUUID, getAllTriggersForDogUUID };
