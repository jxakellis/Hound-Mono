import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { type DogsRow, type DogsRowWithSubObjects, dogsColumns } from '../../../main/types/rows/DogsRow.js';
import { getDogContactsForDogUUIDs } from '../dogContacts/getDogContacts.js';

import { getLogsForDogUUIDs } from '../logs/getLogs.js';
import { getRemindersForDogUUIDs } from '../reminders/getReminders.js';
import { getTriggersForDogUUIDs } from '../triggers/getTriggers.js';

// Overload the function signatures to return different types depending upon includeSubObjects
async function getDogForDogUUID(
  databaseConnection: Queryable,
  dogUUID: string,
  includeDeletedDogs: boolean,
  includeSubObjects: false,
  previousDogManagerSynchronization?: Date,
): Promise<DogsRow | undefined>;
async function getDogForDogUUID(
  databaseConnection: Queryable,
  dogUUID: string,
  includeDeletedDogs: boolean,
  includeSubObjects: true,
  previousDogManagerSynchronization?: Date,
): Promise<DogsRowWithSubObjects | undefined>;

async function getDogForDogUUID(
  databaseConnection: Queryable,
  dogUUID: string,
  includeDeletedDogs: boolean,
  includeSubObjects: boolean,
  previousDogManagerSynchronization?: Date,
): Promise<DogsRow | DogsRowWithSubObjects | undefined> {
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

  if (includeSubObjects === true) {
    const [reminderResults, logResults, triggerResults, contactResults] = await Promise.all([
      getRemindersForDogUUIDs(databaseConnection, [dog.dogUUID], includeDeletedDogs, previousDogManagerSynchronization),
      getLogsForDogUUIDs(databaseConnection, [dog.dogUUID], includeDeletedDogs, previousDogManagerSynchronization),
      getTriggersForDogUUIDs(databaseConnection, [dog.dogUUID], includeDeletedDogs, previousDogManagerSynchronization),
      getDogContactsForDogUUIDs(databaseConnection, [dog.dogUUID], includeDeletedDogs, previousDogManagerSynchronization),
    ]);
    const reminders = reminderResults.safeIndex(0)?.rows ?? [];
    const logs = logResults.safeIndex(0)?.rows ?? [];
    const triggers = triggerResults.safeIndex(0)?.rows ?? [];
    const contacts = contactResults.safeIndex(0)?.rows ?? [];

    return {
      ...dog,
      dogReminders: reminders,
      dogLogs: logs,
      dogTriggers: triggers,
      dogContacts: contacts,
    };
  }

  return dog;
}

// Overload the function signatures to return different types depending upon includeSubObjects
async function getAllDogsForFamilyId(
  databaseConnection: Queryable,
  familyId: string,
  includeDeletedDogs: boolean,
  includeSubObjects: false,
  previousDogManagerSynchronization?: Date,
): Promise<DogsRow[]>;
async function getAllDogsForFamilyId(
  databaseConnection: Queryable,
  familyId: string,
  includeDeletedDogs: boolean,
  includeSubObjects: true,
  previousDogManagerSynchronization?: Date,
): Promise<DogsRowWithSubObjects[]>;

async function getAllDogsForFamilyId(
  databaseConnection: Queryable,
  familyId: string,
  includeDeletedDogs: boolean,
  includeSubObjects: boolean,
  previousDogManagerSynchronization?: Date,
): Promise<DogsRow[] | DogsRowWithSubObjects[]> {
  let dogs = previousDogManagerSynchronization !== undefined && previousDogManagerSynchronization !== null
    ? await databaseQuery<DogsRow[]>(
      databaseConnection,
      `SELECT ${dogsColumns}
      FROM dogs d
      WHERE d.familyId = ?
      AND ((d.dogLastModified IS NOT NULL AND d.dogLastModified >= ?)
        OR (d.dogLastModified IS NULL AND d.dogCreated >= ?))`,
      [familyId, previousDogManagerSynchronization, previousDogManagerSynchronization],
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

  if (includeSubObjects === true) {
    const dogUUIDs = dogs.map((dog) => dog.dogUUID);
    const [remindersForDogs, logsForDogs, triggersForDogs, contactsForDog] = await Promise.all([
      getRemindersForDogUUIDs(databaseConnection, dogUUIDs, includeDeletedDogs, previousDogManagerSynchronization),
      getLogsForDogUUIDs(databaseConnection, dogUUIDs, includeDeletedDogs, previousDogManagerSynchronization),
      getTriggersForDogUUIDs(databaseConnection, dogUUIDs, includeDeletedDogs, previousDogManagerSynchronization),
      getDogContactsForDogUUIDs(databaseConnection, dogUUIDs, includeDeletedDogs, previousDogManagerSynchronization),
    ]);

    const remindersMap = new Map(remindersForDogs.map((r) => [r.dogUUID, r.rows]));
    const logsMap = new Map(logsForDogs.map((l) => [l.dogUUID, l.rows]));
    const triggersMap = new Map(triggersForDogs.map((t) => [t.dogUUID, t.rows]));
    const contactsMap = new Map(contactsForDog.map((c) => [c.dogUUID, c.rows]));

    dogs = dogs.map((dog) => ({
      ...dog,
      dogReminders: remindersMap.get(dog.dogUUID) ?? [],
      dogLogs: logsMap.get(dog.dogUUID) ?? [],
      dogTriggers: triggersMap.get(dog.dogUUID) ?? [],
      dogContacts: contactsMap.get(dog.dogUUID) ?? [],
    }));
  }

  return dogs;
}

export { getDogForDogUUID, getAllDogsForFamilyId };
