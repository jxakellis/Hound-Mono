import express from 'express';

import {
  getUser, createUser, updateUser, updateUserProfile, deleteUser,
} from '../../../controllers/routes/app/user/user.js';

import { validateAndAttachUserId } from '../../../main/tools/validate/validateUser.js';

// Route for an alert to send to the suer
import { alertRouter } from './alert.js';

// Route for family (or nested) related things
import { familyRouter } from './family/family.js';

const userRouter = express.Router({ mergeParams: true });

// no userId exists so we skip that validation part
userRouter.post(['/'], createUser);

userRouter.use(['/'], validateAndAttachUserId);

userRouter.use(['/alert'], alertRouter);

userRouter.use(['/family'], familyRouter);

userRouter.get(['/'], getUser);
userRouter.patch(['/'], getUser);

userRouter.put(['/'], updateUser);
userRouter.put(['/profile'], updateUserProfile);

userRouter.delete(['/'], deleteUser);

export { userRouter };
