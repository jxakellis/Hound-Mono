import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import type { NotYetCreatedDogTriggerLogReactionRow } from '../../../main/types/rows/DogTriggerLogReactionRow.js';

async function createMultipleTriggerLogReactions(
  databaseConnection: Queryable,
  reactions: NotYetCreatedDogTriggerLogReactionRow[],
): Promise<void> {
  if (reactions.length === 0) return;
  // TODO TEST MULTIPLE
  const formatted = reactions.map((reaction) => [
    reaction.triggerUUID,
    reaction.logActionTypeId,
    reaction.logCustomActionName,
  ]);

  await databaseQuery<void>(
    databaseConnection,
    'INSERT INTO dogTriggerLogReaction(triggerUUID, logActionTypeId, logCustomActionName) VALUES ?',
    [formatted],
  );
}

async function createSingleTriggerLogReaction(
  databaseConnection: Queryable,
  reaction: NotYetCreatedDogTriggerLogReactionRow,
): Promise<void> {
  await createMultipleTriggerLogReactions(databaseConnection, [reaction]);
}

export { createSingleTriggerLogReaction, createMultipleTriggerLogReactions };
