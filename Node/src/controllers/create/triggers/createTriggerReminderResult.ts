import { type Queryable, type ResultSetHeader, databaseQuery } from '../../../main/database/databaseQuery.js';
import type { NotYetCreatedDogTriggerReminderResultRow } from '../../../main/types/rows/DogTriggerReminderResultRow.js';

/**
*  Queries the database to create a single trigger. If the query is successful, then returns the trigger with created triggerId added to it.
*  If a problem is encountered, creates and throws custom error
*/
async function createTriggerReminderResult(
  databaseConnection: Queryable,
  reaction: NotYetCreatedDogTriggerReminderResultRow,
): Promise<number> {
  const result = await databaseQuery<ResultSetHeader>(
    databaseConnection,
    'INSERT INTO dogTriggerReminderResult(triggerUUID, reminderActionTypeId, reminderCustomActionName) VALUES (?, ?, ?)',
    [
      reaction.triggerUUID,
      reaction.reminderActionTypeId,
      reaction.reminderCustomActionName,
    ],
  );

  return result.insertId;
}

/**
          * Queries the database to create a multiple triggers. If the query is successful, then returns the triggers with their created triggerIds added to them.
          *  If a problem is encountered, creates and throws custom error
          */
async function createTriggerReminderResults(
  databaseConnection: Queryable,
  reactions: NotYetCreatedDogTriggerReminderResultRow[],
): Promise<number[]> {
  const promises: Promise<number>[] = [];
  reactions.forEach((reaction) => {
    // retrieve the original provided body AND the created id
    promises.push(createTriggerReminderResult(
      databaseConnection,
      reaction,
    ));
  });

  const reactionIds = await Promise.all(promises);

  return reactionIds;
}

export { createTriggerReminderResult, createTriggerReminderResults };
