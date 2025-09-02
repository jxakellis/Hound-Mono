import { createSingleTriggerReminderResult } from '../../create/triggers/createTriggerReminderResult.js';
import { type NotYetUpdatedDogTriggersRow } from '../../../main/types/rows/DogTriggersRow.js';
import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { getTriggerReminderResultForTriggerUUID } from '../../get/triggers/getTriggerReminderResult.js';

async function updateSingleTriggerReminderResult(
  databaseConnection: Queryable,
  trigger: NotYetUpdatedDogTriggersRow,
): Promise<void> {
  const existingReminderResult = await getTriggerReminderResultForTriggerUUID(databaseConnection, trigger.triggerUUID);
  const newReminderResult = trigger.triggerReminderResult;

  // Helper to create a comparable key
  function reactionKey(r: { reminderActionTypeId: number; reminderCustomActionName?: string }): string {
    return `${r.reminderActionTypeId}:${r.reminderCustomActionName ?? ''}`;
  }

  if (existingReminderResult === undefined || existingReminderResult === null) {
    await createSingleTriggerReminderResult(databaseConnection, {
      triggerUUID: trigger.triggerUUID,
      reminderActionTypeId: newReminderResult.reminderActionTypeId,
      reminderCustomActionName: newReminderResult.reminderCustomActionName,
    });
    return;
  }

  if (reactionKey(newReminderResult) !== reactionKey(existingReminderResult)) {
    await databaseQuery(
      databaseConnection,
      'DELETE dogTriggerReminderResult WHERE triggerUUID = ? AND reminderActionTypeId = ? AND reminderCustomActionName = ?',
      [trigger.triggerUUID, existingReminderResult.reminderActionTypeId, existingReminderResult.reminderCustomActionName],
    );
    await createSingleTriggerReminderResult(databaseConnection, {
      triggerUUID: trigger.triggerUUID,
      reminderActionTypeId: newReminderResult.reminderActionTypeId,
      reminderCustomActionName: newReminderResult.reminderCustomActionName,
    });
  }
}

async function updateMultipleTriggerReminderResults(
  databaseConnection: Queryable,
  triggers: NotYetUpdatedDogTriggersRow[],
): Promise<void> {
  const promises: Promise<void>[] = triggers.map((t) => updateSingleTriggerReminderResult(databaseConnection, t));
  await Promise.all(promises);
}

export { updateSingleTriggerReminderResult, updateMultipleTriggerReminderResults };
