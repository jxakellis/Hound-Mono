import express from 'express';
import { getDogContactForUUID, getAllContactsForDogUUID, getDogContactsForUUIDs } from '../../../../../get/dogContacts/getDogContacts.js';
import { createDogContact } from '../../../../../create/dogContacts/createDogContacts.js';
import { markDogContactDeletedForUUID, markDogContactsDeletedForUUIDs } from '../../../../../delete/dogContacts/deleteDogContacts.js';
import { ERROR_CODES, HoundError } from '../../../../../../main/config/errors.js';
import { LENGTH } from '../../../../../../main/config/constants.js';
import { formatDate, formatNumber, formatUnknownString } from '../../../../../../main/format/formatObject.js';
import type { NotYetCreatedDogContactsRow, NotYetUpdatedDogContactsRow } from '../../../../../../main/types/rows/DogContactsRow.js';
import { updateDogContact } from '../../../../../update/dogContacts/updateDogContacts.js';
import { validateMutationCount } from '../../../../../../main/tools/validate/validateMutationCount.js';

async function getContacts(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authDogs, authContacts } = res.locals.hound.authenticated;
    const authDog = authDogs.safeIndex(0);
    const authContact = authContacts.safeIndex(0);
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', getContacts, ERROR_CODES.VALUE.MISSING);
    }
    if (authDog === undefined || authDog === null) {
      throw new HoundError('authDog missing', getContacts, ERROR_CODES.VALUE.MISSING);
    }

    if (authContact !== undefined && authContact !== null) {
      const contact = await getDogContactForUUID(databaseConnection, authContact.authContact.contactUUID, true);
      if (contact === undefined || contact === null) {
        throw new HoundError('getDogContactForUUID contact missing', getContacts, ERROR_CODES.VALUE.MISSING);
      }
      return res.locals.hound.sendSuccessResponse({ data: { row: contact } });
    }

    const previousDogManagerSynchronization = formatDate(
      req.query['previousDogManagerSynchronization']
        ?? req.query['userConfigurationPreviousDogManagerSynchronization'],
    );

    const contacts = await getAllContactsForDogUUID(
      databaseConnection,
      authDog.authDog.dogUUID,
      true,
      previousDogManagerSynchronization,
    );
    return res.locals.hound.sendSuccessResponse({ data: { rows: contacts } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function createContact(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authFamilyId, authUserId, authDogs } = res.locals.hound.authenticated;
    const authDog = authDogs.safeIndex(0);
    const { unauthContactsDict } = res.locals.hound.unauthenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', createContact, ERROR_CODES.VALUE.MISSING);
    }
    if (authFamilyId === undefined || authFamilyId === null) {
      throw new HoundError('Family not found or permission denied', createContact, ERROR_CODES.PERMISSION.NO.FAMILY);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', createContact, ERROR_CODES.PERMISSION.NO.USER);
    }
    if (authDog === undefined || authDog === null) {
      throw new HoundError('authDog missing', createContact, ERROR_CODES.VALUE.MISSING);
    }
    if (unauthContactsDict === undefined || unauthContactsDict === null || unauthContactsDict.length === 0) {
      throw new HoundError('unauthContactsDict missing', createContact, ERROR_CODES.VALUE.MISSING);
    }
    validateMutationCount(unauthContactsDict.length, createContact);

    const toCreateContacts: NotYetCreatedDogContactsRow[] = [];
    unauthContactsDict.forEach((unauthContactDict) => {
      const contactUUID = formatUnknownString(unauthContactDict['contactUUID'], LENGTH.DOG_CONTACT.UUID);
      const contactTypeId = formatNumber(unauthContactDict['contactTypeId']);
      const contactName = formatUnknownString(unauthContactDict['contactName']);
      const contactPolicyNumber = formatUnknownString(unauthContactDict['contactPolicyNumber']);
      const contactAddress1 = formatUnknownString(unauthContactDict['contactAddress1']);
      const contactAddress2 = formatUnknownString(unauthContactDict['contactAddress2']);
      const contactCity = formatUnknownString(unauthContactDict['contactCity']);
      const contactState = formatUnknownString(unauthContactDict['contactState']);
      const contactZip = formatUnknownString(unauthContactDict['contactZip']);
      const contactPhone = formatUnknownString(unauthContactDict['contactPhone']);
      const contactEmail = formatUnknownString(unauthContactDict['contactEmail']);
      const contactWebsite = formatUnknownString(unauthContactDict['contactWebsite']);
      const contactNotes = formatUnknownString(unauthContactDict['contactNotes']);
      if (contactUUID === undefined || contactUUID === null) {
        throw new HoundError('contactUUID missing', createContact, ERROR_CODES.VALUE.MISSING);
      }
      if (contactTypeId === undefined || contactTypeId === null) {
        throw new HoundError('contactTypeId missing', createContact, ERROR_CODES.VALUE.MISSING);
      }
      if (contactName === undefined || contactName === null) {
        throw new HoundError('contactName missing', createContact, ERROR_CODES.VALUE.MISSING);
      }
      toCreateContacts.push({
        dogUUID: authDog.authDog.dogUUID,
        contactUUID,
        contactTypeId,
        contactName,
        contactPolicyNumber,
        contactAddress1,
        contactAddress2,
        contactCity,
        contactState,
        contactZip,
        contactPhone,
        contactEmail,
        contactWebsite,
        contactNotes,
        contactCreatedBy: authUserId,
      });
    });

    const creationPromises = toCreateContacts.map((contact) => createDogContact(databaseConnection, authUserId, contact));
    await Promise.all(creationPromises);

    const contactUUIDs = toCreateContacts.map((c) => c.contactUUID);
    const results = await getDogContactsForUUIDs(databaseConnection, contactUUIDs, false);
    return res.locals.hound.sendSuccessResponse({ data: { rows: results } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function updateContact(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authContacts, authUserId } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', updateContact, ERROR_CODES.VALUE.MISSING);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', updateContact, ERROR_CODES.PERMISSION.NO.USER);
    }
    if (authContacts === undefined || authContacts === null || authContacts.length === 0) {
      throw new HoundError('authContact missing', updateContact, ERROR_CODES.VALUE.MISSING);
    }
    validateMutationCount(authContacts.length, updateContact);

    const toUpdateContacts: NotYetUpdatedDogContactsRow[] = [];
    authContacts.forEach((authContact) => {
      const contactTypeId = formatNumber(authContact.unauthNewContactDict?.['contactTypeId']);
      const contactName = formatUnknownString(authContact.unauthNewContactDict?.['contactName']);
      const contactPolicyNumber = formatUnknownString(authContact.unauthNewContactDict?.['contactPolicyNumber']);
      const contactAddress1 = formatUnknownString(authContact.unauthNewContactDict?.['contactAddress1']);
      const contactAddress2 = formatUnknownString(authContact.unauthNewContactDict?.['contactAddress2']);
      const contactCity = formatUnknownString(authContact.unauthNewContactDict?.['contactCity']);
      const contactState = formatUnknownString(authContact.unauthNewContactDict?.['contactState']);
      const contactZip = formatUnknownString(authContact.unauthNewContactDict?.['contactZip']);
      const contactPhone = formatUnknownString(authContact.unauthNewContactDict?.['contactPhone']);
      const contactEmail = formatUnknownString(authContact.unauthNewContactDict?.['contactEmail']);
      const contactWebsite = formatUnknownString(authContact.unauthNewContactDict?.['contactWebsite']);
      const contactNotes = formatUnknownString(authContact.unauthNewContactDict?.['contactNotes']);
      if (contactTypeId === undefined || contactTypeId === null) {
        throw new HoundError('contactTypeId missing', updateContact, ERROR_CODES.VALUE.MISSING);
      }
      if (contactName === undefined || contactName === null) {
        throw new HoundError('contactName missing', updateContact, ERROR_CODES.VALUE.MISSING);
      }
      toUpdateContacts.push({
        contactId: authContact.authContact.contactId,
        contactUUID: authContact.authContact.contactUUID,
        dogUUID: authContact.authContact.dogUUID,
        contactTypeId,
        contactName,
        contactPolicyNumber,
        contactAddress1,
        contactAddress2,
        contactCity,
        contactState,
        contactZip,
        contactPhone,
        contactEmail,
        contactWebsite,
        contactNotes,
        contactLastModifiedBy: authUserId,
      });
    });

    const updatePromises = toUpdateContacts.map((contact) => updateDogContact(databaseConnection, authUserId, contact));
    await Promise.all(updatePromises);

    const contactUUIDs = toUpdateContacts.map((c) => c.contactUUID);
    const results = await getDogContactsForUUIDs(databaseConnection, contactUUIDs, false);
    return res.locals.hound.sendSuccessResponse({ data: { rows: results } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function deleteContact(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authContacts, authUserId } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', deleteContact, ERROR_CODES.VALUE.MISSING);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', deleteContact, ERROR_CODES.PERMISSION.NO.USER);
    }
    if (authContacts === undefined || authContacts === null || authContacts.length === 0) {
      throw new HoundError('authContact missing', deleteContact, ERROR_CODES.VALUE.MISSING);
    }
    validateMutationCount(authContacts.length, deleteContact);

    if (authContacts.length === 1) {
      await markDogContactDeletedForUUID(databaseConnection, authContacts[0].authContact.contactUUID, authUserId);
      return res.locals.hound.sendSuccessResponse({ data: { } });
    }

    const contactUUIDs = authContacts.map((c) => c.authContact.contactUUID);
    await markDogContactsDeletedForUUIDs(databaseConnection, contactUUIDs, authUserId);
    return res.locals.hound.sendSuccessResponse({ data: { } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

export {
  getContacts, createContact, updateContact, deleteContact,
};
