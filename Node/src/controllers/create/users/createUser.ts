import crypto from 'crypto';

import { type Queryable, type RowDataPacket, databaseQuery } from '../../../main/database/databaseQuery.js';
import { hash } from '../../../main/format/hash.js';

import { getPublicUserForGoogleSub, getPublicUserForAppleSub, getPublicUserForFacebookSub } from '../../get/users/getUser.js';
import { type UserConfigurationRow } from '../../../main/types/rows/UserConfigurationRow.js';
import { formatEmail, formatUnknownString } from '../../../main/format/formatObject.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import type { PublicUsersRow } from '../../../main/types/rows/UsersRow.js';
import { LENGTH } from '../../../main/config/constants.js';

async function createUserForThirdPartySub(
  databaseConnection: Queryable,
  userConfiguration: UserConfigurationRow,
  userEmailVerified: boolean,
  appleSub?: string,
  googleSub?: string,
  facebookSub?: string,
  userEmail?: string,
  userFirstName?: string,
  userLastName?: string,
  userNotificationToken?: string,
): Promise<string> {
  const providedSubs = [appleSub, googleSub, facebookSub].filter((value) => value !== undefined && value !== null);
  if (providedSubs.length > 1) {
    throw new HoundError('Only one third-party identifier must be provided', createUserForThirdPartySub, ERROR_CODES.VALUE.MISSING);
  }

  let existingUser: PublicUsersRow | undefined;

  if (appleSub !== undefined && appleSub !== null) {
    existingUser = await getPublicUserForAppleSub(databaseConnection, appleSub);
  }
  else if (googleSub !== undefined && googleSub !== null) {
    existingUser = await getPublicUserForGoogleSub(databaseConnection, googleSub);
  }
  else if (facebookSub !== undefined && facebookSub !== null) {
    existingUser = await getPublicUserForFacebookSub(databaseConnection, facebookSub);
  }

  if (existingUser !== undefined && existingUser !== null) {
    return existingUser.userId;
  }

  if (userEmail !== undefined && userEmail !== null) {
    const emailRows = await databaseQuery<RowDataPacket[]>(
      databaseConnection,
      'SELECT userId FROM users WHERE userEmail = ?',
      [formatEmail(userEmail)],
    );
    if (emailRows.length > 0) {
      throw new HoundError('User email already in use', createUserForThirdPartySub, ERROR_CODES.USER.EMAIL_IN_USE);
    }
  }

  const userId = hash(appleSub ?? googleSub ?? facebookSub ?? crypto.randomUUID());

  const promises = [
    databaseQuery(
      databaseConnection,
      `INSERT INTO users
          (
            userId,
            appleSub, googleSub, facebookSub,
            userAppAccountToken,
            userEmail, userEmailVerified,
            userFirstName, userLastName,
            userAccountCreationDate,
            userLatestRequestDate
            )
            VALUES (
              ?,
              ?, ?, ?,
              ?,
              ?, ?,
              ?, ?,
              UTC_TIMESTAMP(3),
              UTC_TIMESTAMP(3)
              )`,
      [
        userId,
        formatUnknownString(appleSub, LENGTH.USER.IDENTIFIER), googleSub, formatUnknownString(facebookSub, LENGTH.USER.IDENTIFIER),
        crypto.randomUUID(),
        formatEmail(userEmail), userEmailVerified,
        formatUnknownString(userFirstName, LENGTH.USER.FIRST_NAME), formatUnknownString(userLastName, LENGTH.USER.LAST_NAME),
        // none, default value
        // none, default value
      ],
    ),
    databaseQuery(
      databaseConnection,
      `INSERT INTO userConfiguration
                (
                userId,
                userNotificationToken,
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
                userConfigurationSilentModeStartHour, userConfigurationSilentModeEndHour,
                userConfigurationSilentModeStartMinute, userConfigurationSilentModeEndMinute,
                userConfigurationIs24HourTime
                ) 
                VALUES (
                  ?,
                  ?,
                  ?,
                  ?,
                  ?,
                  ?,
                  ?,
                  ?,
                  ?,
                  ?,
                  ?,
                  ?,
                  ?,
                  ?,
                  ?,
                  ?, ?,
                  ?, ?,
                  ?
                  ) `,
      [
        userId,
        formatUnknownString(userNotificationToken, LENGTH.USER.NOTIFICATION_TOKEN),
        userConfiguration.userConfigurationIsNotificationEnabled,
        userConfiguration.userConfigurationIsLoudNotificationEnabled,
        userConfiguration.userConfigurationIsLogNotificationEnabled,
        userConfiguration.userConfigurationIsReminderNotificationEnabled,
        userConfiguration.userConfigurationMeasurementSystem,
        userConfiguration.userConfigurationInterfaceStyle,
        userConfiguration.userConfigurationIsHapticsEnabled,
        userConfiguration.userConfigurationUsesDeviceTimeZone,
        formatUnknownString(userConfiguration.userConfigurationUserTimeZone, LENGTH.TIME_ZONE),
        formatUnknownString(userConfiguration.userConfigurationDeviceTimeZone, LENGTH.TIME_ZONE),
        userConfiguration.userConfigurationSnoozeLength,
        userConfiguration.userConfigurationNotificationSound,
        userConfiguration.userConfigurationIsSilentModeEnabled,
        userConfiguration.userConfigurationSilentModeStartHour, userConfiguration.userConfigurationSilentModeEndHour,
        userConfiguration.userConfigurationSilentModeStartMinute, userConfiguration.userConfigurationSilentModeEndMinute,
        userConfiguration.userConfigurationIs24HourTime,
      ],
    )];

  await Promise.all(promises);

  return userId;
}

export { createUserForThirdPartySub };
