import express from 'express';

import { validateSubscription } from '../../../../../main/tools/validate/validateSubscription.js';

import {
  getDogs, createDog, updateDog, deleteDog,
} from '../../../../../controllers/routes/app/user/family/dogs/dogs.js';
import { validateAndAttachDog } from '../../../../../main/tools/validate/validateDog.js';

import { logsRouter } from './logs.js';
import { remindersRouter } from './reminders.js';
import { triggersRouter } from './triggers.js';
import { contactsRouter } from './contacts.js';

const dogsRouter = express.Router({ mergeParams: true });

dogsRouter.use(['/'], validateSubscription, validateAndAttachDog);

dogsRouter.use(['/dogLogs', '/logs'], logsRouter);
dogsRouter.use(['/dogReminders', '/reminders'], remindersRouter);
dogsRouter.use(['/dogTriggers', '/triggers'], triggersRouter);
dogsRouter.use(['/dogContacts', '/contacts'], contactsRouter);

dogsRouter.get(['/'], getDogs);
dogsRouter.patch(['/'], getDogs);

// we dont skip validation here, it can handle not yet created dogs and MUST check perms for them
dogsRouter.post(['/'], createDog);

dogsRouter.put(['/'], updateDog);

dogsRouter.delete(['/'], deleteDog);

export { dogsRouter };
