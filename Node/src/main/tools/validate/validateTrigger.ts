import express from 'express';
import {
  formatArray, formatDict, formatUnknownString,
} from '../../format/formatObject.js';
import { HoundError, ERROR_CODES } from '../../config/errors.js';
import { type StringKeyDict } from '../../types/StringKeyDict.js';
import { type DogTriggersRow } from '../../types/rows/DogTriggersRow.js';
import { getTriggerForTriggerUUID } from '../../../controllers/get/triggers/getTriggers.js';

async function validateAndAttachTrigger(req: express.Request, res: express.Response, next: express.NextFunction): Promise<void> {
  try {
    // Confirm that databaseConnection and validatedIds are defined and non-null first.
    // Before diving into any specifics of this function, we want to confirm the very basics 1. connection to database 2. permissions to do functionality
    const { databaseConnection } = res.locals.hound;
    const { authDogs } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', validateAndAttachTrigger, ERROR_CODES.VALUE.MISSING);
    }
    if (authDogs === undefined || authDogs === null) {
      throw new HoundError('authDogs missing', validateAndAttachTrigger, ERROR_CODES.VALUE.MISSING);
    }

    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const unknownArray = formatArray(req.body['dogTriggers'] ?? [req.body]);
    if (unknownArray === undefined || unknownArray === null) {
      return next();
    }
    const masterUnvalidatedDict = unknownArray.map((item) => formatDict(item)).filter((item) => item !== undefined && item !== null);

    // 1:1 arrays of unauthTriggersDict and getTriggerForTriggerUUID promise.
    const triggerPromises: Promise<DogTriggersRow | undefined>[] = [];
    const unvalidatedTriggerDictsForPromises: StringKeyDict[] = [];

    // query for all triggers provided
    masterUnvalidatedDict.forEach((unauthNewTriggerDict) => {
      const triggerUUID = formatUnknownString(unauthNewTriggerDict['triggerUUID']);

      if (triggerUUID === undefined || triggerUUID === null) {
        // If triggerUUID is missing, the trigger body wasn't provided
        res.locals.hound.unauthenticated.unauthTriggersDict.push(unauthNewTriggerDict);
        return;
      }

      triggerPromises.push(getTriggerForTriggerUUID(databaseConnection, triggerUUID, true));
      unvalidatedTriggerDictsForPromises.push(unauthNewTriggerDict);
    });

    const queriedTriggers = await Promise.all(triggerPromises);

    queriedTriggers.forEach((queriedTrigger, index) => {
      const unvalidatedTriggerDictForQueriedTrigger = unvalidatedTriggerDictsForPromises[index];

      if (queriedTrigger === undefined || queriedTrigger === null) {
        // If queriedTrigger doesn't exist, then a trigger corresponding to that triggerUUID doesn't exist yet.
        res.locals.hound.unauthenticated.unauthTriggersDict.push(unvalidatedTriggerDictForQueriedTrigger);
        return;
      }

      if (authDogs.findIndex((authDog) => authDog.authDog.dogUUID === queriedTrigger.dogUUID) <= -1) {
        throw new HoundError(
          'Trigger has invalid permissions',
          validateAndAttachTrigger,
          ERROR_CODES.PERMISSION.NO.TRIGGER,
          undefined,
          `
          index ${index};
          authDogs.length ${authDogs.length}; masterUnvalidatedTriggersDict.length ${masterUnvalidatedDict.length};
          triggerPromises.length ${triggerPromises.length}; unvalidatedTriggerDictsForPromises.length ${unvalidatedTriggerDictsForPromises};
          unvalidatedTriggerDictForQueriedTrigger.triggerUUID ${unvalidatedTriggerDictForQueriedTrigger['triggerUUID']};
          queriedTrigger.triggerId ${queriedTrigger.triggerId}; queriedTrigger.triggerUUID ${queriedTrigger.triggerUUID}; queriedTrigger.dogUUID ${queriedTrigger.dogUUID}
          `,
        );
      }

      if (queriedTrigger.triggerIsDeleted === 1) {
        // the trigger has been found but its been deleted
        throw new HoundError('Trigger has been deleted', validateAndAttachTrigger, ERROR_CODES.FAMILY.DELETED.TRIGGER);
      }

      // triggerUUID has been validated. Save it to authenticated
      res.locals.hound.authenticated.authTriggers.push(
        {
          authTrigger: queriedTrigger,
          unauthNewTriggerDict: unvalidatedTriggerDictForQueriedTrigger,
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
  validateAndAttachTrigger,
};
