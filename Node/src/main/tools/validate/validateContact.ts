import express from 'express';
import { formatArray, formatDict, formatUnknownString } from '../../format/formatObject.js';
import { HoundError, ERROR_CODES } from '../../config/errors.js';
import { type DogContactsRow } from '../../types/rows/DogContactsRow.js';
import { type StringKeyDict } from '../../types/StringKeyDict.js';
import { getDogContactForUUID } from '../../../controllers/get/dogContacts/getDogContacts.js';
import { attachAuthDogFromUUID } from './attachAuthDog.js';

async function validateAndAttachContact(req: express.Request, res: express.Response, next: express.NextFunction): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authDogs } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', validateAndAttachContact, ERROR_CODES.VALUE.MISSING);
    }
    if (authDogs === undefined || authDogs === null) {
      throw new HoundError('authDogs missing', validateAndAttachContact, ERROR_CODES.VALUE.MISSING);
    }

    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const unknownArray = formatArray(req.body['dogContacts'] ?? [req.body]);
    if (unknownArray === undefined || unknownArray === null) {
      return next();
    }
    const masterUnvalidatedDict = unknownArray.map((item) => formatDict(item)).filter((item) => item !== undefined && item !== null);

    const contactPromises: Promise<DogContactsRow | undefined>[] = [];
    const unvalidatedContactDictsForPromises: StringKeyDict[] = [];

    masterUnvalidatedDict.forEach((unauthNewContactDict) => {
      const contactUUID = formatUnknownString(unauthNewContactDict['contactUUID']);
      if (contactUUID === undefined || contactUUID === null) {
        res.locals.hound.unauthenticated.unauthContactsDict.push(unauthNewContactDict);
        return;
      }
      contactPromises.push(getDogContactForUUID(databaseConnection, contactUUID, true));
      unvalidatedContactDictsForPromises.push(unauthNewContactDict);
    });

    const queriedContacts: (DogContactsRow | undefined)[] = await Promise.all(contactPromises);

    const contactProcessingPromises = queriedContacts.map(async (queriedContact, index): Promise<void> => {
      const unvalidatedContactDictForQueriedContact = unvalidatedContactDictsForPromises.safeIndex(index);

      if (unvalidatedContactDictForQueriedContact === undefined || unvalidatedContactDictForQueriedContact === null) {
        return;
      }

      if (queriedContact === undefined || queriedContact === null) {
        res.locals.hound.unauthenticated.unauthContactsDict.push(unvalidatedContactDictForQueriedContact);
        return;
      }

      await attachAuthDogFromUUID({
        res,
        dogUUID: queriedContact.dogUUID,
        sourceFunction: validateAndAttachContact,
        permissionErrorMessage: 'Contact has invalid permissions',
        permissionErrorCode: ERROR_CODES.PERMISSION.NO.DOG,
      });

      if (queriedContact.contactIsDeleted === 1) {
        throw new HoundError('Contact has been deleted', validateAndAttachContact, ERROR_CODES.FAMILY.DELETED.CONTACT);
      }

      res.locals.hound.authenticated.authContacts.push({
        authContact: queriedContact,
        unauthNewContactDict: unvalidatedContactDictForQueriedContact,
      });
    });

    await Promise.all(contactProcessingPromises);
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
  return next();
}

export { validateAndAttachContact };
