import express from 'express';

import { validateAppVersion } from '../../main/tools/validate/validateAppVersion.js';
import { authRouter } from './auth/auth.js';
import { userRouter } from './user/user.js';
import { globalTypesRouter } from './user/globalTypes.js';

const appRouter = express.Router({ mergeParams: true });

// Make sure the user is on an updated version
appRouter.use(['/'], validateAppVersion);

appRouter.use(['/globalTypes'], globalTypesRouter);
appRouter.use(['/auth'], authRouter);
appRouter.use(['/user'], userRouter);

export { appRouter };
