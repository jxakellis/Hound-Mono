import express from 'express';

import {
  getTriggers, createTrigger, updateTrigger, deleteTrigger,
} from '../../../../../controllers/routes/app/user/family/dogs/triggers.js';
import { validateAndAttachTrigger } from '../../../../../main/tools/validate/validateTrigger.js';

const triggersRouter = express.Router({ mergeParams: true });

triggersRouter.use(['/'], validateAndAttachTrigger);

triggersRouter.get(['/'], getTriggers);
triggersRouter.patch(['/'], getTriggers);

// we dont skip validation here, it can handle not yet created triggers and MUST check perms for them
triggersRouter.post(['/'], createTrigger);

triggersRouter.put(['/'], updateTrigger);

triggersRouter.delete(['/'], deleteTrigger);

export { triggersRouter };
