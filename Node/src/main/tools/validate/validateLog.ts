import express from 'express';
import {
  formatArray, formatDict, formatUnknownString,
} from '../../format/formatObject.js';
import { HoundError, ERROR_CODES } from '../../config/errors.js';
import { type DogLogsRow } from '../../types/rows/DogLogsRow.js';
import { type StringKeyDict } from '../../types/StringKeyDict.js';
import { getLogForLogUUID } from '../../../controllers/get/logs/getLogs.js';

async function validateAndAttachLog(req: express.Request, res: express.Response, next: express.NextFunction): Promise<void> {
  try {
    // Confirm that databaseConnection and validatedIds are defined and non-null first.
    // Before diving into any specifics of this function, we want to confirm the very basics 1. connection to database 2. permissions to do functionality
    const { databaseConnection } = res.locals.hound;
    const { authDogs } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', validateAndAttachLog, ERROR_CODES.VALUE.MISSING);
    }
    if (authDogs === undefined || authDogs === null) {
      throw new HoundError('authDogs missing', validateAndAttachLog, ERROR_CODES.VALUE.MISSING);
    }

    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const unknownArray = formatArray(req.body['dogLogs'] ?? [req.body]);

    if (unknownArray === undefined || unknownArray === null) {
      return next();
    }
    const masterUnvalidatedDict = unknownArray.map((item) => formatDict(item)).filter((item) => item !== undefined && item !== null);

    // 1:1 arrays of unauthLogsDict and getLogForLogUUID promise.
    const logPromises: Promise<DogLogsRow | undefined>[] = [];
    const unvalidatedLogDictsForPromises: StringKeyDict[] = [];

    // query for all logs provided
    masterUnvalidatedDict.forEach((unauthNewLogDict) => {
      const logUUID = formatUnknownString(unauthNewLogDict['logUUID']);

      if (logUUID === undefined || logUUID == null) {
        // If logUUID is missing, the log body wasn't provided
        res.locals.hound.unauthenticated.unauthLogsDict.push(unauthNewLogDict);
        return;
      }

      logPromises.push(getLogForLogUUID(databaseConnection, logUUID, true));
      unvalidatedLogDictsForPromises.push(unauthNewLogDict);
    });

    const queriedLogs = await Promise.all(logPromises);

    queriedLogs.forEach((queriedLog, index) => {
      const unvalidatedLogDictForQueriedLog = unvalidatedLogDictsForPromises[index];

      if (queriedLog === undefined || queriedLog === null) {
        // If queriedLog doesn't exist, then a log corresponding to that logUUID doesn't exist yet.
        res.locals.hound.unauthenticated.unauthLogsDict.push(unvalidatedLogDictForQueriedLog);
        return;
      }

      if (authDogs.findIndex((authDog) => authDog.authDog.dogUUID === queriedLog.dogUUID) === -1) {
        throw new HoundError('Log has invalid permissions', validateAndAttachLog, ERROR_CODES.PERMISSION.NO.LOG);
      }

      if (queriedLog.logIsDeleted === 1) {
        throw new HoundError('Log has been deleted', validateAndAttachLog, ERROR_CODES.FAMILY.DELETED.LOG);
      }

      // logUUID has been validated. Save it to authenticated
      res.locals.hound.authenticated.authLogs.push(
        {
          authLog: queriedLog,
          unauthNewLogDict: unvalidatedLogDictForQueriedLog,
        },
      );
    });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }

  return next();
}

export {
  validateAndAttachLog,
};
