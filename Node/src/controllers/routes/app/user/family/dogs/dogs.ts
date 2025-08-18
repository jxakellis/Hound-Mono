import express from 'express';

import { getDogForDogUUID, getAllDogsForFamilyId } from '../../../../../get/dogs/getDogs.js';

import { createDogForFamilyId } from '../../../../../create/dogs/createDogs.js';

import { updateDogForDog } from '../../../../../update/dogs/updateDogs.js';

import { deleteDogForFamilyIdDogUUID } from '../../../../../delete/dogs/deleteDogs.js';
import { ERROR_CODES, HoundError } from '../../../../../../main/config/errors.js';
import { LENGTH } from '../../../../../../main/config/constants.js';
import { formatDate, formatUnknownString } from '../../../../../../main/format/formatObject.js';

async function getDogs(req: express.Request, res: express.Response): Promise<void> {
  try {
    // Confirm that databaseConnection and validatedIds are defined and non-null first.
    // Before diving into any specifics of this function, we want to confirm the very basics 1. connection to database 2. permissions to do functionality
    const { databaseConnection } = res.locals.hound;
    const { authUserId, authFamilyId } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', getDogs, ERROR_CODES.VALUE.MISSING);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', getDogs, ERROR_CODES.PERMISSION.NO.USER);
    }
    if (authFamilyId === undefined || authFamilyId === null) {
      throw new HoundError('Family not found or permission denied', getDogs, ERROR_CODES.PERMISSION.NO.FAMILY);
    }

    const previousDogManagerSynchronization = formatDate(req.query['previousDogManagerSynchronization'] ?? req.query['userConfigurationPreviousDogManagerSynchronization']);

    // See if the user wants a specific dog. If there is no specific dog, then they want them all
    const { authDogs } = res.locals.hound.authenticated;
    const authDog = authDogs.safeIndex(0);
    if (authDog !== undefined && authDog !== null) {
      const possiblyDeletedDog = await getDogForDogUUID(
        databaseConnection,
        authDog.authDog.dogUUID,
        true,
        true,
        previousDogManagerSynchronization,
      );

      if (possiblyDeletedDog === undefined || possiblyDeletedDog === null) {
        throw new HoundError('getDogForDogUUID possiblyDeletedDog missing', getDogs, ERROR_CODES.VALUE.MISSING);
      }

      return res.locals.hound.sendSuccessResponse({ legacy: { result: possiblyDeletedDog }, data: { row: possiblyDeletedDog } });
    }

    const possiblyDeletedDogs = await getAllDogsForFamilyId(
      databaseConnection,
      authFamilyId,
      true,
      true,
      previousDogManagerSynchronization,
    );

    return res.locals.hound.sendSuccessResponse({ legacy: { result: possiblyDeletedDogs }, data: { rows: possiblyDeletedDogs } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function createDog(req: express.Request, res: express.Response): Promise<void> {
  try {
    // Confirm that databaseConnection and validatedIds are defined and non-null first.
    // Before diving into any specifics of this function, we want to confirm the very basics 1. connection to database 2. permissions to do functionality
    const { databaseConnection } = res.locals.hound;
    const { authFamilyId, authUserId } = res.locals.hound.authenticated;
    const { unauthDogsDict } = res.locals.hound.unauthenticated;
    const unauthNewDogDict = unauthDogsDict.safeIndex(0);
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', createDog, ERROR_CODES.VALUE.MISSING);
    }
    if (authFamilyId === undefined || authFamilyId === null) {
      throw new HoundError('Family not found or permission denied', createDog, ERROR_CODES.PERMISSION.NO.FAMILY);
    }
    if (unauthNewDogDict === undefined || unauthNewDogDict === null) {
      throw new HoundError('unauthNewDogDict missing', createDog, ERROR_CODES.VALUE.MISSING);
    }

    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const dogUUID = formatUnknownString(unauthNewDogDict?.['dogUUID'], LENGTH.DOG.UUID);
    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const dogName = formatUnknownString(unauthNewDogDict?.['dogName']);
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', createDog, ERROR_CODES.PERMISSION.NO.USER);
    }
    if (dogUUID === undefined || dogUUID === null) {
      throw new HoundError('dogUUID missing', createDog, ERROR_CODES.VALUE.MISSING);
    }
    if (dogName === undefined || dogName === null) {
      throw new HoundError('dogName missing', createDog, ERROR_CODES.VALUE.MISSING);
    }

    const dogId = await createDogForFamilyId(databaseConnection, {
      familyId: authFamilyId,
      dogUUID,
      dogName,
      dogCreatedBy: authUserId,
    });

    // TODO return dog created
    return res.locals.hound.sendSuccessResponse({ legacy: { result: dogId }, data: { id: dogId } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function updateDog(req: express.Request, res: express.Response): Promise<void> {
  try {
    // Confirm that databaseConnection and validatedIds are defined and non-null first.
    // Before diving into any specifics of this function, we want to confirm the very basics 1. connection to database 2. permissions to do functionality
    const { databaseConnection } = res.locals.hound;
    const { authFamilyId, authDogs, authUserId } = res.locals.hound.authenticated;
    const authDog = authDogs.safeIndex(0);
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', updateDog, ERROR_CODES.VALUE.MISSING);
    }
    if (authFamilyId === undefined || authFamilyId === null) {
      throw new HoundError('Family not found or permission denied', updateDog, ERROR_CODES.PERMISSION.NO.FAMILY);
    }
    if (authDog === undefined || authDog === null) {
      throw new HoundError('authDog missing', updateDog, ERROR_CODES.VALUE.MISSING);
    }

    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const dogName = formatUnknownString(authDog.unauthNewDogDict?.['dogName']);
    if (dogName === undefined || dogName === null) {
      throw new HoundError('dogName missing', updateDog, ERROR_CODES.VALUE.MISSING);
    }

    await updateDogForDog(databaseConnection, {
      familyId: authFamilyId,
      dogId: authDog.authDog.dogId,
      dogUUID: authDog.authDog.dogUUID,
      dogName,
      dogLastModifiedBy: authUserId,
    });

    // TODO return dog updated
    return res.locals.hound.sendSuccessResponse({ legacy: { result: '' }, data: { } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function deleteDog(req: express.Request, res: express.Response): Promise<void> {
  try {
    // Confirm that databaseConnection and validatedIds are defined and non-null first.
    // Before diving into any specifics of this function, we want to confirm the very basics 1. connection to database 2. permissions to do functionality
    const { databaseConnection } = res.locals.hound;
    const { authFamilyId, authDogs, authUserId } = res.locals.hound.authenticated;
    const authDog = authDogs.safeIndex(0);
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', deleteDog, ERROR_CODES.VALUE.MISSING);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', deleteDog, ERROR_CODES.PERMISSION.NO.USER);
    }
    if (authFamilyId === undefined || authFamilyId === null) {
      throw new HoundError('Family not found or permission denied', deleteDog, ERROR_CODES.PERMISSION.NO.FAMILY);
    }
    if (authDog === undefined || authDog === null) {
      throw new HoundError('authDog missing', deleteDog, ERROR_CODES.VALUE.MISSING);
    }

    await deleteDogForFamilyIdDogUUID(databaseConnection, authFamilyId, authDog.authDog.dogUUID, authUserId);

    // TODO return dog deleted uuid
    return res.locals.hound.sendSuccessResponse({ legacy: { result: '' }, data: { } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

export {
  getDogs, createDog, updateDog, deleteDog,
};
