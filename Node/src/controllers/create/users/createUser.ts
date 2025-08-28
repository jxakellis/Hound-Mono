import crypto from 'crypto';

import { type Queryable, type RowDataPacket, databaseQuery } from '../../../main/database/databaseQuery.js';
import { hash } from '../../../main/format/hash.js';

import { getPublicUserForSub, getPublicUserForUserIdentifier } from '../../get/users/getUser.js';
import { type UserConfigurationRow } from '../../../main/types/rows/UserConfigurationRow.js';
import { formatEmail, formatUnknownString } from '../../../main/format/formatObject.js';
import { ERROR_CODES, HoundError } from '../../../main/config/errors.js';
import type { PublicUsersRow } from '../../../main/types/rows/UsersRow.js';
import { LENGTH } from '../../../main/config/constants.js';

async function createUserForUserIdentifierOrSub(
  databaseConnection: Queryable,
  userConfiguration: UserConfigurationRow,
  userEmailVerified: boolean,
  userIdentifier?: string,
  sub?: string,
  userEmail?: string,
  userFirstName?: string,
  userLastName?: string,
  userNotificationToken?: string,
): Promise<string> {
  if (userIdentifier !== undefined && sub !== undefined) {
    throw new HoundError('Only one of userIdentifier or sub must be provided', createUserForUserIdentifierOrSub, ERROR_CODES.VALUE.MISSING);
  }

  let existingUser: PublicUsersRow | undefined;

  if (userIdentifier !== undefined) {
    existingUser = await getPublicUserForUserIdentifier(databaseConnection, userIdentifier) ?? await getPublicUserForUserIdentifier(databaseConnection, hash(userIdentifier));
  }
  else if (sub !== undefined) {
    existingUser = await getPublicUserForSub(databaseConnection, sub);
  }

  if (existingUser !== undefined && existingUser !== null) {
    return existingUser.userId;
  }

  if (userEmail !== undefined) {
    const emailRows = await databaseQuery<RowDataPacket[]>(
      databaseConnection,
      'SELECT userId FROM users WHERE userEmail = ?',
      [formatEmail(userEmail)],
    );
    if (emailRows.length > 0) {
      throw new HoundError('User email already in use', createUserForUserIdentifierOrSub, ERROR_CODES.USER.EMAIL_IN_USE);
    }
  }

  // TODO API check that userIdentifier and sub (from apple) are the same. if theyre different then accounts wont link
  // TODO API need backwards compatibility from old hashed userIdentifier to new sub

  const userId = hash(userIdentifier ?? sub ?? crypto.randomUUID());

  const promises = [
    databaseQuery(
      databaseConnection,
      `INSERT INTO users
          (
            userId,
            userIdentifier, sub,
            userAppAccountToken,
            userEmail, userEmailVerified,
            userFirstName, userLastName,
            userAccountCreationDate,
            userLatestRequestDate
            )
            VALUES (
              ?,
              ?, ?,
              ?,
              ?, ?,
              ?, ?,
              UTC_TIMESTAMP(3),
              UTC_TIMESTAMP(3)
              )`,
      [
        userId,
        formatUnknownString(userIdentifier, LENGTH.USER.IDENTIFIER), sub,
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
                userConfigurationSilentModeStartHour,
                userConfigurationSilentModeEndHour,
                userConfigurationSilentModeStartMinute,
                userConfigurationSilentModeEndMinute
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
                  ?,
                  ?,
                  ?,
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
        userConfiguration.userConfigurationSilentModeStartHour,
        userConfiguration.userConfigurationSilentModeEndHour,
        userConfiguration.userConfigurationSilentModeStartMinute,
        userConfiguration.userConfigurationSilentModeEndMinute,
      ],
    )];

  await Promise.all(promises);

  return userId;
}

export { createUserForUserIdentifierOrSub };
