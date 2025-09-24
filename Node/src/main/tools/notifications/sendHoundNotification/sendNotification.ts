import { apnLogger } from '../../../logging/loggers.js';

import { logServerError } from '../../../logging/logServerError.js';

import { sendAPN } from '../sendAPN/sendAPN.js';
import {
  getUserToken, getAllFamilyMemberTokens, getOtherFamilyMemberTokens, getFamilyMemberTokensForUserIds,
} from '../sendAPN/getTokens.js';
import { HoundError } from '../../../config/errors.js';
import { type StringKeyDict } from '../../../types/StringKeyDict.js';
import type { NotificationCategory } from '../../../config/constants.js';

async function sendNotificationForUser(userId: string, category: NotificationCategory, alertTitle: string, alertBody: string, customPayload: StringKeyDict): Promise<void> {
  apnLogger.debug(`sendNotificationForUser ${userId}, ${category}, ${alertTitle}, ${alertBody}`);

  try {
    const userNotificationConfiguration = await getUserToken(userId);

    if (userNotificationConfiguration === undefined || userNotificationConfiguration === null) {
      return;
    }

    sendAPN(userNotificationConfiguration, category, alertTitle, alertBody, customPayload);
  }
  catch (error) {
    logServerError(
      new HoundError(
        'sendNotificationForUser',
        sendNotificationForUser,
        undefined,
        error,
      ),
    );
  }
}

async function sendNotificationForFamilyMembers(
  familyId: string,
  userIds: string[],
  category: NotificationCategory,
  alertTitle: string,
  alertBody: string,
  customPayload: StringKeyDict,
): Promise<void> {
  apnLogger.debug(`sendNotificationForFamilyMembers ${familyId}, ${userIds}, ${category}, ${alertTitle}`);

  try {
    const userNotificationConfigurations = await getFamilyMemberTokensForUserIds(familyId, userIds);

    if (userNotificationConfigurations === undefined || userNotificationConfigurations === null) {
      return;
    }

    userNotificationConfigurations.forEach((c) => sendAPN(c, category, alertTitle, alertBody, customPayload));
  }
  catch (error) {
    logServerError(
      new HoundError(
        'sendNotificationForFamilyMembers',
        sendNotificationForFamilyMembers,
        undefined,
        error,
      ),
    );
  }
}

async function sendNotificationForAllFamily(familyId: string, category: NotificationCategory, alertTitle: string, alertBody: string, customPayload: StringKeyDict): Promise<void> {
  apnLogger.debug(`sendNotificationForAllFamily ${familyId}, ${category}, ${alertTitle}, ${alertBody}, ${customPayload}`);

  try {
    const userNotificationConfigurations = await getAllFamilyMemberTokens(familyId);

    if (userNotificationConfigurations === undefined || userNotificationConfigurations === null) {
      return;
    }

    userNotificationConfigurations.forEach((userNotificationConfiguration) => sendAPN(userNotificationConfiguration, category, alertTitle, alertBody, customPayload));
  }
  catch (error) {
    logServerError(
      new HoundError(
        'sendNotificationForAllFamily',
        sendNotificationForAllFamily,
        undefined,
        error,
      ),
    );
  }
}

async function sendNotificationForAllFamilyExcludingUser(
  userId: string,
  familyId: string,
  category: NotificationCategory,
  alertTitle: string,
  alertBody: string,
  customPayload: StringKeyDict,
): Promise<void> {
  apnLogger.debug(`sendNotificationForAllFamilyExcludingUser ${userId}, ${familyId}, ${category}, ${alertTitle}, ${alertBody}, ${customPayload}`);

  try {
    const userNotificationConfigurations = await getOtherFamilyMemberTokens(userId, familyId);

    if (userNotificationConfigurations === undefined || userNotificationConfigurations === null) {
      return;
    }

    userNotificationConfigurations.forEach((userNotificationConfiguration) => sendAPN(userNotificationConfiguration, category, alertTitle, alertBody, customPayload));
  }
  catch (error) {
    logServerError(
      new HoundError(
        'sendNotificationForAllFamilyExcludingUser',
        sendNotificationForAllFamilyExcludingUser,
        undefined,
        error,
      ),
    );
  }
}

export {
  sendNotificationForUser, sendNotificationForFamilyMembers, sendNotificationForAllFamily, sendNotificationForAllFamilyExcludingUser,
};
