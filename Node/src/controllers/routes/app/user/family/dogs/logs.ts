import express from 'express';
import { sendLogCreatedNotification } from '../../../../../../main/tools/notifications/sendHoundNotification/sendLogCreatedNotification.js';

import { getLogForLogUUID, getAllLogsForDogUUID, getLogsForUUIDs } from '../../../../../get/logs/getLogs.js';

import { createSingleLog, createMultipleLogs } from '../../../../../create/logs/createLogs.js';

import { markLogDeletedForUUID, markLogsDeletedForUUIDs } from '../../../../../delete/logs/deleteLogs.js';
import { ERROR_CODES, HoundError } from '../../../../../../main/config/errors.js';
import { LENGTH, LIMIT } from '../../../../../../main/config/constants.js';

import {
  formatArray, formatDate, formatNumber, formatUnknownString,
} from '../../../../../../main/format/formatObject.js';
import { sendLogLikedNotification } from '../../../../../../main/tools/notifications/sendHoundNotification/sendLogLikedNotification.js';
import { initNotYetCreatedDogLogAttributeValue } from '../../../../../../main/types/rows/DogLogAttributeValueRow.js';
import { updateMultipleLogs } from '../../../../../../controllers/update/logs/updateLogs.js';
import { type NotYetCreatedDogLogsRow, type NotYetUpdatedDogLogsRow } from '../../../../../../main/types/rows/DogLogsRow.js';
import { validateMutationCount } from '../../../../../../main/tools/validate/validateMutationCount.js';

async function getLogs(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authDogs, authLogs } = res.locals.hound.authenticated;
    const authDog = authDogs.safeIndex(0);
    const authLog = authLogs.safeIndex(0);
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', getLogs, ERROR_CODES.VALUE.MISSING);
    }
    if (authDog === undefined || authDog === null) {
      throw new HoundError('authDog missing', getLogs, ERROR_CODES.VALUE.MISSING);
    }

    if (authLog !== undefined && authLog !== null) {
      const possiblyDeletedLog = await getLogForLogUUID(databaseConnection, authLog.authLog.logUUID, true);

      if (possiblyDeletedLog === undefined || possiblyDeletedLog === null) {
        throw new HoundError('getLogForLogUUID possiblyDeletedLog missing', getLogs, ERROR_CODES.VALUE.MISSING);
      }

      return res.locals.hound.sendSuccessResponse({ data: { row: possiblyDeletedLog } });
    }

    const previousDogManagerSynchronization = formatDate(req.query['previousDogManagerSynchronization'] ?? req.query['userConfigurationPreviousDogManagerSynchronization']);

    const possibleDeletedLogs = await getAllLogsForDogUUID(databaseConnection, authDog.authDog.dogUUID, true, previousDogManagerSynchronization);

    return res.locals.hound.sendSuccessResponse({ data: { rows: possibleDeletedLogs } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function createLog(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authUserId, authFamilyId, authDogs } = res.locals.hound.authenticated;
    const authDog = authDogs.safeIndex(0);
    const { unauthLogsDict } = res.locals.hound.unauthenticated;
    const maxNotifications = LIMIT.NUMBER_OF_LOG_NOTIFICATIONS_PER_REQUEST;

    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', createLog, ERROR_CODES.VALUE.MISSING);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', createLog, ERROR_CODES.PERMISSION.NO.USER);
    }
    if (authFamilyId === undefined || authFamilyId === null) {
      throw new HoundError('Family not found or permission denied', createLog, ERROR_CODES.PERMISSION.NO.FAMILY);
    }
    if (authDog === undefined || authDog === null) {
      throw new HoundError('authDog missing', createLog, ERROR_CODES.VALUE.MISSING);
    }
    if (unauthLogsDict === undefined || unauthLogsDict === null || unauthLogsDict.length === 0) {
      throw new HoundError('unauthLogsDict missing', createLog, ERROR_CODES.VALUE.MISSING);
    }
    validateMutationCount(unauthLogsDict.length, createLog);

    const toCreateLogs: NotYetCreatedDogLogsRow[] = [];

    unauthLogsDict.forEach((unauthNewLogDict) => {
      const logUUID = formatUnknownString(unauthNewLogDict['logUUID'], LENGTH.LOG.UUID);
      if (logUUID === undefined || logUUID === null) {
        throw new HoundError('logUUID missing', createLog, ERROR_CODES.VALUE.MISSING);
      }

      const logStartDate = formatDate(unauthNewLogDict?.['logStartDate']);
      const logEndDate = formatDate(unauthNewLogDict?.['logEndDate']);
      const logActionTypeId = formatNumber(unauthNewLogDict?.['logActionTypeId']);
      const logCustomActionName = formatUnknownString(unauthNewLogDict?.['logCustomActionName']);
      const logNote = formatUnknownString(unauthNewLogDict?.['logNote']);
      const logUnitTypeId = formatNumber(unauthNewLogDict?.['logUnitTypeId']);
      const logNumberOfLogUnits = formatNumber(unauthNewLogDict?.['logNumberOfLogUnits']);
      const logCreatedByReminderUUID = formatUnknownString(unauthNewLogDict?.['logCreatedByReminderUUID']);
      const rawLikedByUserIds = formatArray(unauthNewLogDict?.['logLikedByUserIds']);
      const logLikedByUserIds = rawLikedByUserIds?.map((id) => formatUnknownString(id) ?? '').filter((id) => id !== '');
      if (logLikedByUserIds === undefined || logLikedByUserIds === null) {
        throw new HoundError('logLikedByUserIds missing', createLog, ERROR_CODES.VALUE.MISSING);
      }
      const rawLogAttributeValues = formatArray(unauthNewLogDict?.['logAttributeValues']);
      const logAttributeValues = rawLogAttributeValues?.map((attr) => initNotYetCreatedDogLogAttributeValue(logUUID, attr));
      // TODO TEMP
      const foo = 1;
      if (logAttributeValues === undefined || logAttributeValues === null || foo === 1) {
        throw new HoundError('logAttributeValues missing', createLog, ERROR_CODES.VALUE.MISSING);
      }

      if (logStartDate === undefined || logStartDate === null) {
        throw new HoundError('logStartDate missing', createLog, ERROR_CODES.VALUE.MISSING);
      }
      if (logActionTypeId === undefined || logActionTypeId === null) {
        throw new HoundError('logActionTypeId missing', createLog, ERROR_CODES.VALUE.MISSING);
      }
      if (logCustomActionName === undefined || logCustomActionName === null) {
        throw new HoundError('logCustomActionName missing', createLog, ERROR_CODES.VALUE.MISSING);
      }
      if (logNote === undefined || logNote === null) {
        throw new HoundError('logNote missing', createLog, ERROR_CODES.VALUE.MISSING);
      }

      toCreateLogs.push({
        dogUUID: authDog.authDog.dogUUID,
        logUUID,
        logStartDate,
        logEndDate,
        logActionTypeId,
        logCustomActionName,
        logNote,
        logUnitTypeId,
        logNumberOfLogUnits,
        logCreatedByReminderUUID,
        logCreatedBy: authUserId,
        logLikedByUserIds,
        logAttributeValues,
      });
    });

    const singleLog = toCreateLogs.safeIndex(0);
    if (toCreateLogs.length === 1 && singleLog !== undefined && singleLog !== null) {
      await createSingleLog(databaseConnection, authUserId, singleLog);
      const notificationPromises: Promise<void>[] = [];
      if (notificationPromises.length < maxNotifications) {
        notificationPromises.push(
          sendLogCreatedNotification(
            databaseConnection,
            authUserId,
            authFamilyId,
            singleLog.dogUUID,
            singleLog.logUUID,
            singleLog.logActionTypeId,
            singleLog.logCustomActionName,
          ),
        );
      }
      for (let i = 0; i < singleLog.logLikedByUserIds.length && notificationPromises.length < maxNotifications; i += 1) {
        const id = singleLog.logLikedByUserIds[i];
        notificationPromises.push(
          sendLogLikedNotification(
            databaseConnection,
            id,
            singleLog.dogUUID,
            singleLog.logUUID,
          ),
        );
      }
      await Promise.all(notificationPromises);
      const result = await getLogForLogUUID(databaseConnection, singleLog.logUUID, false);

      if (result === undefined || result === null) {
        throw new HoundError('result missing', createLog, ERROR_CODES.VALUE.MISSING);
      }
      return res.locals.hound.sendSuccessResponse({ data: { row: result } });
    }

    await createMultipleLogs(databaseConnection, authUserId, toCreateLogs);

    const results = await getLogsForUUIDs(databaseConnection, toCreateLogs.map((r) => r.logUUID), false);

    const notificationPromises: Promise<void>[] = [];

    for (let i = 0; i < results.length && notificationPromises.length < maxNotifications; i += 1) {
      const log = results[i];
      notificationPromises.push(
        sendLogCreatedNotification(
          databaseConnection,
          authUserId,
          authFamilyId,
          log.dogUUID,
          log.logUUID,
          log.logActionTypeId,
          log.logCustomActionName,
        ),
      );
    }

    for (let i = 0; i < toCreateLogs.length && notificationPromises.length < maxNotifications; i += 1) {
      const log = toCreateLogs[i];
      for (let j = 0; j < log.logLikedByUserIds.length && notificationPromises.length < maxNotifications; j += 1) {
        const id = log.logLikedByUserIds[j];
        notificationPromises.push(
          sendLogLikedNotification(
            databaseConnection,
            id,
            log.dogUUID,
            log.logUUID,
          ),
        );
      }
    }

    await Promise.all(notificationPromises);

    return res.locals.hound.sendSuccessResponse({ data: { rows: results } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function updateLog(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authUserId, authLogs } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', updateLog, ERROR_CODES.VALUE.MISSING);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', updateLog, ERROR_CODES.PERMISSION.NO.USER);
    }
    if (authLogs === undefined || authLogs === null || authLogs.length === 0) {
      throw new HoundError('authLog missing', updateLog, ERROR_CODES.VALUE.MISSING);
    }
    validateMutationCount(authLogs.length, updateLog);

    const toUpdateLogs: NotYetUpdatedDogLogsRow[] = [];
    const notificationPromises: Promise<void>[] = [];
    const maxNotifications = LIMIT.NUMBER_OF_LOG_NOTIFICATIONS_PER_REQUEST;

    authLogs.forEach((authLog) => {
      const logStartDate = formatDate(authLog.unauthNewLogDict?.['logStartDate']);
      const logEndDate = formatDate(authLog.unauthNewLogDict?.['logEndDate']);
      const logActionTypeId = formatNumber(authLog.unauthNewLogDict?.['logActionTypeId']);
      const logCustomActionName = formatUnknownString(authLog.unauthNewLogDict?.['logCustomActionName']);
      const logNote = formatUnknownString(authLog.unauthNewLogDict?.['logNote']);
      const logUnitTypeId = formatNumber(authLog.unauthNewLogDict?.['logUnitTypeId']);
      const logNumberOfLogUnits = formatNumber(authLog.unauthNewLogDict?.['logNumberOfLogUnits']);
      const logCreatedByReminderUUID = formatUnknownString(authLog.unauthNewLogDict?.['logCreatedByReminderUUID']);
      const rawLikedByUserIds = formatArray(authLog.unauthNewLogDict?.['logLikedByUserIds']);
      const logLikedByUserIds = rawLikedByUserIds?.map((id) => formatUnknownString(id) ?? '').filter((id) => id !== '');
      if (logLikedByUserIds === undefined || logLikedByUserIds === null) {
        throw new HoundError('logLikedByUserIds missing', updateLog, ERROR_CODES.VALUE.MISSING);
      }
      const rawLogAttributeValues = formatArray(authLog.unauthNewLogDict?.['logAttributeValues']);
      const logAttributeValues = rawLogAttributeValues?.map((attr) => initNotYetCreatedDogLogAttributeValue(authLog.authLog.logUUID, attr));
      if (logAttributeValues === undefined || logAttributeValues === null) {
        throw new HoundError('logAttributeValues missing', updateLog, ERROR_CODES.VALUE.MISSING);
      }

      if (logStartDate === undefined || logStartDate === null) {
        throw new HoundError('logStartDate missing', updateLog, ERROR_CODES.VALUE.MISSING);
      }
      if (logActionTypeId === undefined || logActionTypeId === null) {
        throw new HoundError('logActionTypeId missing', updateLog, ERROR_CODES.VALUE.MISSING);
      }
      if (logCustomActionName === undefined || logCustomActionName === null) {
        throw new HoundError('logCustomActionName missing', updateLog, ERROR_CODES.VALUE.MISSING);
      }
      if (logNote === undefined || logNote === null) {
        throw new HoundError('logNote missing', updateLog, ERROR_CODES.VALUE.MISSING);
      }

      toUpdateLogs.push({
        dogUUID: authLog.authLog.dogUUID,
        logId: authLog.authLog.logId,
        logUUID: authLog.authLog.logUUID,
        logStartDate,
        logEndDate,
        logActionTypeId,
        logCustomActionName,
        logNote,
        logUnitTypeId,
        logNumberOfLogUnits,
        logCreatedByReminderUUID,
        logLastModifiedBy: authUserId,
        logLikedByUserIds,
        logAttributeValues,
      });

      const oldLikeUserIds = authLog.authLog.logLikedByUserIds;
      const newLikeUserIds = logLikedByUserIds;
      const addedLikeUserIds = newLikeUserIds.filter((id) => !oldLikeUserIds.includes(id));

      if (addedLikeUserIds.length > 0) {
        for (let i = 0; i < addedLikeUserIds.length && notificationPromises.length < maxNotifications; i += 1) {
          const addedLikeUserId = addedLikeUserIds[i];
          notificationPromises.push(
            sendLogLikedNotification(
              databaseConnection,
              addedLikeUserId,
              authLog.authLog.dogUUID,
              authLog.authLog.logUUID,
            ),
          );
        }
      }
    });

    await updateMultipleLogs(databaseConnection, toUpdateLogs);

    await Promise.all(notificationPromises);

    const results = await getLogsForUUIDs(databaseConnection, toUpdateLogs.map((log) => log.logUUID), false);

    return res.locals.hound.sendSuccessResponse({ data: { rows: results } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function deleteLog(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authLogs, authUserId } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', deleteLog, ERROR_CODES.VALUE.MISSING);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', deleteLog, ERROR_CODES.PERMISSION.NO.USER);
    }
    if (authLogs === undefined || authLogs === null || authLogs.length === 0) {
      throw new HoundError('authLog missing', deleteLog, ERROR_CODES.VALUE.MISSING);
    }
    validateMutationCount(authLogs.length, deleteLog);

    if (authLogs.length === 1) {
      await markLogDeletedForUUID(databaseConnection, authLogs[0].authLog.logUUID, authUserId);
      return res.locals.hound.sendSuccessResponse({ data: { } });
    }

    const logUUIDs = authLogs.map((authLog) => authLog.authLog.logUUID);
    await markLogsDeletedForUUIDs(databaseConnection, logUUIDs, authUserId);

    return res.locals.hound.sendSuccessResponse({ data: { } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

export {
  getLogs, createLog, updateLog, deleteLog,
};
