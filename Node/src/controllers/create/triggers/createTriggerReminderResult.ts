import { type Queryable, type SQLPrimitiveType, databaseQuery } from '../../../main/database/databaseQuery.js';
import type { NotYetCreatedDogTriggerReminderResultRow } from '../../../main/types/rows/DogTriggerReminderResultRow.js';

async function createMultipleTriggerReminderResults(
  databaseConnection: Queryable,
  reminderResults: NotYetCreatedDogTriggerReminderResultRow[],
): Promise<void> {
  if (reminderResults.length === 0) return;
  const params2D: SQLPrimitiveType[][] = reminderResults.map((result) => [
    result.triggerUUID,
    result.reminderActionTypeId,
    result.reminderCustomActionName,
  ]);

  await databaseQuery<void>(
    databaseConnection,
    'INSERT INTO dogTriggerReminderResult(triggerUUID, reminderActionTypeId, reminderCustomActionName) VALUES ?',
    [params2D],
  );
}

async function createSingleTriggerReminderResult(
  databaseConnection: Queryable,
  reminderResult: NotYetCreatedDogTriggerReminderResultRow,
): Promise<void> {
  await createMultipleTriggerReminderResults(databaseConnection, [reminderResult]);
}

export { createSingleTriggerReminderResult, createMultipleTriggerReminderResults };
