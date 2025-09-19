import express from 'express';

import { SERVER } from '../../../main/config/constants.js';

function getLatestVersion(req: express.Request, res: express.Response): Promise<void> {
  try {
    return res.locals.hound.sendSuccessResponse({
      data: {
        latestAppVersion: SERVER.LATEST_IOS_APP_VERSION,
        oldestCompatibleAPIVersion: SERVER.OLDEST_COMPATIBLE_IOS_APP_VERSION,
      },
    });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

export {
  getLatestVersion,
};
