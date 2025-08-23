import express from 'express';

import {
  getFamily, createFamily, updateFamily, deleteFamily,
} from '../../../../controllers/routes/app/user/family/family.js';

import { validateAndAttachFamilyId } from '../../../../main/tools/validate/validateFamily.js';

import { attachActiveSubscription } from '../../../../main/tools/validate/attachActiveSubscription.js';
import { dogsRouter } from './dogs/dogs.js';
import { transactionsRouter } from './transactions.js';
import { surveyFeedbackRouter } from './surveyFeedback.js';

const familyRouter = express.Router({ mergeParams: true });

familyRouter.use(['/'], validateAndAttachFamilyId, attachActiveSubscription);

familyRouter.use(['/dogs'], dogsRouter);
familyRouter.use(['/subscriptions'], transactionsRouter);
familyRouter.use(['/transactions'], transactionsRouter);
familyRouter.use(['/surveyFeedback'], surveyFeedbackRouter);

familyRouter.get(['/'], getFamily);
familyRouter.patch(['/'], getFamily);

familyRouter.post(['/'], createFamily);

familyRouter.put(['/'], updateFamily);

familyRouter.delete(['/'], deleteFamily);

export { familyRouter };
