import { type Queryable, type SQLPrimitiveType, databaseQuery } from '../../../main/database/databaseQuery.js';
import type { NotYetCreatedDogTriggerLogReactionRow } from '../../../main/types/rows/DogTriggerLogReactionRow.js';

async function createMultipleTriggerLogReactions(
  databaseConnection: Queryable,
  logReactions: NotYetCreatedDogTriggerLogReactionRow[],
): Promise<void> {
  if (logReactions.length === 0) return;
  const params2D: SQLPrimitiveType[][] = logReactions.map((reaction) => [
    reaction.triggerUUID,
    reaction.logActionTypeId,
    reaction.logCustomActionName,
  ]);

  await databaseQuery<void>(
    databaseConnection,
    'INSERT INTO dogTriggerLogReaction(triggerUUID, logActionTypeId, logCustomActionName) VALUES ?',
    [params2D],
  );
}

async function createSingleTriggerLogReaction(
  databaseConnection: Queryable,
  logReaction: NotYetCreatedDogTriggerLogReactionRow,
): Promise<void> {
  await createMultipleTriggerLogReactions(databaseConnection, [logReaction]);
}

export { createSingleTriggerLogReaction, createMultipleTriggerLogReactions };
