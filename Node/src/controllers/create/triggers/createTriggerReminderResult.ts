import { type Queryable, type ResultSetHeader, databaseQuery } from '../../../main/database/databaseQuery.js';
import type { NotYetCreatedDogTriggerReminderResultRow } from '../../../main/types/rows/DogTriggerReminderResultRow.js';

async function createTriggerReminderResult(
  databaseConnection: Queryable,
  reaction: NotYetCreatedDogTriggerReminderResultRow,
): Promise<void> {
  await databaseQuery<ResultSetHeader>(
    databaseConnection,
    'INSERT INTO dogTriggerReminderResult(triggerUUID, reminderActionTypeId, reminderCustomActionName) VALUES (?, ?, ?)',
    [
      reaction.triggerUUID,
      reaction.reminderActionTypeId,
      reaction.reminderCustomActionName,
    ],
  );
}

async function createTriggerReminderResults(
  databaseConnection: Queryable,
  reactions: NotYetCreatedDogTriggerReminderResultRow[],
): Promise<void> {
  const promises: Promise<void>[] = [];
  reactions.forEach((reaction) => {
    promises.push(createTriggerReminderResult(
      databaseConnection,
      reaction,
    ));
  });
  await Promise.all(promises);
}

export { createTriggerReminderResult, createTriggerReminderResults };
