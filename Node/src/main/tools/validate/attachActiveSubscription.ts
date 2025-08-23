import express from 'express';
import { ERROR_CODES, HoundError } from '../../config/errors.js';
import { getActiveTransactionForFamilyId } from '../../../controllers/get/transactions/getTransactions.js';

/**
 * Checks the family's subscription
 * Uses getActiveTransaction to either get the family's paid subscription or the default free subscription
 * Attached the information to the req (under res.locals.hound.familyActiveSubscription.xxx)
 */
async function attachActiveSubscription(req: express.Request, res: express.Response, next: express.NextFunction): Promise<void> {
  try {
    
    const { databaseConnection } = res.locals.hound;
    const { authFamilyId } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', attachActiveSubscription, ERROR_CODES.VALUE.MISSING);
    }
    if (authFamilyId === undefined || authFamilyId === null) {
      throw new HoundError('Family not found or permission denied', attachActiveSubscription, ERROR_CODES.PERMISSION.NO.FAMILY);
    }

    const familyActiveSubscription = await getActiveTransactionForFamilyId(databaseConnection, authFamilyId);

    res.locals.hound.authenticated.authFamilyActiveSubscription = familyActiveSubscription;
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }

  return next();
}

export { attachActiveSubscription };
