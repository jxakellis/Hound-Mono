import express from 'express';
import {
  formatArray, formatDict, formatUnknownString,
} from '../../format/formatObject.js';
import { HoundError, ERROR_CODES } from '../../config/errors.js';

import { type DogsRow } from '../../types/rows/DogsRow.js';
import { type StringKeyDict } from '../../types/StringKeyDict.js';
import { getDogForDogUUID } from '../../../controllers/get/dogs/getDogs.js';

async function validateAndAttachDog(req: express.Request, res: express.Response, next: express.NextFunction): Promise<void> {
  try {
    // Confirm that databaseConnection and validatedIds are defined and non-null first.
    // Before diving into any specifics of this function, we want to confirm the very basics 1. connection to database 2. permissions to do functionality
    const { databaseConnection } = res.locals.hound;
    const { authFamilyId } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', validateAndAttachDog, ERROR_CODES.VALUE.MISSING);
    }
    if (authFamilyId === undefined || authFamilyId === null) {
      throw new HoundError('No family found or invalid permissions', validateAndAttachDog, ERROR_CODES.PERMISSION.NO.FAMILY);
    }

    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const unknownArray = formatArray(req.body['dogs']
      // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
      ?? req.body['dogReminders']
      // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
      ?? req.body['dogLogs']
      // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
      ?? req.body['dogTriggers']
      ?? [req.body]);

    if (unknownArray === undefined || unknownArray === null) {
      // We have no dogUUIDs to validate
      return next();
    }
    const masterUnvalidatedDict = unknownArray.map((item) => formatDict(item)).filter((item) => item !== undefined && item !== null);

    // 1:1 arrays of unauthDogsDict and getDogForDogUUID promise.
    const dogPromises: Promise<DogsRow | undefined>[] = [];
    const unvalidatedDogDictsForPromises: StringKeyDict[] = [];

    // query for all dogs provided
    masterUnvalidatedDict.forEach((unauthNewDogDict) => {
      const dogUUID = formatUnknownString(unauthNewDogDict['dogUUID']);

      if (dogUUID === undefined || dogUUID === null) {
        // If dogUUID is missing, the dog body wasn't provided
        res.locals.hound.unauthenticated.unauthDogsDict.push(unauthNewDogDict);
        return;
      }

      // Add these objects to verify to an array. We resolve the promise and use unauthNewDogDict if the promise resolved to nothing.
      dogPromises.push(getDogForDogUUID(databaseConnection, dogUUID, true, false, undefined));
      unvalidatedDogDictsForPromises.push(unauthNewDogDict);
    });

    const queriedDogs = await Promise.all(dogPromises);

    queriedDogs.forEach((queriedDog, index) => {
      const unvalidatedDogDictForQueriedDog = unvalidatedDogDictsForPromises[index];

      if (queriedDog === undefined || queriedDog === null) {
        // If queriedDog doesn't exist, then a dog corresponding to that dogUUID doesn't exist yet.
        res.locals.hound.unauthenticated.unauthDogsDict.push(unvalidatedDogDictForQueriedDog);
        return;
      }

      if (authFamilyId !== queriedDog.familyId) {
        throw new HoundError(
          'Dog has invalid permissions',
          validateAndAttachDog,
          ERROR_CODES.PERMISSION.NO.DOG,
        );
      }

      if (queriedDog.dogIsDeleted === 1) {
        throw new HoundError('Dog has been deleted', validateAndAttachDog, ERROR_CODES.FAMILY.DELETED.DOG);
      }

      // dogUUID has been validated. Save it to authenticated
      res.locals.hound.authenticated.authDogs.push(
        {
          authDog: queriedDog,
          unauthNewDogDict: unvalidatedDogDictForQueriedDog,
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
  validateAndAttachDog,
};
