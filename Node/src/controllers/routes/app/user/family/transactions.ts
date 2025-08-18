import express from 'express';
import { getAllTransactions, getActiveTransaction } from '../../../../get/getTransactions.js';

import { createTransactionForAppStoreReceiptURL } from '../../../../create/createTransactions.js';
import { ERROR_CODES, HoundError } from '../../../../../main/config/errors.js';

import { formatUnknownString } from '../../../../../main/format/formatObject.js';

async function getTransactions(req: express.Request, res: express.Response): Promise<void> {
  try {
    // Confirm that databaseConnection and validatedIds are defined and non-null first.
    // Before diving into any specifics of this function, we want to confirm the very basics 1. connection to database 2. permissions to do functionality
    const { databaseConnection } = res.locals.hound;
    const { authUserId } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', getTransactions, ERROR_CODES.VALUE.MISSING);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', getTransactions, ERROR_CODES.PERMISSION.NO.USER);
    }

    const result = await getAllTransactions(databaseConnection, authUserId);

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
    const { authUserId } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', createTransactions, ERROR_CODES.VALUE.MISSING);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', createTransactions, ERROR_CODES.PERMISSION.NO.USER);
    }

    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const appStoreReceiptURL = formatUnknownString(req.body['appStoreReceiptURL']);
    if (appStoreReceiptURL === undefined || appStoreReceiptURL === null) {
      throw new HoundError('appStoreReceiptURL missing', createTransactions, ERROR_CODES.VALUE.MISSING);
    }

    await createTransactionForAppStoreReceiptURL(databaseConnection, authUserId, appStoreReceiptURL);

    // After we have updated the stored transactions, we want to return the new active subscription to the user.
    const result = await getActiveTransaction(databaseConnection, authUserId);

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
