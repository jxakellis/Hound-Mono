import express from 'express';
import { getLatestVersion } from '../../controllers/routes/app/latestVersion.js';

const latestVersionRouter = express.Router({ mergeParams: true });

latestVersionRouter.get(['/'], getLatestVersion);
latestVersionRouter.patch(['/'], getLatestVersion);

export { latestVersionRouter };
