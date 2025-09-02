import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { type DogsRow, type DogsRowWithRemindersLogsTriggers, dogsColumns } from '../../../main/types/rows/DogsRow.js';

import { getLogsForDogUUIDs } from '../logs/getLogs.js';
import { getRemindersForDogUUIDs } from '../reminders/getReminders.js';
import { getTriggersForDogUUIDs } from '../triggers/getTriggers.js';

// Overload the function signatures to return different types depending upon includeRemindersLogsTriggers
async function getDogForDogUUID(
  databaseConnection: Queryable,
  dogUUID: string,
  includeDeletedDogs: boolean,
  includeRemindersLogsTriggers: false,
  previousDogManagerSynchronization?: Date,
): Promise<DogsRow | undefined>;
async function getDogForDogUUID(
  databaseConnection: Queryable,
  dogUUID: string,
  includeDeletedDogs: boolean,
  includeRemindersLogsTriggers: true,
  previousDogManagerSynchronization?: Date,
): Promise<DogsRowWithRemindersLogsTriggers | undefined>;

async function getDogForDogUUID(
  databaseConnection: Queryable,
  dogUUID: string,
  includeDeletedDogs: boolean,
  includeRemindersLogsTriggers: boolean,
  previousDogManagerSynchronization?: Date,
): Promise<DogsRow | DogsRowWithRemindersLogsTriggers | undefined> {
  let dogs = await databaseQuery<DogsRow[]>(
    databaseConnection,
    `SELECT ${dogsColumns}
      FROM dogs d
      WHERE dogUUID = ?
      LIMIT 1`,
    [dogUUID],
  );

  if (includeDeletedDogs === false) {
    dogs = dogs.filter((possiblyDeletedDog) => possiblyDeletedDog.dogIsDeleted === 0);
  }

  const dog = dogs.safeIndex(0);

  // no need to do anything else as there are no dogs
  if (dog === undefined || dog === null) {
    return undefined;
  }

  if (includeRemindersLogsTriggers === true) {
    const [reminderResults, logResults, triggerResults] = await Promise.all([
      getRemindersForDogUUIDs(databaseConnection, [dog.dogUUID], includeDeletedDogs, previousDogManagerSynchronization),
      getLogsForDogUUIDs(databaseConnection, [dog.dogUUID], includeDeletedDogs, previousDogManagerSynchronization),
      getTriggersForDogUUIDs(databaseConnection, [dog.dogUUID], includeDeletedDogs, previousDogManagerSynchronization),
    ]);
    const reminders = reminderResults.safeIndex(0)?.rows ?? [];
    const logs = logResults.safeIndex(0)?.rows ?? [];
    const triggers = triggerResults.safeIndex(0)?.rows ?? [];

    return {
      ...dog,
      dogReminders: reminders,
      dogLogs: logs,
      dogTriggers: triggers,
    };
  }

  return dog;
}

// Overload the function signatures to return different types depending upon includeRemindersLogsTriggers
async function getAllDogsForFamilyId(
  databaseConnection: Queryable,
  familyId: string,
  includeDeletedDogs: boolean,
  includeRemindersLogsTriggers: false,
  previousDogManagerSynchronization?: Date,
): Promise<DogsRow[]>;
async function getAllDogsForFamilyId(
  databaseConnection: Queryable,
  familyId: string,
  includeDeletedDogs: boolean,
  includeRemindersLogsTriggers: true,
  previousDogManagerSynchronization?: Date,
): Promise<DogsRowWithRemindersLogsTriggers[]>;

async function getAllDogsForFamilyId(
  databaseConnection: Queryable,
  familyId: string,
  includeDeletedDogs: boolean,
  includeRemindersLogsTriggers: boolean,
  previousDogManagerSynchronization?: Date,
): Promise<DogsRow[] | DogsRowWithRemindersLogsTriggers[]> {
  let dogs = previousDogManagerSynchronization !== undefined && previousDogManagerSynchronization !== null
    ? await databaseQuery<DogsRow[]>(
      databaseConnection,
      `SELECT ${dogsColumns}
      FROM dogs d
      WHERE d.familyId = ?
      AND TIMESTAMPDIFF(MICROSECOND, COALESCE(d.dogLastModified, d.dogCreated), ?) <= 0`,
      [familyId, previousDogManagerSynchronization],
    )
    : await databaseQuery<DogsRow[]>(
      databaseConnection,
      `SELECT ${dogsColumns}
      FROM dogs d
      WHERE familyId = ?`,
      [familyId],
    );

  if (includeDeletedDogs === false) {
    dogs = dogs.filter((possiblyDeletedDog) => possiblyDeletedDog.dogIsDeleted === 0);
  }

  if (includeRemindersLogsTriggers === true) {
    const dogUUIDs = dogs.map((dog) => dog.dogUUID);
    const [remindersForDogs, logsForDogs, triggersForDogs] = await Promise.all([
      getRemindersForDogUUIDs(databaseConnection, dogUUIDs, includeDeletedDogs, previousDogManagerSynchronization),
      getLogsForDogUUIDs(databaseConnection, dogUUIDs, includeDeletedDogs, previousDogManagerSynchronization),
      getTriggersForDogUUIDs(databaseConnection, dogUUIDs, includeDeletedDogs, previousDogManagerSynchronization),
    ]);

    const remindersMap = new Map(remindersForDogs.map((r) => [r.dogUUID, r.rows]));
    const logsMap = new Map(logsForDogs.map((l) => [l.dogUUID, l.rows]));
    const triggersMap = new Map(triggersForDogs.map((t) => [t.dogUUID, t.rows]));

    dogs = dogs.map((dog) => ({
      ...dog,
      dogReminders: remindersMap.get(dog.dogUUID) ?? [],
      dogLogs: logsMap.get(dog.dogUUID) ?? [],
      dogTriggers: triggersMap.get(dog.dogUUID) ?? [],
    }));
  }

  return dogs;
}

export { getDogForDogUUID, getAllDogsForFamilyId };
