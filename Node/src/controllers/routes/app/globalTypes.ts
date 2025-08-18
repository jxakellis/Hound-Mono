import express from 'express';

import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import type { GlobalTypes } from '../../../main/types/GlobalTypes.js';
import { getAllLogActionTypes } from '../../get/types/getLogActionType.js';
import { getAllReminderActionTypes } from '../../get/types/getReminderActionType.js';
import { getAllMappingLogActionTypeReminderActionType } from '../../get/types/getMappingLogActionTypeReminderActionType.js';
import { getAllLogUnitTypes } from '../../../controllers/get/types/getLogUnitType.js';
import { getAllMappingLogActionTypeLogUnitType } from '../../../controllers/get/types/getMappingLogActionTypeLogUnitType.js';
import { getAllLogAttributeTypes } from '../../../controllers/get/types/getLogAttributeType.js';
import { getAllLogAttributeOptions } from '../../../controllers/get/types/getLogAttributeOption.js';
import { getAllMappingLogActionTypeLogAttributeType } from '../../../controllers/get/types/getMappingLogActionTypeLogAttributeType.js';

async function getGlobalTypes(req: express.Request, res: express.Response): Promise<void> {
  try {
    // Confirm that databaseConnection and validatedIds are defined and non-null first.
    // Before diving into any specifics of this function, we want to confirm the very basics 1. connection to database 2. permissions to do functionality
    const { databaseConnection } = res.locals.hound;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', getGlobalTypes, ERROR_CODES.VALUE.MISSING);
    }

    const [
      logActionType,
      reminderActionType,
      mappingLogActionTypeReminderActionType,
      logUnitType,
      mappingLogActionTypeLogUnitType,
      logAttributeType,
      logAttributeOption,
      mappingLogActionTypeLogAttributeType,
    ] = await Promise.all([
      getAllLogActionTypes(databaseConnection),
      getAllReminderActionTypes(databaseConnection),
      getAllMappingLogActionTypeReminderActionType(databaseConnection),
      getAllLogUnitTypes(databaseConnection),
      getAllMappingLogActionTypeLogUnitType(databaseConnection),
      getAllLogAttributeTypes(databaseConnection),
      getAllLogAttributeOptions(databaseConnection),
      getAllMappingLogActionTypeLogAttributeType(databaseConnection),
    ]);

    const result: GlobalTypes = {
      logActionType,
      reminderActionType,
      mappingLogActionTypeReminderActionType,
      logUnitType,
      mappingLogActionTypeLogUnitType,
      logAttributeType,
      logAttributeOption,
      mappingLogActionTypeLogAttributeType,
    };

    return res.locals.hound.sendSuccessResponse({ legacy: { result }, data: { rows: result } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

export {
  getGlobalTypes,
};
