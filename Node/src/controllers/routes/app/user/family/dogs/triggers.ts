import express from 'express';

import { getTriggerForTriggerUUID, getAllTriggersForDogUUID, getTriggersForUUIDs } from '../../../../../get/triggers/getTriggers.js';

import { createMultipleTriggers } from '../../../../../create/triggers/createTriggers.js';

import { updateMultipleTriggers } from '../../../../../update/triggers/updateTriggers.js';

import { markTriggersDeletedForUUIDs } from '../../../../../delete/triggers/deleteTriggers.js';
import { ERROR_CODES, HoundError } from '../../../../../../main/config/errors.js';
import { LENGTH } from '../../../../../../main/config/constants.js';

import {
  formatArray,
  formatDate, formatDict, formatNumber, formatUnknownString,
} from '../../../../../../main/format/formatObject.js';
import { type NotYetCreatedDogTriggersRow, type NotYetUpdatedDogTriggersRow } from '../../../../../../main/types/rows/DogTriggersRow.js';
import { validateMutationCount } from '../../../../../../main/tools/validate/validateMutationCount.js';

async function getTriggers(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authDogs } = res.locals.hound.authenticated;
    const authDog = authDogs.safeIndex(0);
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', getTriggers, ERROR_CODES.VALUE.MISSING);
    }
    if (authDog === undefined || authDog === null) {
      throw new HoundError('authDog missing', getTriggers, ERROR_CODES.VALUE.MISSING);
    }

    const { authTriggers } = res.locals.hound.authenticated;
    const authTrigger = authTriggers.safeIndex(0);

    if (authTrigger !== undefined && authTrigger !== null) {
      const possibleDeletedTrigger = await getTriggerForTriggerUUID(databaseConnection, authTrigger.authTrigger.triggerUUID, true);

      if (possibleDeletedTrigger === undefined || possibleDeletedTrigger === null) {
        throw new HoundError('getTriggerForTriggerUUID possibleDeletedTrigger missing', getTriggers, ERROR_CODES.VALUE.MISSING);
      }

      return res.locals.hound.sendSuccessResponse({ data: { row: possibleDeletedTrigger } });
    }

    const previousDogManagerSynchronization = formatDate(req.query['previousDogManagerSynchronization'] ?? req.query['userConfigurationPreviousDogManagerSynchronization']);

    const possibleDeletedTriggers = await getAllTriggersForDogUUID(databaseConnection, authDog.authDog.dogUUID, true, previousDogManagerSynchronization);

    return res.locals.hound.sendSuccessResponse({ data: { rows: possibleDeletedTriggers } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function createTrigger(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authFamilyId, authDogs, authUserId } = res.locals.hound.authenticated;
    const authDog = authDogs.safeIndex(0);
    const { unauthTriggersDict } = res.locals.hound.unauthenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', createTrigger, ERROR_CODES.VALUE.MISSING);
    }
    if (authFamilyId === undefined || authFamilyId === null) {
      throw new HoundError('Family not found or permission denied', createTrigger, ERROR_CODES.PERMISSION.NO.FAMILY);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', createTrigger, ERROR_CODES.PERMISSION.NO.USER);
    }
    if (authDog === undefined || authDog === null) {
      throw new HoundError('authDog missing', createTrigger, ERROR_CODES.VALUE.MISSING);
    }
    if (unauthTriggersDict === undefined || unauthTriggersDict === null) {
      throw new HoundError('unauthTriggersDict missing', createTrigger, ERROR_CODES.VALUE.MISSING);
    }
    validateMutationCount(unauthTriggersDict.length, createTrigger);

    const toCreateTriggers: NotYetCreatedDogTriggersRow[] = [];
    unauthTriggersDict.forEach((unauthNewTriggerDict) => {
      const triggerUUID = formatUnknownString(unauthNewTriggerDict['triggerUUID'], LENGTH.TRIGGER.UUID);
      if (triggerUUID === undefined || triggerUUID === null) {
        throw new HoundError('triggerUUID missing', createTrigger, ERROR_CODES.VALUE.MISSING);
      }

      const logReactionsRaw = formatArray(unauthNewTriggerDict['triggerLogReactions']);
      if (logReactionsRaw === undefined || logReactionsRaw === null) {
        throw new HoundError('triggerLogReactions missing', createTrigger, ERROR_CODES.VALUE.MISSING);
      }
      const triggerLogReactions = logReactionsRaw.map((raw) => {
        const rawTriggerLogReaction = formatDict(raw);
        if (rawTriggerLogReaction === undefined || rawTriggerLogReaction === null) {
          throw new HoundError('triggerLogReaction missing in triggerLogReactions', createTrigger, ERROR_CODES.VALUE.MISSING);
        }
        const logActionTypeId = formatNumber(rawTriggerLogReaction['logActionTypeId']);
        const logCustomActionName = formatUnknownString(rawTriggerLogReaction['logCustomActionName']);
        if (logActionTypeId === undefined || logActionTypeId === null) {
          throw new HoundError('logActionTypeId missing in triggerLogReactions', createTrigger, ERROR_CODES.VALUE.MISSING);
        }
        if (logCustomActionName === undefined || logCustomActionName === null) {
          throw new HoundError('logCustomActionName missing in triggerLogReactions', createTrigger, ERROR_CODES.VALUE.MISSING);
        }
        return { triggerUUID, logActionTypeId, logCustomActionName };
      });
      const rawTriggerReminderResult = formatDict(unauthNewTriggerDict['triggerReminderResult']);
      if (rawTriggerReminderResult === undefined || rawTriggerReminderResult === null) {
        throw new HoundError('triggerReminderResult missing', createTrigger, ERROR_CODES.VALUE.MISSING);
      }
      const reminderActionTypeId = formatNumber(rawTriggerReminderResult['reminderActionTypeId']);
      const reminderCustomActionName = formatUnknownString(rawTriggerReminderResult['reminderCustomActionName']);
      if (reminderActionTypeId === undefined || reminderActionTypeId === null) {
        throw new HoundError('reminderActionTypeId missing in triggerReminderResult', createTrigger, ERROR_CODES.VALUE.MISSING);
      }
      if (reminderCustomActionName === undefined || reminderCustomActionName === null) {
        throw new HoundError('reminderCustomActionName missing in triggerReminderResult', createTrigger, ERROR_CODES.VALUE.MISSING);
      }
      const triggerReminderResult = { triggerUUID, reminderActionTypeId, reminderCustomActionName };
      const triggerType = formatUnknownString(unauthNewTriggerDict['triggerType']);
      const triggerTimeDelay = formatNumber(unauthNewTriggerDict['triggerTimeDelay']);
      const triggerFixedTimeType = formatUnknownString(unauthNewTriggerDict['triggerFixedTimeType']);
      const triggerFixedTimeTypeAmount = formatNumber(unauthNewTriggerDict['triggerFixedTimeTypeAmount']);
      const triggerFixedTimeHour = formatNumber(unauthNewTriggerDict['triggerFixedTimeHour']);
      const triggerFixedTimeMinute = formatNumber(unauthNewTriggerDict['triggerFixedTimeMinute']);
      const triggerManualCondition = formatNumber(unauthNewTriggerDict['triggerManualCondition']);
      const triggerAlarmCreatedCondition = formatNumber(unauthNewTriggerDict['triggerAlarmCreatedCondition']);
      const rawActivations = formatArray(unauthNewTriggerDict['triggerActivations']);
      const triggerActivations = rawActivations?.map((raw) => {
        const rawTriggerActivation = formatDict(raw);
        if (rawTriggerActivation === undefined || rawTriggerActivation === null) {
          throw new HoundError('triggerActivation missing in triggerActivations', createTrigger, ERROR_CODES.VALUE.MISSING);
        }
        const activationDate = formatDate(rawTriggerActivation['activationDate']);
        if (activationDate === undefined || activationDate === null) {
          throw new HoundError('activationDate missing in triggerActivations', createTrigger, ERROR_CODES.VALUE.MISSING);
        }
        return { triggerUUID, activationDate };
      });
      if (triggerActivations === undefined || triggerActivations === null) {
        throw new HoundError('triggerActivations missing', createTrigger, ERROR_CODES.VALUE.MISSING);
      }

      if (triggerType === undefined || triggerType === null) {
        throw new HoundError('triggerType missing', createTrigger, ERROR_CODES.VALUE.MISSING);
      }
      if (triggerTimeDelay === undefined || triggerTimeDelay === null) {
        throw new HoundError('triggerTimeDelay missing', createTrigger, ERROR_CODES.VALUE.MISSING);
      }
      if (triggerFixedTimeType === undefined || triggerFixedTimeType === null) {
        throw new HoundError('triggerFixedTimeType missing', createTrigger, ERROR_CODES.VALUE.MISSING);
      }
      if (triggerFixedTimeTypeAmount === undefined || triggerFixedTimeTypeAmount === null) {
        throw new HoundError('triggerFixedTimeTypeAmount missing', createTrigger, ERROR_CODES.VALUE.MISSING);
      }
      if (triggerFixedTimeHour === undefined || triggerFixedTimeHour === null) {
        throw new HoundError('triggerFixedTimeHour missing', createTrigger, ERROR_CODES.VALUE.MISSING);
      }
      if (triggerFixedTimeMinute === undefined || triggerFixedTimeMinute === null) {
        throw new HoundError('triggerFixedTimeMinute missing', createTrigger, ERROR_CODES.VALUE.MISSING);
      }
      if (triggerManualCondition === undefined || triggerManualCondition === null) {
        throw new HoundError('triggerManualCondition missing', createTrigger, ERROR_CODES.VALUE.MISSING);
      }
      if (triggerAlarmCreatedCondition === undefined || triggerAlarmCreatedCondition === null) {
        throw new HoundError('triggerAlarmCreatedCondition missing', createTrigger, ERROR_CODES.VALUE.MISSING);
      }

      toCreateTriggers.push({
        dogUUID: authDog.authDog.dogUUID,
        triggerUUID,
        triggerLogReactions,
        triggerReminderResult,
        triggerType,
        triggerTimeDelay,
        triggerFixedTimeType,
        triggerFixedTimeTypeAmount,
        triggerFixedTimeHour,
        triggerFixedTimeMinute,
        triggerManualCondition,
        triggerAlarmCreatedCondition,
        triggerCreatedBy: authUserId,
        triggerActivations,
      });
    });

    await createMultipleTriggers(databaseConnection, authUserId, toCreateTriggers);

    const results = await getTriggersForUUIDs(databaseConnection, toCreateTriggers.map((trigger) => trigger.triggerUUID), false);

    return res.locals.hound.sendSuccessResponse({ data: { rows: results } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function updateTrigger(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authFamilyId, authTriggers, authUserId } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', updateTrigger, ERROR_CODES.VALUE.MISSING);
    }
    if (authFamilyId === undefined || authFamilyId === null) {
      throw new HoundError('Family not found or permission denied', updateTrigger, ERROR_CODES.PERMISSION.NO.FAMILY);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('authUserId missing', updateTrigger, ERROR_CODES.VALUE.MISSING);
    }
    if (authTriggers === undefined || authTriggers === null) {
      throw new HoundError('authTriggers missing', updateTrigger, ERROR_CODES.VALUE.MISSING);
    }
    validateMutationCount(authTriggers.length, updateTrigger);

    const toUpdateTriggers: NotYetUpdatedDogTriggersRow[] = [];
    authTriggers.forEach((authTrigger) => {
      // validate trigger id against authTriggers
      const { triggerId } = authTrigger.authTrigger;
      const { triggerUUID } = authTrigger.authTrigger;
      const { dogUUID } = authTrigger.authTrigger;

      if (triggerUUID === undefined || triggerUUID === null) {
        throw new HoundError('triggerUUID missing', updateTrigger, ERROR_CODES.VALUE.MISSING);
      }

      const logReactionsRaw = formatArray(authTrigger.unauthNewTriggerDict?.['triggerLogReactions']);
      if (logReactionsRaw === undefined || logReactionsRaw === null) {
        throw new HoundError('triggerLogReactions missing', updateTrigger, ERROR_CODES.VALUE.MISSING);
      }
      const triggerLogReactions = logReactionsRaw.map((raw) => {
        const rawTriggerLogReaction = formatDict(raw);
        if (rawTriggerLogReaction === undefined || rawTriggerLogReaction === null) {
          throw new HoundError('triggerLogReaction missing in triggerLogReactions', updateTrigger, ERROR_CODES.VALUE.MISSING);
        }
        const logActionTypeId = formatNumber(rawTriggerLogReaction['logActionTypeId']);
        const logCustomActionName = formatUnknownString(rawTriggerLogReaction['logCustomActionName']);
        if (logActionTypeId === undefined || logActionTypeId === null) {
          throw new HoundError('logActionTypeId missing in triggerLogReactions', updateTrigger, ERROR_CODES.VALUE.MISSING);
        }
        if (logCustomActionName === undefined || logCustomActionName === null) {
          throw new HoundError('logCustomActionName missing in triggerLogReactions', updateTrigger, ERROR_CODES.VALUE.MISSING);
        }
        return { triggerUUID, logActionTypeId, logCustomActionName };
      });
      const rawTriggerReminderResult = formatDict(authTrigger.unauthNewTriggerDict?.['triggerReminderResult']);
      if (rawTriggerReminderResult === undefined || rawTriggerReminderResult === null) {
        throw new HoundError('triggerReminderResult missing', updateTrigger, ERROR_CODES.VALUE.MISSING);
      }
      const reminderActionTypeId = formatNumber(rawTriggerReminderResult['reminderActionTypeId']);
      const reminderCustomActionName = formatUnknownString(rawTriggerReminderResult['reminderCustomActionName']);
      if (reminderActionTypeId === undefined || reminderActionTypeId === null) {
        throw new HoundError('reminderActionTypeId missing in triggerReminderResult', updateTrigger, ERROR_CODES.VALUE.MISSING);
      }
      if (reminderCustomActionName === undefined || reminderCustomActionName === null) {
        throw new HoundError('reminderCustomActionName missing in triggerReminderResult', updateTrigger, ERROR_CODES.VALUE.MISSING);
      }
      const triggerReminderResult = { triggerUUID, reminderActionTypeId, reminderCustomActionName };

      const triggerType = formatUnknownString(authTrigger.unauthNewTriggerDict?.['triggerType']);
      const triggerTimeDelay = formatNumber(authTrigger.unauthNewTriggerDict?.['triggerTimeDelay']);
      const triggerFixedTimeType = formatUnknownString(authTrigger.unauthNewTriggerDict?.['triggerFixedTimeType']);
      const triggerFixedTimeTypeAmount = formatNumber(authTrigger.unauthNewTriggerDict?.['triggerFixedTimeTypeAmount']);
      const triggerFixedTimeHour = formatNumber(authTrigger.unauthNewTriggerDict?.['triggerFixedTimeHour']);
      const triggerFixedTimeMinute = formatNumber(authTrigger.unauthNewTriggerDict?.['triggerFixedTimeMinute']);
      const triggerManualCondition = formatNumber(authTrigger.unauthNewTriggerDict?.['triggerManualCondition']);
      const triggerAlarmCreatedCondition = formatNumber(authTrigger.unauthNewTriggerDict?.['triggerAlarmCreatedCondition']);
      const rawActivations = formatArray(authTrigger.unauthNewTriggerDict?.['triggerActivations']);
      const triggerActivations = rawActivations?.map((raw) => {
        const rawTriggerActivation = formatDict(raw);
        if (rawTriggerActivation === undefined || rawTriggerActivation === null) {
          throw new HoundError('triggerActivation missing in triggerActivations', updateTrigger, ERROR_CODES.VALUE.MISSING);
        }
        const activationDate = formatDate(rawTriggerActivation['activationDate']);
        if (activationDate === undefined || activationDate === null) {
          throw new HoundError('activationDate missing in triggerActivations', updateTrigger, ERROR_CODES.VALUE.MISSING);
        }
        return { triggerUUID, activationDate };
      });
      if (triggerActivations === undefined || triggerActivations === null) {
        throw new HoundError('triggerActivations missing', updateTrigger, ERROR_CODES.VALUE.MISSING);
      }

      if (triggerType === undefined || triggerType === null) {
        throw new HoundError('triggerType missing', updateTrigger, ERROR_CODES.VALUE.MISSING);
      }
      if (triggerTimeDelay === undefined || triggerTimeDelay === null) {
        throw new HoundError('triggerTimeDelay missing', updateTrigger, ERROR_CODES.VALUE.MISSING);
      }
      if (triggerFixedTimeType === undefined || triggerFixedTimeType === null) {
        throw new HoundError('triggerFixedTimeType missing', updateTrigger, ERROR_CODES.VALUE.MISSING);
      }
      if (triggerFixedTimeTypeAmount === undefined || triggerFixedTimeTypeAmount === null) {
        throw new HoundError('triggerFixedTimeTypeAmount missing', updateTrigger, ERROR_CODES.VALUE.MISSING);
      }
      if (triggerFixedTimeHour === undefined || triggerFixedTimeHour === null) {
        throw new HoundError('triggerFixedTimeHour missing', updateTrigger, ERROR_CODES.VALUE.MISSING);
      }
      if (triggerFixedTimeMinute === undefined || triggerFixedTimeMinute === null) {
        throw new HoundError('triggerFixedTimeMinute missing', updateTrigger, ERROR_CODES.VALUE.MISSING);
      }
      if (triggerManualCondition === undefined || triggerManualCondition === null) {
        throw new HoundError('triggerManualCondition missing', updateTrigger, ERROR_CODES.VALUE.MISSING);
      }
      if (triggerAlarmCreatedCondition === undefined || triggerAlarmCreatedCondition === null) {
        throw new HoundError('triggerAlarmCreatedCondition missing', updateTrigger, ERROR_CODES.VALUE.MISSING);
      }

      toUpdateTriggers.push({
        triggerId,
        triggerUUID,
        dogUUID,
        triggerLogReactions,
        triggerReminderResult,
        triggerType,
        triggerTimeDelay,
        triggerFixedTimeType,
        triggerFixedTimeTypeAmount,
        triggerFixedTimeHour,
        triggerFixedTimeMinute,
        triggerManualCondition,
        triggerAlarmCreatedCondition,
        triggerLastModifiedBy: authUserId,
        triggerActivations,
      });
    });

    await updateMultipleTriggers(databaseConnection, authUserId, toUpdateTriggers);

    const results = await getTriggersForUUIDs(databaseConnection, toUpdateTriggers.map((t) => t.triggerUUID), false);

    return res.locals.hound.sendSuccessResponse({ data: { rows: results } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function deleteTrigger(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authFamilyId, authTriggers, authUserId } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', deleteTrigger, ERROR_CODES.VALUE.MISSING);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', deleteTrigger, ERROR_CODES.PERMISSION.NO.USER);
    }
    if (authFamilyId === undefined || authFamilyId === null) {
      throw new HoundError('Family not found or permission denied', deleteTrigger, ERROR_CODES.PERMISSION.NO.FAMILY);
    }
    if (authTriggers === undefined || authTriggers === null) {
      throw new HoundError('authTriggers missing', deleteTrigger, ERROR_CODES.VALUE.MISSING);
    }
    validateMutationCount(authTriggers.length, deleteTrigger);

    await markTriggersDeletedForUUIDs(
      databaseConnection,
      authTriggers.map((authTrigger) => authTrigger.authTrigger.triggerUUID),
      authUserId,
    );

    return res.locals.hound.sendSuccessResponse({ data: { } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

export {
  getTriggers, createTrigger, updateTrigger, deleteTrigger,
};
