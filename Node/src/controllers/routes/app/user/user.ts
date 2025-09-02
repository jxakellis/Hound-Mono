import express from 'express';

import { getPrivateUsersWithConfigRow } from '../../../get/users/getUser.js';
import { createUserForAppleSubOrGoogleSub } from '../../../create/users/createUser.js';
import { updateUserForUserId } from '../../../update/users/updateUser.js';
import { deleteUserForUserId } from '../../../delete/users/deleteUser.js';
import { ERROR_CODES, HoundError } from '../../../../main/config/errors.js';

import { formatDict, formatNumber, formatUnknownString } from '../../../../main/format/formatObject.js';
import { verifyGoogleIdToken } from '../../../get/auth/getGoogleId.js';
import { verifyAppleIdToken } from '../../../get/auth/getAppleId.js';

async function getUser(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authUserId } = res.locals.hound.authenticated;

    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', getUser, ERROR_CODES.VALUE.MISSING);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('authUserId missing', getUser, ERROR_CODES.VALUE.MISSING);
    }

    const result = await getPrivateUsersWithConfigRow(databaseConnection, authUserId);

    if (result === undefined || result === null) {
      throw new HoundError('User not found or permission denied', getUser, ERROR_CODES.PERMISSION.NO.USER);
    }

    return res.locals.hound.sendSuccessResponse({ legacy: { result }, data: { row: result } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function createUser(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', createUser, ERROR_CODES.VALUE.MISSING);
    }
    const dict = formatDict(req.body);
    if (dict === undefined || dict === null) {
      throw new HoundError('Invalid request body', createUser, ERROR_CODES.VALUE.INVALID);
    }

    // Determine user identity either from idToken or legacy appleSub header
    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const idToken = formatUnknownString(dict['idToken']);
    let appleSub: string | undefined;
    if (idToken === undefined || idToken === null) {
      appleSub = formatUnknownString(req.headers['houndheader-useridentifier']);
    }
    let googleSub: string | undefined;
    let userEmail: string | undefined;
    let userEmailVerified = false;
    let userFirstName: string | undefined;
    let userLastName: string | undefined;

    if (idToken !== undefined && idToken !== null) {
      try {
        const identity = await verifyGoogleIdToken(idToken);
        googleSub = identity.sub;
        appleSub = undefined;
        userEmail = formatUnknownString(identity.email);
        userEmailVerified = identity.emailVerified ?? false;
        userFirstName = formatUnknownString(identity.givenName) ?? formatUnknownString(dict['userFirstName']);
        userLastName = formatUnknownString(identity.familyName) ?? formatUnknownString(dict['userLastName']);
      }
      catch {
        const identity = await verifyAppleIdToken(idToken);
        googleSub = undefined;
        appleSub = identity.sub;
        userEmail = formatUnknownString(identity.email);
        userEmailVerified = identity.emailVerified ?? false;
        // Apple tokens do not include name information
        userFirstName = formatUnknownString(dict['userFirstName']);
        userLastName = formatUnknownString(dict['userLastName']);
      }
    }
    else {
      userEmail = formatUnknownString(dict['userEmail']);
      userEmailVerified = false;
      userFirstName = formatUnknownString(dict['userFirstName']);
      userLastName = formatUnknownString(dict['userLastName']);
    }

    if ((googleSub === undefined || googleSub === null)
        && (appleSub === undefined || appleSub === null)) {
      throw new HoundError('googleSub or appleSub missing', createUser, ERROR_CODES.VALUE.MISSING);
    }

    const userNotificationToken = formatUnknownString(dict['userNotificationToken']);
    const userConfigurationIsNotificationEnabled = formatNumber(dict['userConfigurationIsNotificationEnabled']);
    const userConfigurationIsLoudNotificationEnabled = formatNumber(dict['userConfigurationIsLoudNotificationEnabled']);
    const userConfigurationIsLogNotificationEnabled = formatNumber(dict['userConfigurationIsLogNotificationEnabled']);
    const userConfigurationIsReminderNotificationEnabled = formatNumber(dict['userConfigurationIsReminderNotificationEnabled']);
    const userConfigurationMeasurementSystem = formatNumber(dict['userConfigurationMeasurementSystem']);
    const userConfigurationInterfaceStyle = formatNumber(dict['userConfigurationInterfaceStyle']);
    const userConfigurationIsHapticsEnabled = formatNumber(dict['userConfigurationIsHapticsEnabled']);
    const userConfigurationUsesDeviceTimeZone = formatNumber(dict['userConfigurationUsesDeviceTimeZone']);
    const userConfigurationUserTimeZone = formatUnknownString(dict['userConfigurationUserTimeZone']);
    const userConfigurationDeviceTimeZone = formatUnknownString(dict['userConfigurationDeviceTimeZone']);
    const userConfigurationSnoozeLength = formatNumber(dict['userConfigurationSnoozeLength']);
    const userConfigurationNotificationSound = formatUnknownString(dict['userConfigurationNotificationSound']);
    const userConfigurationIsSilentModeEnabled = formatNumber(dict['userConfigurationIsSilentModeEnabled']);
    const userConfigurationSilentModeStartHour = formatNumber(dict['userConfigurationSilentModeStartHour']);
    const userConfigurationSilentModeEndHour = formatNumber(dict['userConfigurationSilentModeEndHour']);
    const userConfigurationSilentModeStartMinute = formatNumber(dict['userConfigurationSilentModeStartMinute']);
    const userConfigurationSilentModeEndMinute = formatNumber(dict['userConfigurationSilentModeEndMinute']);
    const userConfigurationIs24HourTime = formatNumber(dict['userConfigurationIs24HourTime']) ?? 0;

    if (userConfigurationIsNotificationEnabled === undefined || userConfigurationIsNotificationEnabled === null) {
      throw new HoundError('userConfigurationIsNotificationEnabled missing', createUser, ERROR_CODES.VALUE.MISSING);
    }
    if (userConfigurationIsLoudNotificationEnabled === undefined || userConfigurationIsLoudNotificationEnabled === null) {
      throw new HoundError('userConfigurationIsLoudNotificationEnabled missing', createUser, ERROR_CODES.VALUE.MISSING);
    }
    if (userConfigurationIsLogNotificationEnabled === undefined || userConfigurationIsLogNotificationEnabled === null) {
      throw new HoundError('userConfigurationIsLogNotificationEnabled missing', createUser, ERROR_CODES.VALUE.MISSING);
    }
    if (userConfigurationIsReminderNotificationEnabled === undefined || userConfigurationIsReminderNotificationEnabled === null) {
      throw new HoundError('userConfigurationIsReminderNotificationEnabled missing', createUser, ERROR_CODES.VALUE.MISSING);
    }
    if (userConfigurationMeasurementSystem === undefined || userConfigurationMeasurementSystem === null) {
      throw new HoundError('userConfigurationMeasurementSystem missing', createUser, ERROR_CODES.VALUE.MISSING);
    }
    if (userConfigurationInterfaceStyle === undefined || userConfigurationInterfaceStyle === null) {
      throw new HoundError('userConfigurationInterfaceStyle missing', createUser, ERROR_CODES.VALUE.MISSING);
    }
    if (userConfigurationIsHapticsEnabled === undefined || userConfigurationIsHapticsEnabled === null) {
      throw new HoundError('userConfigurationIsHapticsEnabled missing', createUser, ERROR_CODES.VALUE.MISSING);
    }
    if (userConfigurationUsesDeviceTimeZone === undefined || userConfigurationUsesDeviceTimeZone === null) {
      throw new HoundError('userConfigurationUsesDeviceTimeZone missing', createUser, ERROR_CODES.VALUE.MISSING);
    }
    // userConfigurationUserTimeZone is optional
    if (userConfigurationDeviceTimeZone === undefined || userConfigurationDeviceTimeZone === null) {
      throw new HoundError('userConfigurationDeviceTimeZone missing', createUser, ERROR_CODES.VALUE.MISSING);
    }
    if (userConfigurationSnoozeLength === undefined || userConfigurationSnoozeLength === null) {
      throw new HoundError('userConfigurationSnoozeLength missing', createUser, ERROR_CODES.VALUE.MISSING);
    }
    if (userConfigurationNotificationSound === undefined || userConfigurationNotificationSound === null) {
      throw new HoundError('userConfigurationNotificationSound missing', createUser, ERROR_CODES.VALUE.MISSING);
    }
    if (userConfigurationIsSilentModeEnabled === undefined || userConfigurationIsSilentModeEnabled === null) {
      throw new HoundError('userConfigurationIsSilentModeEnabled missing', createUser, ERROR_CODES.VALUE.MISSING);
    }
    if (userConfigurationSilentModeStartHour === undefined || userConfigurationSilentModeStartHour === null) {
      throw new HoundError('userConfigurationSilentModeStartHour missing', createUser, ERROR_CODES.VALUE.MISSING);
    }
    if (userConfigurationSilentModeEndHour === undefined || userConfigurationSilentModeEndHour === null) {
      throw new HoundError('userConfigurationSilentModeEndHour missing', createUser, ERROR_CODES.VALUE.MISSING);
    }
    if (userConfigurationSilentModeStartMinute === undefined || userConfigurationSilentModeStartMinute === null) {
      throw new HoundError('userConfigurationSilentModeStartMinute missing', createUser, ERROR_CODES.VALUE.MISSING);
    }
    if (userConfigurationSilentModeEndMinute === undefined || userConfigurationSilentModeEndMinute === null) {
      throw new HoundError('userConfigurationSilentModeEndMinute missing', createUser, ERROR_CODES.VALUE.MISSING);
    }
    if (userConfigurationIs24HourTime === undefined || userConfigurationIs24HourTime === null) {
      throw new HoundError('userConfigurationIs24HourTime missing', createUser, ERROR_CODES.VALUE.MISSING);
    }

    const userId = await createUserForAppleSubOrGoogleSub(
      databaseConnection,
      {
        userNotificationToken: undefined,
        userConfigurationIsNotificationEnabled,
        userConfigurationIsLoudNotificationEnabled,
        userConfigurationIsLogNotificationEnabled,
        userConfigurationIsReminderNotificationEnabled,
        userConfigurationMeasurementSystem,
        userConfigurationInterfaceStyle,
        userConfigurationIsHapticsEnabled,
        userConfigurationUsesDeviceTimeZone,
        userConfigurationUserTimeZone,
        userConfigurationDeviceTimeZone,
        userConfigurationSnoozeLength,
        userConfigurationNotificationSound,
        userConfigurationIsSilentModeEnabled,
        userConfigurationSilentModeStartHour,
        userConfigurationSilentModeEndHour,
        userConfigurationSilentModeStartMinute,
        userConfigurationSilentModeEndMinute,
        userConfigurationIs24HourTime,
      },
      userEmailVerified,
      appleSub,
      googleSub,
      userEmail,
      userFirstName,
      userLastName,
      userNotificationToken,
    );

    return res.locals.hound.sendSuccessResponse({ legacy: { result: userId }, data: { id: userId } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function updateUser(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authUserId } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', updateUser, ERROR_CODES.VALUE.MISSING);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', updateUser, ERROR_CODES.PERMISSION.NO.USER);
    }

    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const userNotificationToken = formatUnknownString(req.body['userNotificationToken']);
    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const userConfigurationIsNotificationEnabled = formatNumber(req.body['userConfigurationIsNotificationEnabled']);
    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const userConfigurationIsLoudNotificationEnabled = formatNumber(req.body['userConfigurationIsLoudNotificationEnabled']);
    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const userConfigurationIsLogNotificationEnabled = formatNumber(req.body['userConfigurationIsLogNotificationEnabled']);
    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const userConfigurationIsReminderNotificationEnabled = formatNumber(req.body['userConfigurationIsReminderNotificationEnabled']);
    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const userConfigurationMeasurementSystem = formatNumber(req.body['userConfigurationMeasurementSystem']);
    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const userConfigurationInterfaceStyle = formatNumber(req.body['userConfigurationInterfaceStyle']);
    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const userConfigurationIsHapticsEnabled = formatNumber(req.body['userConfigurationIsHapticsEnabled']);
    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const userConfigurationUsesDeviceTimeZone = formatNumber(req.body['userConfigurationUsesDeviceTimeZone']);
    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const userConfigurationUserTimeZone = formatUnknownString(req.body['userConfigurationUserTimeZone']);
    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const userConfigurationDeviceTimeZone = formatUnknownString(req.body['userConfigurationDeviceTimeZone']);
    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const userConfigurationSnoozeLength = formatNumber(req.body['userConfigurationSnoozeLength']);
    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const userConfigurationNotificationSound = formatUnknownString(req.body['userConfigurationNotificationSound']);
    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const userConfigurationIsSilentModeEnabled = formatNumber(req.body['userConfigurationIsSilentModeEnabled']);
    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const userConfigurationSilentModeStartHour = formatNumber(req.body['userConfigurationSilentModeStartHour']) ?? formatNumber(req.body['userConfigurationSilentModeStartUTCHour']);
    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const userConfigurationSilentModeEndHour = formatNumber(req.body['userConfigurationSilentModeEndHour']) ?? formatNumber(req.body['userConfigurationSilentModeEndUTCHour']);
    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const userConfigurationSilentModeStartMinute = formatNumber(req.body['userConfigurationSilentModeStartMinute']) ?? formatNumber(req.body['userConfigurationSilentModeStartUTCMinute']);
    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const userConfigurationSilentModeEndMinute = formatNumber(req.body['userConfigurationSilentModeEndMinute']) ?? formatNumber(req.body['userConfigurationSilentModeEndUTCMinute']);
    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const userConfigurationIs24HourTime = formatNumber(req.body['userConfigurationIs24HourTime']);

    const updatedConfigCount = await updateUserForUserId(
      databaseConnection,
      authUserId,
      {
        userConfigurationIsNotificationEnabled,
        userConfigurationIsLoudNotificationEnabled,
        userConfigurationIsLogNotificationEnabled,
        userConfigurationIsReminderNotificationEnabled,
        userConfigurationMeasurementSystem,
        userConfigurationInterfaceStyle,
        userConfigurationIsHapticsEnabled,
        userConfigurationUsesDeviceTimeZone,
        userConfigurationUserTimeZone,
        userConfigurationDeviceTimeZone,
        userConfigurationSnoozeLength,
        userConfigurationNotificationSound,
        userConfigurationIsSilentModeEnabled,
        userConfigurationSilentModeStartHour,
        userConfigurationSilentModeEndHour,
        userConfigurationSilentModeStartMinute,
        userConfigurationSilentModeEndMinute,
        userConfigurationIs24HourTime,
      },
      userNotificationToken,
    );

    if (updatedConfigCount === 0) {
      throw new HoundError('No user configuration was updated', updateUser, ERROR_CODES.VALUE.MISSING);
    }

    return res.locals.hound.sendSuccessResponse({ legacy: { result: '' }, data: { } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function deleteUser(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authUserId } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', deleteUser, ERROR_CODES.VALUE.MISSING);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', deleteUser, ERROR_CODES.PERMISSION.NO.USER);
    }

    await deleteUserForUserId(
      databaseConnection,
      authUserId,
    );

    return res.locals.hound.sendSuccessResponse({ legacy: { result: '' }, data: { } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

export {
  getUser, createUser, updateUser, deleteUser,
};
