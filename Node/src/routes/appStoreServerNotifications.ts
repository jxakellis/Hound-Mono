import express from 'express';

import {
  createAppStoreServerNotification,
} from '../controllers/routes/appStoreServerNotifications.js';

const appStoreServerNotificationsRouter = express.Router({ mergeParams: true });

appStoreServerNotificationsRouter.post(['/'], createAppStoreServerNotification);

export { appStoreServerNotificationsRouter };
