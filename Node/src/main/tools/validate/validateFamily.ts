import express from 'express';
import { addFamilyIdToLogRequest } from '../../logging/logRequest.js';
import { databaseQuery } from '../../database/databaseQuery.js';
import {
  formatNumber,
} from '../../format/formatObject.js';
import { HoundError, ERROR_CODES } from '../../config/errors.js';
import { type FamilyMembersRow, familyMembersColumns } from '../../types/rows/FamilyMembersRow.js';

async function validateAndAttachFamilyId(req: express.Request, res: express.Response, next: express.NextFunction): Promise<void> {
  try {
    // Confirm that databaseConnection and validatedIds are defined and non-null first.
    // Before diving into any specifics of this function, we want to confirm the very basics 1. connection to database 2. permissions to do functionality
    const { databaseConnection } = res.locals.hound;
    const { authUserId } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', validateAndAttachFamilyId, ERROR_CODES.VALUE.MISSING);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('No user found or invalid permissions', validateAndAttachFamilyId, ERROR_CODES.PERMISSION.NO.USER);
    }

    // queries the database to find familyIds associated with the userId
    const result = await databaseQuery<FamilyMembersRow[]>(
      databaseConnection,
      `SELECT ${familyMembersColumns}
              FROM familyMembers fm
              WHERE userId = ?
              LIMIT 1`,
      [authUserId],
    );

    const familyId = result.safeIndex(0)?.familyId;

    if (familyId === undefined || familyId === null) {
      // familyId does not exist in the table
      return next();
    }

    res.locals.hound.authenticated.authFamilyId = familyId;
    const requestId = formatNumber(res.locals.hound.requestId);
    if (requestId !== undefined && requestId !== null) {
      addFamilyIdToLogRequest(requestId, familyId);
    }
  }
  catch (error) {
    // couldn't query database to find familyId
    return res.locals.hound.sendFailureResponse(error);
  }

  return next();
}

export {
  validateAndAttachFamilyId,
};
