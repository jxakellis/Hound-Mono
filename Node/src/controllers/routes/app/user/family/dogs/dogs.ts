import express from 'express';

import { getDogForDogUUID, getAllDogsForFamilyId } from '../../../../../get/dogs/getDogs.js';

import { createDogForFamilyId } from '../../../../../create/dogs/createDogs.js';

import { updateSingleDog } from '../../../../../update/dogs/updateDogs.js';

import { markDogsDeletedForDogUUID } from '../../../../../delete/dogs/deleteDogs.js';
import { ERROR_CODES, HoundError } from '../../../../../../main/config/errors.js';
import { LENGTH } from '../../../../../../main/config/constants.js';
import {
  formatDateOnly,
  formatDate,
  formatUnknownString,
  formatNumber,
} from '../../../../../../main/format/formatObject.js';
import {
  scheduleDogBirthdayNotificationsForDog,
} from '../../../../../../main/tools/notifications/scheduled/birthday/scheduleDogBirthdayNotifications.js';
import {
  cancelDogBirthdayNotificationsForDog,
} from '../../../../../../main/tools/notifications/scheduled/birthday/cancelDogBirthdayNotifications.js';

async function getDogs(req: express.Request, res: express.Response): Promise<void> {
  try {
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

      return res.locals.hound.sendSuccessResponse({ data: { row: possiblyDeletedDog } });
    }

    const possiblyDeletedDogs = await getAllDogsForFamilyId(
      databaseConnection,
      authFamilyId,
      true,
      true,
      previousDogManagerSynchronization,
    );

    return res.locals.hound.sendSuccessResponse({ data: { rows: possiblyDeletedDogs } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function createDog(req: express.Request, res: express.Response): Promise<void> {
  try {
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
    const dogBirthday = formatDateOnly(unauthNewDogDict?.['dogBirthday']);
    const dogSex = formatUnknownString(unauthNewDogDict?.['dogSex']);
    const dogMicrochip = formatUnknownString(unauthNewDogDict?.['dogMicrochip']);
    const dogLicenseNumber = formatUnknownString(unauthNewDogDict?.['dogLicenseNumber']);
    const dogRabiesVaccineNumber = formatUnknownString(unauthNewDogDict?.['dogRabiesVaccineNumber']);
    const dogIsSpayedOrNeutered = formatNumber(unauthNewDogDict?.['dogIsSpayedOrNeutered']) ?? 0;
    const dogBreed = formatUnknownString(unauthNewDogDict?.['dogBreed']);
    const dogNotes = formatUnknownString(unauthNewDogDict?.['dogNotes']);
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', createDog, ERROR_CODES.PERMISSION.NO.USER);
    }
    if (dogUUID === undefined || dogUUID === null) {
      throw new HoundError('dogUUID missing', createDog, ERROR_CODES.VALUE.MISSING);
    }
    if (dogName === undefined || dogName === null) {
      throw new HoundError('dogName missing', createDog, ERROR_CODES.VALUE.MISSING);
    }

    await createDogForFamilyId(databaseConnection, {
      familyId: authFamilyId,
      dogUUID,
      dogName,
      dogBirthday,
      dogSex,
      dogMicrochip,
      dogLicenseNumber,
      dogRabiesVaccineNumber,
      dogIsSpayedOrNeutered,
      dogBreed,
      dogNotes,
      dogCreatedBy: authUserId,
    });

    const result = await getDogForDogUUID(databaseConnection, dogUUID, false, false);

    scheduleDogBirthdayNotificationsForDog(authFamilyId, dogUUID);

    return res.locals.hound.sendSuccessResponse({ data: { row: result } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function updateDog(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authFamilyId, authDogs, authUserId } = res.locals.hound.authenticated;
    const authDog = authDogs.safeIndex(0);
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', updateDog, ERROR_CODES.VALUE.MISSING);
    }
    if (authFamilyId === undefined || authFamilyId === null) {
      throw new HoundError('Family not found or permission denied', updateDog, ERROR_CODES.PERMISSION.NO.FAMILY);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', updateDog, ERROR_CODES.PERMISSION.NO.USER);
    }
    if (authDog === undefined || authDog === null) {
      throw new HoundError('authDog missing', updateDog, ERROR_CODES.VALUE.MISSING);
    }

    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const dogName = formatUnknownString(authDog.unauthNewDogDict?.['dogName']);
    const dogBirthday = formatDateOnly(authDog.unauthNewDogDict?.['dogBirthday']);
    const dogSex = formatUnknownString(authDog.unauthNewDogDict?.['dogSex']);
    const dogMicrochip = formatUnknownString(authDog.unauthNewDogDict?.['dogMicrochip']);
    const dogLicenseNumber = formatUnknownString(authDog.unauthNewDogDict?.['dogLicenseNumber']);
    const dogRabiesVaccineNumber = formatUnknownString(authDog.unauthNewDogDict?.['dogRabiesVaccineNumber']);
    const dogIsSpayedOrNeutered = formatNumber(authDog.unauthNewDogDict?.['dogIsSpayedOrNeutered']) ?? 0;
    const dogBreed = formatUnknownString(authDog.unauthNewDogDict?.['dogBreed']);
    const dogNotes = formatUnknownString(authDog.unauthNewDogDict?.['dogNotes']);

    if (dogName === undefined || dogName === null) {
      throw new HoundError('dogName missing', updateDog, ERROR_CODES.VALUE.MISSING);
    }

    await updateSingleDog(databaseConnection, authUserId, {
      familyId: authFamilyId,
      dogId: authDog.authDog.dogId,
      dogUUID: authDog.authDog.dogUUID,
      dogName,
      dogBirthday,
      dogSex,
      dogMicrochip,
      dogLicenseNumber,
      dogRabiesVaccineNumber,
      dogIsSpayedOrNeutered,
      dogBreed,
      dogNotes,
      dogLastModifiedBy: authUserId,
    });

    const result = await getDogForDogUUID(databaseConnection, authDog.authDog.dogUUID, false, false);

    scheduleDogBirthdayNotificationsForDog(authFamilyId, authDog.authDog.dogUUID);

    return res.locals.hound.sendSuccessResponse({ data: { row: result } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function deleteDog(req: express.Request, res: express.Response): Promise<void> {
  try {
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

    await markDogsDeletedForDogUUID(databaseConnection, authFamilyId, authDog.authDog.dogUUID, authUserId);

    cancelDogBirthdayNotificationsForDog(authFamilyId, authDog.authDog.dogUUID);

    return res.locals.hound.sendSuccessResponse({ data: { } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

export {
  getDogs, createDog, updateDog, deleteDog,
};
