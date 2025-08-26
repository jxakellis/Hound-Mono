import express from 'express';

import {
  getLogs, createLog, updateLog, deleteLog,
} from '../../../../../controllers/routes/app/user/family/dogs/logs.js';
import { validateAndAttachLog } from '../../../../../main/tools/validate/validateLog.js';

const logsRouter = express.Router({ mergeParams: true });

logsRouter.use(['/'], validateAndAttachLog);

logsRouter.get(['/'], getLogs);
logsRouter.patch(['/'], getLogs);

// we dont skip validation here, it can handle not yet created logs and MUST check perms for them
logsRouter.post(['/'], createLog);

logsRouter.put(['/'], updateLog);

logsRouter.delete(['/'], deleteLog);

export { logsRouter };
