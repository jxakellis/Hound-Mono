import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import type { NotYetCreatedDogTriggerReminderResultRow } from '../../../main/types/rows/DogTriggerReminderResultRow.js';

async function createMultipleTriggerReminderResults(
  databaseConnection: Queryable,
  reactions: NotYetCreatedDogTriggerReminderResultRow[],
): Promise<void> {
  if (reactions.length === 0) return;
  // TODO TEST MULTIPLE
  const formatted = reactions.map((reaction) => [
    reaction.triggerUUID,
    reaction.reminderActionTypeId,
    reaction.reminderCustomActionName,
  ]);

  await databaseQuery<void>(
    databaseConnection,
    'INSERT INTO dogTriggerReminderResult(triggerUUID, reminderActionTypeId, reminderCustomActionName) VALUES ?',
    [formatted],
  );
}

async function createSingleTriggerReminderResult(
  databaseConnection: Queryable,
  reaction: NotYetCreatedDogTriggerReminderResultRow,
): Promise<void> {
  await createMultipleTriggerReminderResults(databaseConnection, [reaction]);
}

export { createSingleTriggerReminderResult, createMultipleTriggerReminderResults };
