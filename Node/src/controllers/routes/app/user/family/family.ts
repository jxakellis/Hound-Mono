import express from 'express';

import { addFamilyMember } from '../../../../../controllers/update/family/updateFamily.js';
import { getAllFamilyInformationForFamilyId } from '../../../../get/family/getFamily.js';

import { createFamilyForUserId } from '../../../../create/family/createFamily.js';

import { deleteOrLeaveFamily, kickFamilyMember } from '../../../../delete/family/deleteFamily.js';
import { ERROR_CODES, HoundError } from '../../../../../main/config/errors.js';

import { formatUnknownString } from '../../../../../main/format/formatObject.js';

async function getFamily(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authFamilyId } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', getFamily, ERROR_CODES.VALUE.MISSING);
    }
    if (authFamilyId === undefined || authFamilyId === null) {
      throw new HoundError('Family not found or permission denied', getFamily, ERROR_CODES.PERMISSION.NO.FAMILY);
    }

    const { authFamilyActiveSubscription } = res.locals.hound.authenticated;
    if (authFamilyActiveSubscription === undefined || authFamilyActiveSubscription === null) {
      throw new HoundError('authFamilyActiveSubscription missing', getFamily, ERROR_CODES.VALUE.MISSING);
    }

    const result = await getAllFamilyInformationForFamilyId(databaseConnection, authFamilyId, authFamilyActiveSubscription);

    if (result === undefined || result === null) {
      throw new HoundError('result missing', getFamily, ERROR_CODES.VALUE.MISSING);
    }

    return res.locals.hound.sendSuccessResponse({ legacy: { result }, data: { row: result } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function createFamily(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authUserId } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', createFamily, ERROR_CODES.VALUE.MISSING);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', createFamily, ERROR_CODES.PERMISSION.NO.USER);
    }

    const familyId = await createFamilyForUserId(databaseConnection, authUserId);

    return res.locals.hound.sendSuccessResponse({ legacy: { result: familyId }, data: { id: familyId } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function updateFamily(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authUserId } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', updateFamily, ERROR_CODES.VALUE.MISSING);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', updateFamily, ERROR_CODES.PERMISSION.NO.USER);
    }

    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const familyCode = formatUnknownString(req.body['familyCode']);
    if (familyCode === undefined || familyCode === null) {
      throw new HoundError('familyCode missing', updateFamily, ERROR_CODES.VALUE.MISSING);
    }

    await addFamilyMember(databaseConnection, authUserId, familyCode);
    return res.locals.hound.sendSuccessResponse({ legacy: { result: '' }, data: { } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function deleteFamily(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authUserId, authFamilyId } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', deleteFamily, ERROR_CODES.VALUE.MISSING);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', deleteFamily, ERROR_CODES.PERMISSION.NO.USER);
    }
    if (authFamilyId === undefined || authFamilyId === null) {
      throw new HoundError('Family not found or permission denied', deleteFamily, ERROR_CODES.PERMISSION.NO.FAMILY);
    }

    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const familyKickUserId = formatUnknownString(req.body['familyKickUserId']);
    const { authFamilyActiveSubscription } = res.locals.hound.authenticated;
    if (authFamilyActiveSubscription === undefined || authFamilyActiveSubscription === null) {
      throw new HoundError('authFamilyActiveSubscription missing', deleteFamily, ERROR_CODES.VALUE.MISSING);
    }

    if (familyKickUserId !== undefined && familyKickUserId !== null) {
      await kickFamilyMember(databaseConnection, authUserId, authFamilyId, familyKickUserId);
    }
    else {
      await deleteOrLeaveFamily(databaseConnection, authUserId, authFamilyId, authFamilyActiveSubscription);
    }

    return res.locals.hound.sendSuccessResponse({ legacy: { result: '' }, data: { } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

export {
  getFamily, createFamily, updateFamily, deleteFamily,
};
