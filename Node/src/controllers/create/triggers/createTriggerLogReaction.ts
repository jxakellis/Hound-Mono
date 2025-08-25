import { type Queryable, type ResultSetHeader, databaseQuery } from '../../../main/database/databaseQuery.js';
import type { NotYetCreatedDogTriggerLogReactionRow } from '../../../main/types/rows/DogTriggerLogReactionRow.js';

async function createSingleTriggerLogReaction(
  databaseConnection: Queryable,
  reaction: NotYetCreatedDogTriggerLogReactionRow,
): Promise<void> {
  await databaseQuery<ResultSetHeader>(
    databaseConnection,
    'INSERT INTO dogTriggerLogReaction(triggerUUID, logActionTypeId, logCustomActionName) VALUES (?, ?, ?)',
    [
      reaction.triggerUUID,
      reaction.logActionTypeId,
      reaction.logCustomActionName,
    ],
  );
}

async function createMultipleTriggerLogReactions(
  databaseConnection: Queryable,
  reactions: NotYetCreatedDogTriggerLogReactionRow[],
): Promise<void> {
  const promises: Promise<void>[] = [];
  reactions.forEach((reaction) => {
    promises.push(createSingleTriggerLogReaction(
      databaseConnection,
      reaction,
    ));
  });
  await Promise.all(promises);
}

export { createSingleTriggerLogReaction, createMultipleTriggerLogReactions };
