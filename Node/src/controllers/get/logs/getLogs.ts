import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { type DogLogsRow, dogLogsColumns } from '../../../main/types/rows/DogLogsRow.js';
import { getLogAttributeValuesForLogUUIDs } from './getLogAttributeValue.js';
import { getLogLikesForLogUUIDs } from './getLogLike.js';

async function getDogUUIDsForLogUUIDs(databaseConnection: Queryable, logUUIDs: string[]): Promise<string[]> {
  if (logUUIDs.length === 0) {
    return [];
  }

  const results = await databaseQuery<{ dogUUID: string }[]>(
    databaseConnection,
    'SELECT DISTINCT dogUUID FROM dogLogs WHERE logUUID IN (?)',
    [logUUIDs],
  );

  return results.map((r) => r.dogUUID);
}

async function getLogsForUUIDs(databaseConnection: Queryable, logUUIDs: string[], includeDeletedLogs: boolean): Promise<DogLogsRow[]> {
  let logs = await databaseQuery<DogLogsRow[]>(
    databaseConnection,
    `SELECT ${dogLogsColumns}
      FROM dogLogs dl
      WHERE logUUID IN (?)`,
    [logUUIDs],
  );

  if (includeDeletedLogs === false) {
    logs = logs.filter((possiblyDeletedLog) => possiblyDeletedLog.logIsDeleted === 0);
  }

  const [allLikes, allAttributes] = await Promise.all([
    getLogLikesForLogUUIDs(databaseConnection, logUUIDs),
    getLogAttributeValuesForLogUUIDs(databaseConnection, logUUIDs),
  ]);
  logs.forEach((log, index) => {
    logs[index].logLikedByUserIds = allLikes
      .filter((l) => l.logUUID === log.logUUID)
      .map((l) => l.userId);
    logs[index].logAttributeValues = allAttributes
      .filter((a) => a.logUUID === log.logUUID);
  });

  return logs;
}

async function getLogForLogUUID(
  databaseConnection: Queryable,
  logUUID: string,
  includeDeletedLogs: boolean,
): Promise<DogLogsRow | undefined> {
  return (await getLogsForUUIDs(databaseConnection, [logUUID], includeDeletedLogs)).safeIndex(0);
}

async function getLogsForDogUUIDs(
  databaseConnection: Queryable,
  dogUUIDs: string[],
  includeDeletedLogs: boolean,
  previousDogManagerSynchronization?: Date,
): Promise<{ dogUUID: string; rows: DogLogsRow[] }[]> {
  if (dogUUIDs.length === 0) {
    return [];
  }

  let logs = previousDogManagerSynchronization !== undefined && previousDogManagerSynchronization !== null
    ? await databaseQuery<DogLogsRow[]>(
      databaseConnection,
      `SELECT ${dogLogsColumns}
      FROM dogLogs dl
      WHERE dogUUID IN (?) AND TIMESTAMPDIFF(MICROSECOND, COALESCE(logLastModified, logCreated), ?) <= 0`,
      [dogUUIDs, previousDogManagerSynchronization],
    )
    : await databaseQuery<DogLogsRow[]>(
      databaseConnection,
      `SELECT ${dogLogsColumns}
      FROM dogLogs dl
      WHERE dogUUID IN (?)`,
      [dogUUIDs],
    );

  if (includeDeletedLogs === false) {
    logs = logs.filter((possiblyDeletedLog) => possiblyDeletedLog.logIsDeleted === 0);
  }

  const logUUIDs = logs.map((l) => l.logUUID);
  if (logUUIDs.length > 0) {
    const [allLikes, allAttributes] = await Promise.all([
      getLogLikesForLogUUIDs(databaseConnection, logUUIDs),
      getLogAttributeValuesForLogUUIDs(databaseConnection, logUUIDs),
    ]);
    logs.forEach((log, index) => {
      logs[index].logLikedByUserIds = allLikes
        .filter((l) => l.logUUID === log.logUUID)
        .map((l) => l.userId);
      logs[index].logAttributeValues = allAttributes
        .filter((a) => a.logUUID === log.logUUID);
    });
  }

  const grouped: Record<string, DogLogsRow[]> = {};
  dogUUIDs.forEach((dogUUID) => {
    grouped[dogUUID] = [];
  });
  logs.forEach((log) => {
    grouped[log.dogUUID].push(log);
  });

  return Object.entries(grouped).map(([dogUUID, rows]) => ({ dogUUID, rows }));
}

async function getAllLogsForDogUUID(
  databaseConnection: Queryable,
  dogUUID: string,
  includeDeletedLogs: boolean,
  previousDogManagerSynchronization?: Date,
): Promise<DogLogsRow[]> {
  const result = await getLogsForDogUUIDs(
    databaseConnection,
    [dogUUID],
    includeDeletedLogs,
    previousDogManagerSynchronization,
  );
  return result.safeIndex(0)?.rows ?? [];
}

async function getNumberOfLogsForDogUUIDs(databaseConnection: Queryable, dogUUIDs: string[]): Promise<{ dogUUID: string; count: number }[]> {
  const result = await databaseQuery<{ dogUUID: string; count: number }[]>(
    databaseConnection,
    `SELECT dogUUID, COUNT(*) AS count
      FROM dogLogs
      WHERE dogUUID IN (?) AND logIsDeleted = 0
      GROUP BY dogUUID`,
    [dogUUIDs],
  );
  return result;
}

export {
  getLogForLogUUID,
  getLogsForUUIDs,
  getAllLogsForDogUUID,
  getLogsForDogUUIDs,
  getNumberOfLogsForDogUUIDs,
  getDogUUIDsForLogUUIDs,
};
