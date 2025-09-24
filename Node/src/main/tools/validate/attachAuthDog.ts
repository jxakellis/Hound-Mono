import express from 'express';

import { HoundError, ERROR_CODES } from '../../config/errors.js';
import { getDogForDogUUID } from '../../../controllers/get/dogs/getDogs.js';

import { type DogsRow } from '../../types/rows/DogsRow.js';
import { type StringKeyDict } from '../../types/StringKeyDict.js';

interface AttachAuthDogParams {
  res: express.Response;
  dogUUID: string | undefined;
  sourceFunction: { name: string };
  permissionErrorMessage: string;
  permissionErrorCode: { RAW: string };
}

async function attachAuthDogFromUUID({
  res,
  dogUUID,
  sourceFunction,
  permissionErrorMessage,
  permissionErrorCode,
}: AttachAuthDogParams): Promise<void> {
  const { databaseConnection } = res.locals.hound;
  const { authFamilyId, authDogs } = res.locals.hound.authenticated;

  if (databaseConnection === undefined || databaseConnection === null) {
    throw new HoundError('databaseConnection missing', sourceFunction, ERROR_CODES.VALUE.MISSING);
  }

  if (authFamilyId === undefined || authFamilyId === null) {
    throw new HoundError('Family not found or permission denied', sourceFunction, ERROR_CODES.PERMISSION.NO.FAMILY);
  }

  if (dogUUID === undefined || dogUUID === null) {
    throw new HoundError('dogUUID missing', sourceFunction, ERROR_CODES.VALUE.MISSING);
  }

  const existingAuthDog = authDogs.find((authDog) => authDog.authDog.dogUUID === dogUUID);
  if (existingAuthDog !== undefined && existingAuthDog !== null) {
    return;
  }

  const queriedDog = await getDogForDogUUID(databaseConnection, dogUUID, true, false, undefined);

  if (queriedDog === undefined || queriedDog === null) {
    throw new HoundError(permissionErrorMessage, sourceFunction, permissionErrorCode);
  }

  if (queriedDog.familyId !== authFamilyId) {
    throw new HoundError(permissionErrorMessage, sourceFunction, permissionErrorCode);
  }

  if (queriedDog.dogIsDeleted === 1) {
    throw new HoundError('Dog has been deleted', sourceFunction, ERROR_CODES.FAMILY.DELETED.DOG);
  }

  const authDogToAttach: { authDog: DogsRow, unauthNewDogDict: StringKeyDict | undefined } = {
    authDog: queriedDog,
    unauthNewDogDict: undefined,
  };
  authDogs.push(authDogToAttach);
}

export { attachAuthDogFromUUID };
