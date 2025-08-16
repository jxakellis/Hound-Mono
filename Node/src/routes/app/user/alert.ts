import express from 'express';

import {
  createTerminateAlert,
} from '../../../controllers/routes/app/user/alert.js';

const alertRouter = express.Router({ mergeParams: true });

alertRouter.post(['/'], createTerminateAlert);

export { alertRouter };
