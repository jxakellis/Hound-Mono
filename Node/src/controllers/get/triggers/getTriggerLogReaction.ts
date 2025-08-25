import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { dogTriggerLogReactionColumns, type DogTriggerLogReactionRow } from '../../../main/types/rows/DogTriggerLogReactionRow.js';

async function getTriggerLogReactionsForTriggerUUIDs(
  databaseConnection: Queryable,
  triggerUUIDs: string[],
): Promise<(DogTriggerLogReactionRow)[]> {
  if (triggerUUIDs.length === 0) return [];
  return databaseQuery<(
DogTriggerLogReactionRow)[]>(
    databaseConnection,
    `SELECT ${dogTriggerLogReactionColumns}
             FROM dogTriggerLogReaction dtlr
            WHERE dtlr.triggerUUID IN (?)`,
    [triggerUUIDs],
    );
}

async function getTriggerLogReactionsForTriggerUUID(
  databaseConnection: Queryable,
  triggerUUID: string,
): Promise<DogTriggerLogReactionRow[]> {
  return getTriggerLogReactionsForTriggerUUIDs(databaseConnection, [triggerUUID]);
}

export { getTriggerLogReactionsForTriggerUUID, getTriggerLogReactionsForTriggerUUIDs };
