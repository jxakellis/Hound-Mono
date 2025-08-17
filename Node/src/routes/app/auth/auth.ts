import express from 'express';
import {
  postGoogle, postApple, postRefresh, postLogout, getUserId,
} from '../../../controllers/routes/app/auth.js';
import { validateAndAttachUserId } from '../../../main/tools/validate/validateUser.js';

const authRouter = express.Router({ mergeParams: true });

authRouter.post('/google', postGoogle);
authRouter.post('/apple', postApple);
authRouter.post('/refresh', postRefresh);

authRouter.post('/logout', validateAndAttachUserId, postLogout);

authRouter.get('/userId', validateAndAttachUserId, getUserId);
authRouter.patch('/userId', validateAndAttachUserId, getUserId);

export { authRouter };
