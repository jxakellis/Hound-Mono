import express from 'express';

import { LIMIT, LENGTH } from '../../../main/config/constants.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import type { GlobalTypes } from '../../../main/types/GlobalTypes.js';
import { getAllLogActionTypes } from '../../get/types/getLogActionType.js';
import { getAllReminderActionTypes } from '../../get/types/getReminderActionType.js';
import { getAllMappingLogActionTypeReminderActionType } from '../../get/types/getMappingLogActionTypeReminderActionType.js';
import { getAllLogUnitTypes } from '../../get/types/getLogUnitType.js';
import { getAllMappingLogActionTypeLogUnitType } from '../../get/types/getMappingLogActionTypeLogUnitType.js';
import { getAllLogAttributeTypes } from '../../get/types/getLogAttributeType.js';
import { getAllLogAttributeOptionTypes } from '../../get/types/getLogAttributeOptionType.js';
import { getAllMappingLogActionTypeLogAttributeType } from '../../get/types/getMappingLogActionTypeLogAttributeType.js';
import { getAllDogContactTypes } from '../../get/types/getDogContactType.js';

async function getGlobalTypes(req: express.Request, res: express.Response): Promise<void> {
  try {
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
      logAttributeOptionType,
      mappingLogActionTypeLogAttributeType,
      dogContactType,
    ] = await Promise.all([
      getAllLogActionTypes(databaseConnection),
      getAllReminderActionTypes(databaseConnection),
      getAllMappingLogActionTypeReminderActionType(databaseConnection),
      getAllLogUnitTypes(databaseConnection),
      getAllMappingLogActionTypeLogUnitType(databaseConnection),
      getAllLogAttributeTypes(databaseConnection),
      getAllLogAttributeOptionTypes(databaseConnection),
      getAllMappingLogActionTypeLogAttributeType(databaseConnection),
      getAllDogContactTypes(databaseConnection),
    ]);

    const result: GlobalTypes = {
      logActionType,
      reminderActionType,
      mappingLogActionTypeReminderActionType,
      logUnitType,
      mappingLogActionTypeLogUnitType,
      logAttributeType,
      logAttributeOptionType,
      // TODO FUTURE DEPRECAITE
      logAttributeOption: logAttributeOptionType,
      mappingLogActionTypeLogAttributeType,
      dogContactType,
      limit: LIMIT,
      length: LENGTH,
    };

    return res.locals.hound.sendSuccessResponse({ data: { rows: result } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

export {
  getGlobalTypes,
};
