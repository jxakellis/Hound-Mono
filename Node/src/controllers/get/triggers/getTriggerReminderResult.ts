import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { dogTriggerReminderResultColumns, type DogTriggerReminderResultRow } from '../../../main/types/rows/DogTriggerReminderResultRow.js';

async function getTriggerReminderResultForTriggerUUIDs(
  databaseConnection: Queryable,
  triggerUUIDs: string[],
): Promise<(DogTriggerReminderResultRow)[]> {
  if (triggerUUIDs.length === 0) return [];
  return databaseQuery<(
DogTriggerReminderResultRow)[]>(
    databaseConnection,
    `SELECT ${dogTriggerReminderResultColumns}
             FROM dogTriggerReminderResult dtrr
            WHERE dtrr.triggerUUID IN (?)`,
    [triggerUUIDs],
    );
}

async function getTriggerReminderResultForTriggerUUID(
  databaseConnection: Queryable,
  triggerUUID: string,
): Promise<DogTriggerReminderResultRow | undefined> {
  return (await getTriggerReminderResultForTriggerUUIDs(databaseConnection, [triggerUUID])).safeIndex(0);
}

export { getTriggerReminderResultForTriggerUUID, getTriggerReminderResultForTriggerUUIDs };
