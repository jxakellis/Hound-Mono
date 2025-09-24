import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { type DogTriggersRow, dogTriggersColumns } from '../../../main/types/rows/DogTriggersRow.js';
import { getTriggerLogReactionsForTriggerUUIDs } from './getTriggerLogReaction.js';
import { getTriggerReminderResultForTriggerUUIDs } from './getTriggerReminderResult.js';
import { getTriggerActivationsForTriggerUUIDs } from './getTriggerActivation.js';

function groupByTriggerUUID<T extends { triggerUUID: string }>(rows: T[]): Record<string, T[]> {
  const grouped: Record<string, T[]> = {};
  rows.forEach((row) => {
    if (grouped[row.triggerUUID] === undefined) {
      grouped[row.triggerUUID] = [];
    }
    grouped[row.triggerUUID].push(row);
  });
  return grouped;
}

async function getDogUUIDsForTriggerUUIDs(
  databaseConnection: Queryable,
  triggerUUIDs: string[],
): Promise<string[]> {
  if (triggerUUIDs.length === 0) {
    return [];
  }

  const results = await databaseQuery<{ dogUUID: string }[]>(
    databaseConnection,
    'SELECT DISTINCT dogUUID FROM dogTriggers WHERE triggerUUID IN (?)',
    [triggerUUIDs],
  );

  return results.map((r) => r.dogUUID);
}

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

  const reactionsByTrigger = groupByTriggerUUID(allLogReactions);
  const reminderResultsByTrigger = groupByTriggerUUID(allReminderResults);
  const activationsByTrigger = groupByTriggerUUID(allActivations);

  triggers.forEach((trigger) => {
    const updatedTrigger = { ...trigger };
    updatedTrigger.triggerLogReactions = reactionsByTrigger[trigger.triggerUUID] ?? [];
    [updatedTrigger.triggerReminderResult] = reminderResultsByTrigger[trigger.triggerUUID] ?? [];
    updatedTrigger.triggerActivations = activationsByTrigger[trigger.triggerUUID] ?? [];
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

async function getTriggersForDogUUIDs(
  databaseConnection: Queryable,
  dogUUIDs: string[],
  includeDeletedTriggers: boolean,
  previousTriggerManagerSynchronization?: Date,
): Promise<{ dogUUID: string; rows: DogTriggersRow[] }[]> {
  if (dogUUIDs.length === 0) {
    return [];
  }

  let triggers = previousTriggerManagerSynchronization !== undefined && previousTriggerManagerSynchronization !== null
    ? await databaseQuery<DogTriggersRow[]>(
      databaseConnection,
      `SELECT ${dogTriggersColumns}
             FROM dogTriggers dt
            WHERE dt.dogUUID IN (?)
              AND ((triggerLastModified IS NOT NULL AND triggerLastModified >= ?)
                OR (triggerLastModified IS NULL AND triggerCreated >= ?))`,
      [dogUUIDs, previousTriggerManagerSynchronization, previousTriggerManagerSynchronization],
    )
    : await databaseQuery<DogTriggersRow[]>(
      databaseConnection,
      `SELECT ${dogTriggersColumns}
             FROM dogTriggers dt
            WHERE dt.dogUUID IN (?)`,
      [dogUUIDs],
    );

  if (includeDeletedTriggers === false) {
    triggers = triggers.filter((possiblyDeletedTriggers) => possiblyDeletedTriggers.triggerIsDeleted === 0);
  }

  const triggerUUIDs = triggers.map((t) => t.triggerUUID);

  const [allLogReactions, allReminderResults, allActivations] = triggerUUIDs.length === 0
    ? [[], [], []]
    : await Promise.all([
      getTriggerLogReactionsForTriggerUUIDs(databaseConnection, triggerUUIDs),
      getTriggerReminderResultForTriggerUUIDs(databaseConnection, triggerUUIDs),
      getTriggerActivationsForTriggerUUIDs(databaseConnection, triggerUUIDs),
    ]);

  const reactionsByTrigger = groupByTriggerUUID(allLogReactions);
  const reminderResultsByTrigger = groupByTriggerUUID(allReminderResults);
  const activationsByTrigger = groupByTriggerUUID(allActivations);

  triggers.forEach((trigger) => {
    const updatedTrigger = { ...trigger };
    updatedTrigger.triggerLogReactions = reactionsByTrigger[trigger.triggerUUID] ?? [];
    [updatedTrigger.triggerReminderResult] = reminderResultsByTrigger[trigger.triggerUUID] ?? [];
    updatedTrigger.triggerActivations = activationsByTrigger[trigger.triggerUUID] ?? [];
    Object.assign(trigger, updatedTrigger);
  });

  const grouped: Record<string, DogTriggersRow[]> = {};
  dogUUIDs.forEach((dogUUID) => {
    grouped[dogUUID] = [];
  });
  triggers.forEach((trigger) => {
    grouped[trigger.dogUUID].push(trigger);
  });

  return Object.entries(grouped).map(([dogUUID, rows]) => ({ dogUUID, rows }));
}

async function getAllTriggersForDogUUID(
  databaseConnection: Queryable,
  dogUUID: string,
  includeDeletedTriggers: boolean,
  previousTriggerManagerSynchronization?: Date,
): Promise<DogTriggersRow[]> {
  const result = await getTriggersForDogUUIDs(
    databaseConnection,
    [dogUUID],
    includeDeletedTriggers,
    previousTriggerManagerSynchronization,
  );
  return result.safeIndex(0)?.rows ?? [];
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
  getTriggerForTriggerUUID,
  getTriggersForUUIDs,
  getAllTriggersForDogUUID,
  getTriggersForDogUUIDs,
  getNumberOfTriggersForDogUUIDs,
  getDogUUIDsForTriggerUUIDs,
};
