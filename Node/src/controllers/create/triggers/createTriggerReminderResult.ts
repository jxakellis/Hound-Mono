import { type Queryable, type SQLPrimitiveType, databaseQuery } from '../../../main/database/databaseQuery.js';
import type { NotYetCreatedDogTriggerReminderResultRow } from '../../../main/types/rows/DogTriggerReminderResultRow.js';

async function createMultipleTriggerReminderResults(
  databaseConnection: Queryable,
  reactions: NotYetCreatedDogTriggerReminderResultRow[],
): Promise<void> {
  if (reactions.length === 0) return;
  // TODO TEST MULTIPLE
  const params2D: SQLPrimitiveType[][] = reactions.map((reaction) => [
    reaction.triggerUUID,
    reaction.reminderActionTypeId,
    reaction.reminderCustomActionName,
  ]);

  await databaseQuery<void>(
    databaseConnection,
    'INSERT INTO dogTriggerReminderResult(triggerUUID, reminderActionTypeId, reminderCustomActionName) VALUES ?',
    [params2D],
  );
}

async function createSingleTriggerReminderResult(
  databaseConnection: Queryable,
  reaction: NotYetCreatedDogTriggerReminderResultRow,
): Promise<void> {
  await createMultipleTriggerReminderResults(databaseConnection, [reaction]);
}

export { createSingleTriggerReminderResult, createMultipleTriggerReminderResults };
