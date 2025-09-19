import express from 'express';

import { SERVER } from '../../../main/config/constants.js';

function getLatestVersion(req: express.Request, res: express.Response): Promise<void> {
  try {
    return res.locals.hound.sendSuccessResponse({
      data: {
        latestAppVersion: SERVER.LATEST_APP_VERSION,
        oldestCompatibleAppVersionWithAPI: SERVER.OLDEST_COMPATIBLE_APP_VERSION_WITH_API,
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
