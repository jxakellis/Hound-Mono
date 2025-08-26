import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { type DogTriggersRow, dogTriggersColumns } from '../../../main/types/rows/DogTriggersRow.js';
import { getTriggerLogReactionsForTriggerUUIDs } from './getTriggerLogReaction.js';
import { getTriggerReminderResultForTriggerUUIDs } from './getTriggerReminderResult.js';
import { getTriggerActivationsForTriggerUUIDs } from './getTriggerActivation.js';

async function getTriggersForUUIDs(
  databaseConnection: Queryable,
  triggerUUIDs: string[],
  includeDeletedTriggers: boolean,
): Promise<DogTriggersRow[]> {
  let triggers = await databaseQuery<DogTriggersRow[]>(
    databaseConnection,
    `SELECT ${dogTriggersColumns}
             FROM dogTriggers dt
            WHERE dt.triggerUUID IN (?)`,
    [triggerUUIDs],
  );

  if (includeDeletedTriggers === false) {
    triggers = triggers.filter((possiblyDeletedTriggers) => possiblyDeletedTriggers.triggerIsDeleted === 0);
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

async function getTriggerForTriggerUUID(
  databaseConnection: Queryable,
  triggerUUID: string,
  includeDeletedTriggers: boolean,
): Promise<DogTriggersRow | undefined> {
  return (await getTriggersForUUIDs(databaseConnection, [triggerUUID], includeDeletedTriggers)).safeIndex(0);
}

async function getAllTriggersForDogUUID(
  databaseConnection: Queryable,
  dogUUID: string,
  includeDeletedTriggers: boolean,
  previousTriggerManagerSynchronization?: Date,
): Promise<DogTriggersRow[]> {
  // TODO EFF create version that supports taking multiple dogUUIDs as params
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

async function getNumberOfTriggersForDogUUIDs(databaseConnection: Queryable, dogUUIDs: string[]): Promise<{ dogUUID: string; count: number }[]> {
  const result = await databaseQuery<{ dogUUID: string; count: number }[]>(
    databaseConnection,
    `SELECT dogUUID, COUNT(*) AS count
      FROM dogTriggers
      WHERE dogUUID IN (?) AND triggerIsDeleted = 0
      GROUP BY dogUUID`,
    [dogUUIDs],
  );
  return result;
}

export {
  getTriggerForTriggerUUID, getTriggersForUUIDs, getAllTriggersForDogUUID, getNumberOfTriggersForDogUUIDs,
};
