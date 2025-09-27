import express from 'express';

import { getPrivateUsersWithConfigRow } from '../../../get/users/getUser.js';
import { createUserForThirdPartySub } from '../../../create/users/createUser.js';
import { updateUserForUserId } from '../../../update/users/updateUser.js';
import { updateUserProfileForUserId } from '../../../update/users/updateUserProfile.js';
import { deleteUserForUserId } from '../../../delete/users/deleteUser.js';
import { ERROR_CODES, HoundError } from '../../../../main/config/errors.js';
import { scheduleDogBirthdayNotificationsForUser } from '../../../../main/tools/notifications/scheduled/birthday/scheduleDogBirthdayNotifications.js';

import { formatDict, formatNumber, formatUnknownString } from '../../../../main/format/formatObject.js';
import { LENGTH } from '../../../../main/config/constants.js';
import { verifyGoogleIdToken } from '../../../get/auth/getGoogleId.js';
import { verifyAppleIdToken } from '../../../get/auth/getAppleId.js';
/* import { verifyFacebookAccessToken } from '../../../get/auth/getFacebookId.js'; */

type ThirdPartyProvider = 'Google' | 'Apple'; // | 'Facebook';

type ThirdPartyIdentity = {
  sub: string
  email?: string
  emailVerified?: boolean
  givenName?: string
  familyName?: string
};

const THIRD_PARTY_PROVIDERS: ThirdPartyProvider[] = ['Google', 'Apple']; // 'Facebook'];

const THIRD_PARTY_VERIFIERS: Record<ThirdPartyProvider, (token: string) => Promise<ThirdPartyIdentity>> = {
  Google: verifyGoogleIdToken,
  Apple: verifyAppleIdToken,
/*   Facebook: verifyFacebookAccessToken, */
};

const MINIMUM_THIRD_PARTY_TOKEN_LENGTH = 1;

function normalizeProvider(signInMethod?: string | null): ThirdPartyProvider | undefined {
  if (signInMethod === undefined || signInMethod === null) {
    return undefined;
  }

  switch (signInMethod.toLowerCase()) {
    case 'google':
      return 'Google';
    case 'apple':
      return 'Apple';
    /* case 'facebook':
      return 'Facebook'; */
    default:
      return undefined;
  }
}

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

    return res.locals.hound.sendSuccessResponse({ data: { row: result } });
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

    // eslint-disable-next-line @typescript-eslint/no-unsafe-member-access
    const idTokenRaw = formatUnknownString(dict['idToken']);
    if (idTokenRaw === undefined || idTokenRaw === null) {
      throw new HoundError('idToken missing', createUser, ERROR_CODES.VALUE.MISSING);
    }
    const idToken = idTokenRaw.trim();
    if (idToken.length < MINIMUM_THIRD_PARTY_TOKEN_LENGTH) {
      throw new HoundError('idToken missing', createUser, ERROR_CODES.VALUE.MISSING);
    }
    const signInMethodRaw = formatUnknownString(dict['signInMethod']);
    const preferredProvider = normalizeProvider(signInMethodRaw);
    const verificationOrder = preferredProvider === undefined
      ? THIRD_PARTY_PROVIDERS
      : [preferredProvider, ...THIRD_PARTY_PROVIDERS.filter((provider) => provider !== preferredProvider)];

    let appleSub: string | undefined;
    let googleSub: string | undefined;
    let facebookSub: string | undefined;
    let userEmail = formatUnknownString(dict['userEmail']);
    let userEmailVerified = false;
    let userFirstName = formatUnknownString(dict['userFirstName']);
    let userLastName = formatUnknownString(dict['userLastName']);

    let lastError: unknown;

    // Attempt verification with preferred provider first if provided, otherwise fall back to all providers.
    // This preserves backward compatibility for existing clients that do not send signInMethod.
    const attemptVerification = async (index: number): Promise<{ identity: ThirdPartyIdentity; provider: ThirdPartyProvider }> => {
      if (index >= verificationOrder.length) {
        if (lastError instanceof HoundError) {
          throw lastError;
        }
        throw new HoundError('Unable to verify third-party credentials', createUser, ERROR_CODES.PERMISSION.INVALID.SIGNIN_METHOD, lastError);
      }

      const provider = verificationOrder[index];
      try {
        const verifiedIdentity = await THIRD_PARTY_VERIFIERS[provider](idToken);
        return { identity: verifiedIdentity, provider };
      }
      catch (error) {
        lastError = error;
        return attemptVerification(index + 1);
      }
    };

    const { identity, provider: resolvedProvider } = await attemptVerification(0);

    userEmail = formatUnknownString(identity.email) ?? userEmail;
    userEmailVerified = identity.emailVerified ?? userEmailVerified;
    userFirstName = formatUnknownString(identity.givenName) ?? userFirstName;
    userLastName = formatUnknownString(identity.familyName) ?? userLastName;

    if (resolvedProvider === 'Google') {
      googleSub = identity.sub;
      appleSub = undefined;
      facebookSub = undefined;
    }
    else if (resolvedProvider === 'Apple') {
      appleSub = identity.sub;
      googleSub = undefined;
      facebookSub = undefined;
      // Apple tokens do not include name fields, so fall back to the provided values explicitly
      userFirstName = formatUnknownString(dict['userFirstName']);
      userLastName = formatUnknownString(dict['userLastName']);
    }
    else {
      // facebookSub = identity.sub;
      facebookSub = undefined;
      appleSub = undefined;
      googleSub = undefined;
    }

    if ((googleSub === undefined || googleSub === null)
        && (appleSub === undefined || appleSub === null)
        && (facebookSub === undefined || facebookSub === null)) {
      throw new HoundError('Third-party identifier missing', createUser, ERROR_CODES.VALUE.MISSING);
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

    const userId = await createUserForThirdPartySub(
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
      facebookSub,
      userEmail,
      userFirstName,
      userLastName,
      userNotificationToken,
    );

    return res.locals.hound.sendSuccessResponse({ data: { id: userId } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function updateUser(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authUserId, authFamilyId } = res.locals.hound.authenticated;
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

    if (authFamilyId !== undefined && authFamilyId !== null) {
      scheduleDogBirthdayNotificationsForUser(authFamilyId, authUserId);
    }

    return res.locals.hound.sendSuccessResponse({ data: { } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

async function updateUserProfile(req: express.Request, res: express.Response): Promise<void> {
  try {
    const { databaseConnection } = res.locals.hound;
    const { authUserId } = res.locals.hound.authenticated;
    if (databaseConnection === undefined || databaseConnection === null) {
      throw new HoundError('databaseConnection missing', updateUserProfile, ERROR_CODES.VALUE.MISSING);
    }
    if (authUserId === undefined || authUserId === null) {
      throw new HoundError('User not found or permission denied', updateUserProfile, ERROR_CODES.PERMISSION.NO.USER);
    }

    const dict = formatDict(req.body);
    if (dict === undefined || dict === null) {
      throw new HoundError('Invalid request body', updateUserProfile, ERROR_CODES.VALUE.INVALID);
    }

    const userFirstNameRaw = formatUnknownString(dict['userFirstName'], LENGTH.USER.FIRST_NAME);
    const userLastNameRaw = formatUnknownString(dict['userLastName'], LENGTH.USER.LAST_NAME);

    const trimmedFirstName = userFirstNameRaw?.trim();
    const trimmedLastName = userLastNameRaw?.trim();

    const hasFirstName = trimmedFirstName !== undefined && trimmedFirstName !== null && trimmedFirstName !== '';
    const hasLastName = trimmedLastName !== undefined && trimmedLastName !== null && trimmedLastName !== '';

    if (!hasFirstName && !hasLastName) {
      throw new HoundError('userFirstName and userLastName missing', updateUserProfile, ERROR_CODES.USER.NAME_REQUIRED);
    }

    const updateResult = await updateUserProfileForUserId(
      databaseConnection,
      authUserId,
      {
        userFirstName: hasFirstName ? trimmedFirstName ?? undefined : undefined,
        userLastName: hasLastName ? trimmedLastName ?? undefined : undefined,
      },
    );

    return res.locals.hound.sendSuccessResponse({ data: updateResult });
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

    return res.locals.hound.sendSuccessResponse({ data: { } });
  }
  catch (error) {
    return res.locals.hound.sendFailureResponse(error);
  }
}

export {
  getUser, createUser, updateUser, updateUserProfile, deleteUser,
};
