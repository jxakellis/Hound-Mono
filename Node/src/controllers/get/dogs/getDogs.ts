import { type DogTriggersRow } from '../../../main/types/rows/DogTriggersRow.js';
import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { type DogLogsRow } from '../../../main/types/rows/DogLogsRow.js';
import { type DogRemindersRow } from '../../../main/types/rows/DogRemindersRow.js';
import { type DogsRow, type DogsRowWithRemindersLogsTriggers, dogsColumns } from '../../../main/types/rows/DogsRow.js';

import { getAllLogsForDogUUID } from '../logs/getLogs.js';
import { getAllRemindersForDogUUID } from '../reminders/getReminders.js';
import { getAllTriggersForDogUUID } from '../triggers/getTriggers.js';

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
    const [reminders, logs, triggers] = await Promise.all([
      // TODO EFF create version that supports taking multiple dogUUIDs as params
      getAllRemindersForDogUUID(databaseConnection, dog.dogUUID, includeDeletedDogs, previousDogManagerSynchronization),
      getAllLogsForDogUUID(databaseConnection, dog.dogUUID, includeDeletedDogs, previousDogManagerSynchronization),
      getAllTriggersForDogUUID(databaseConnection, dog.dogUUID, includeDeletedDogs, previousDogManagerSynchronization),
    ]);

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
  let dogs = previousDogManagerSynchronization !== undefined
    ? await databaseQuery<DogsRow[]>(
      databaseConnection,
      `SELECT ${dogsColumns}
      FROM dogs d
      LEFT JOIN dogReminders dr ON d.dogUUID = dr.dogUUID
      LEFT JOIN dogLogs dl ON d.dogUUID = dl.dogUUID
      LEFT JOIN dogTriggers dt ON d.dogUUID = dt.dogUUID
      WHERE d.familyId = ? 
      AND (
        TIMESTAMPDIFF(MICROSECOND, COALESCE(d.dogLastModified, d.dogCreated), ?) <= 0
        OR TIMESTAMPDIFF(MICROSECOND, COALESCE(dr.reminderLastModified, dr.reminderCreated), ?) <= 0
        OR TIMESTAMPDIFF(MICROSECOND, COALESCE(dl.logLastModified, dl.logCreated), ?) <= 0
        OR TIMESTAMPDIFF(MICROSECOND, COALESCE(dt.triggerLastModified, dt.triggerCreated), ?) <= 0
      )
      GROUP BY d.dogUUID`,
      [familyId, previousDogManagerSynchronization, previousDogManagerSynchronization, previousDogManagerSynchronization, previousDogManagerSynchronization],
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
    const reminderPromises: Promise<DogRemindersRow[]>[] = dogs.map((dog) => getAllRemindersForDogUUID(databaseConnection, dog.dogUUID, includeDeletedDogs, previousDogManagerSynchronization));
    const logPromises: Promise<DogLogsRow[]>[] = dogs.map((dog) => getAllLogsForDogUUID(databaseConnection, dog.dogUUID, includeDeletedDogs, previousDogManagerSynchronization));
    const triggerPromises: Promise<DogTriggersRow[]>[] = dogs.map((dog) => getAllTriggersForDogUUID(databaseConnection, dog.dogUUID, includeDeletedDogs, previousDogManagerSynchronization));

    const [remindersForDogs, logsForDogs, triggersForDogs] = await Promise.all([
      Promise.all(reminderPromises),
      Promise.all(logPromises),
      Promise.all(triggerPromises),
    ]);

    dogs = dogs.map((dog, index) => ({
      ...dog,
      dogReminders: remindersForDogs[index],
      dogLogs: logsForDogs[index],
      dogTriggers: triggersForDogs[index],
    }));
  }

  return dogs;
}

export { getDogForDogUUID, getAllDogsForFamilyId };
