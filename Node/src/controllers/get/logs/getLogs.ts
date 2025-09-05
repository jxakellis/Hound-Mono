import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { type DogLogsRow, dogLogsColumns } from '../../../main/types/rows/DogLogsRow.js';
import type { DogLogLikeRow } from '../../../main/types/rows/DogLogLikeRow.js';
import type { DogLogAttributeValueRow } from '../../../main/types/rows/DogLogAttributeValueRow.js';
import { getLogAttributeValuesForLogUUIDs } from './getLogAttributeValue.js';
import { getLogLikesForLogUUIDs } from './getLogLike.js';

function attachLikesAndAttributes(
  logs: DogLogsRow[],
  likes: DogLogLikeRow[],
  attributes: DogLogAttributeValueRow[],
): void {
  const likesMap = new Map<string, string[]>();
  likes.forEach((l) => {
    const arr = likesMap.get(l.logUUID);
    if (arr === undefined) {
      likesMap.set(l.logUUID, [l.userId]);
    }
    else {
      arr.push(l.userId);
    }
  });
  const attrMap = new Map<string, DogLogAttributeValueRow[]>();
  attributes.forEach((a) => {
    const arr = attrMap.get(a.logUUID);
    if (arr === undefined) {
      attrMap.set(a.logUUID, [a]);
    }
    else {
      arr.push(a);
    }
  });
  logs.forEach((log) => {
    const l = log;
    l.logLikedByUserIds = likesMap.get(l.logUUID) ?? [];
    l.logAttributeValues = attrMap.get(l.logUUID) ?? [];
  });
}

async function getDogUUIDsForLogUUIDs(databaseConnection: Queryable, logUUIDs: string[]): Promise<string[]> {
  if (logUUIDs.length === 0) {
    return [];
  }

  const results = await databaseQuery<{ dogUUID: string }[]>(
    databaseConnection,
    'SELECT dogUUID FROM dogLogs WHERE logUUID IN (?)',
    [logUUIDs],
  );

  return [...new Set(results.map((r) => r.dogUUID))];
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
  attachLikesAndAttributes(logs, allLikes, allAttributes);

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
      WHERE dogUUID IN (?)
        AND ((logLastModified IS NOT NULL AND logLastModified >= ?)
          OR (logLastModified IS NULL AND logCreated >= ?))`,
      [dogUUIDs, previousDogManagerSynchronization, previousDogManagerSynchronization],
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
    attachLikesAndAttributes(logs, allLikes, allAttributes);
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
