import express from 'express';
import { getDatabaseStatusForWatchdog } from '../get/getWatchdog.js';

import { ERROR_CODES, HoundError } from '../../main/config/errors.js';

async function getWatchdog(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;

    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', getWatchdog, ERROR_CODES.VALUE.MISSING);
    }

    await getDatabaseStatusForWatchdog(databaseConnection);
    return res.locals.hound.sendSuccessResponse({ legacy: { result: '' }, data: { } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

export {
  getWatchdog,
};
