import express from 'express';

import {
  getReminders, createReminder, updateReminder, deleteReminder,
} from '../../../../../controllers/routes/app/user/family/dogs/reminders.js';
import { validateAndAttachReminder } from '../../../../../main/tools/validate/validateReminder.js';

const remindersRouter = express.Router({ mergeParams: true });

remindersRouter.use(['/'], validateAndAttachReminder);

remindersRouter.get(['/'], getReminders);
remindersRouter.patch(['/'], getReminders);

remindersRouter.post(['/'], createReminder);

remindersRouter.put(['/'], updateReminder);

remindersRouter.delete(['/'], deleteReminder);

export { remindersRouter };
