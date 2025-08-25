import express from 'express';

import { ERROR_CODES, HoundError } from '../../../../main/config/errors.js';
import { createTerminateNotification } from '../../../../main/tools/notifications/alert/createTerminateNotification.js';

async function createTerminateAlert(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { authUserId } = res.locals.hound.authenticated;
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', createTerminateAlert, ERROR_CODES.PERMISSION.NO.USER);
    }

    createTerminateNotification(authUserId);

    return res.locals.hound.sendSuccessResponse({ legacy: { result: '' }, data: { } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

export {
  createTerminateAlert,
};
