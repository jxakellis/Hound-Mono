import express from 'express';
import { getActiveTransactionForFamilyId, getValidTransactionsForFamilyId } from '../../../../get/transactions/getTransactions.js';

import { upsertTransactionForAppStoreReceiptURL } from '../../../../create/transactions/createTransactions.js';
import { ERROR_CODES, HoundError } from '../../../../../main/config/errors.js';

import { formatUnknownString } from '../../../../../main/format/formatObject.js';

async function getTransactions(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authFamilyId } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', getTransactions, ERROR_CODES.VALUE.MISSING);
    }
    if (authFamilyId === undefined || authFamilyId === null) {
      throw new HoundError('Family not found or permission denied', getTransactions, ERROR_CODES.PERMISSION.NO.FAMILY);
    }

    const result = await getValidTransactionsForFamilyId(databaseConnection, authFamilyId);

    if (result === undefined || result === null) {
      throw new HoundError('result missing', getTransactions, ERROR_CODES.VALUE.MISSING);
    }

    return res.locals.hound.sendSuccessResponse({ legacy: { result }, data: { rows: result } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function createTransactions(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authUserId, authFamilyId } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', createTransactions, ERROR_CODES.VALUE.MISSING);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', createTransactions, ERROR_CODES.PERMISSION.NO.USER);
    }
    if (authFamilyId === undefined || authFamilyId === null) {
      throw new HoundError('Family not found or permission denied', createTransactions, ERROR_CODES.PERMISSION.NO.FAMILY);
    }

    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const appStoreReceiptURL = formatUnknownString(req.body['appStoreReceiptURL']);
    if (appStoreReceiptURL === undefined || appStoreReceiptURL === null) {
      throw new HoundError('appStoreReceiptURL missing', createTransactions, ERROR_CODES.VALUE.MISSING);
    }

    await upsertTransactionForAppStoreReceiptURL(databaseConnection, authUserId, appStoreReceiptURL);

    // After we have updated the stored transactions, we want to return the new active subscription to the user.
    const result = await getActiveTransactionForFamilyId(databaseConnection, authFamilyId);

    if (result === undefined || result === null) {
      throw new HoundError('result missing', createTransactions, ERROR_CODES.VALUE.MISSING);
    }

    return res.locals.hound.sendSuccessResponse({ legacy: { result }, data: { row: result } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

export {
  getTransactions, createTransactions,
};
