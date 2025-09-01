import { type Queryable, databaseQuery } from '../../../main/database/databaseQuery.js';
import { hash } from '../../../main/format/hash.js';
import { type UserConfigurationRow } from '../../../main/types/rows/UserConfigurationRow.js';

async function updateUserNotificationToken(
  databaseConnection: Queryable,
  userId: string,
  userNotificationToken?: string,
): Promise<void> {
  await databaseQuery(
    databaseConnection,
    `UPDATE userConfiguration
      SET userNotificationToken = ?
      WHERE userId = ?`,
    [userNotificationToken, userId],
  );
}

async function updateUserForUserId(
  databaseConnection: Queryable,
  userId: string,
  userConfiguration: Partial<UserConfigurationRow>,
  userNotificationToken?: string,
): Promise<number> {
  const {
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
  } = userConfiguration;

  const promises = [];
  if (userNotificationToken !== undefined && userNotificationToken !== null) {
    promises.push(updateUserNotificationToken(databaseConnection, userId, userNotificationToken));
  }
  if (userConfigurationIsNotificationEnabled !== undefined && userConfigurationIsNotificationEnabled !== null) {
    promises.push(databaseQuery(
      databaseConnection,
      `UPDATE userConfiguration
      SET userConfigurationIsNotificationEnabled = ?
      WHERE userId = ?`,
      [userConfigurationIsNotificationEnabled, userId],
    ));
  }
  if (userConfigurationIsLoudNotificationEnabled !== undefined && userConfigurationIsLoudNotificationEnabled !== null) {
    promises.push(databaseQuery(
      databaseConnection,
      `UPDATE userConfiguration
      SET userConfigurationIsLoudNotificationEnabled = ?
      WHERE userId = ?`,
      [userConfigurationIsLoudNotificationEnabled, userId],
    ));
  }
  if (userConfigurationIsLogNotificationEnabled !== undefined && userConfigurationIsLogNotificationEnabled !== null) {
    promises.push(databaseQuery(
      databaseConnection,
      `UPDATE userConfiguration
      SET userConfigurationIsLogNotificationEnabled = ?
      WHERE userId = ?`,
      [userConfigurationIsLogNotificationEnabled, userId],
    ));
  }
  if (userConfigurationIsReminderNotificationEnabled !== undefined && userConfigurationIsReminderNotificationEnabled !== null) {
    promises.push(databaseQuery(
      databaseConnection,
      `UPDATE userConfiguration
      SET userConfigurationIsReminderNotificationEnabled = ?
      WHERE userId = ?`,
      [userConfigurationIsReminderNotificationEnabled, userId],
    ));
  }
  if (userConfigurationMeasurementSystem !== undefined && userConfigurationMeasurementSystem !== null) {
    promises.push(databaseQuery(
      databaseConnection,
      `UPDATE userConfiguration
      SET userConfigurationMeasurementSystem = ?
      WHERE userId = ?`,
      [userConfigurationMeasurementSystem, userId],
    ));
  }
  if (userConfigurationInterfaceStyle !== undefined && userConfigurationInterfaceStyle !== null) {
    promises.push(databaseQuery(
      databaseConnection,
      `UPDATE userConfiguration
      SET userConfigurationInterfaceStyle = ?
      WHERE userId = ?`,
      [userConfigurationInterfaceStyle, userId],
    ));
  }
  if (userConfigurationIsHapticsEnabled !== undefined && userConfigurationIsHapticsEnabled !== null) {
    promises.push(databaseQuery(
      databaseConnection,
      `UPDATE userConfiguration
      SET userConfigurationIsHapticsEnabled = ?
      WHERE userId = ?`,
      [userConfigurationIsHapticsEnabled, userId],
    ));
  }
  if (userConfigurationUsesDeviceTimeZone !== undefined && userConfigurationUsesDeviceTimeZone !== null) {
    promises.push(databaseQuery(
      databaseConnection,
      `UPDATE userConfiguration
      SET userConfigurationUsesDeviceTimeZone = ?
      WHERE userId = ?`,
      [userConfigurationUsesDeviceTimeZone, userId],
    ));
  }
  if (userConfigurationUserTimeZone !== undefined && userConfigurationUserTimeZone !== null) {
    promises.push(databaseQuery(
      databaseConnection,
      `UPDATE userConfiguration
      SET userConfigurationUserTimeZone = ?
      WHERE userId = ?`,
      [userConfigurationUserTimeZone, userId],
    ));
  }
  if (userConfigurationDeviceTimeZone !== undefined && userConfigurationDeviceTimeZone !== null) {
    promises.push(databaseQuery(
      databaseConnection,
      `UPDATE userConfiguration
      SET userConfigurationDeviceTimeZone = ?
      WHERE userId = ?`,
      [userConfigurationDeviceTimeZone, userId],
    ));
  }
  if (userConfigurationSnoozeLength !== undefined && userConfigurationSnoozeLength !== null) {
    promises.push(databaseQuery(
      databaseConnection,
      `UPDATE userConfiguration
      SET userConfigurationSnoozeLength = ?
      WHERE userId = ?`,
      [userConfigurationSnoozeLength, userId],
    ));
  }
  if (userConfigurationNotificationSound !== undefined && userConfigurationNotificationSound !== null) {
    promises.push(databaseQuery(
      databaseConnection,
      `UPDATE userConfiguration
      SET userConfigurationNotificationSound = ?
      WHERE userId = ?`,
      [userConfigurationNotificationSound, userId],
    ));
  }
  if (userConfigurationIsSilentModeEnabled !== undefined && userConfigurationIsSilentModeEnabled !== null) {
    promises.push(databaseQuery(
      databaseConnection,
      `UPDATE userConfiguration
      SET userConfigurationIsSilentModeEnabled = ?
      WHERE userId = ?`,
      [userConfigurationIsSilentModeEnabled, userId],
    ));
  }
  if (userConfigurationSilentModeStartHour !== undefined && userConfigurationSilentModeStartHour !== null) {
    promises.push(databaseQuery(
      databaseConnection,
      `UPDATE userConfiguration
      SET userConfigurationSilentModeStartHour = ?
      WHERE userId = ?`,
      [userConfigurationSilentModeStartHour, userId],
    ));
  }
  if (userConfigurationSilentModeEndHour !== undefined && userConfigurationSilentModeEndHour !== null) {
    promises.push(databaseQuery(
      databaseConnection,
      `UPDATE userConfiguration
      SET userConfigurationSilentModeEndHour = ?
      WHERE userId = ?`,
      [userConfigurationSilentModeEndHour, userId],
    ));
  }
  if (userConfigurationSilentModeStartMinute !== undefined && userConfigurationSilentModeStartMinute !== null) {
    promises.push(databaseQuery(
      databaseConnection,
      `UPDATE userConfiguration
      SET userConfigurationSilentModeStartMinute = ?
      WHERE userId = ?`,
      [userConfigurationSilentModeStartMinute, userId],
    ));
  }
  if (userConfigurationSilentModeEndMinute !== undefined && userConfigurationSilentModeEndMinute !== null) {
    promises.push(databaseQuery(
      databaseConnection,
      `UPDATE userConfiguration
      SET userConfigurationSilentModeEndMinute = ?
      WHERE userId = ?`,
      [userConfigurationSilentModeEndMinute, userId],
    ));
  }
  if (userConfigurationIs24HourTime !== undefined && userConfigurationIs24HourTime !== null) {
    promises.push(databaseQuery(
      databaseConnection,
      `UPDATE userConfiguration
      SET userConfigurationIs24HourTime = ?
      WHERE userId = ?`,
      [userConfigurationIs24HourTime, userId],
    ));
  }

  const updateCount = promises.length;
  await Promise.all(promises);
  return updateCount;
}

/**
 * When users first made accounts, we hashed their appleSub then stored it.
 * However, this is unnecessary and prevents us from knowing their true Apple appleSub
 * If we receive a appleSub that is unhashed, we update our records.
 */
async function updateUserAppleSubIfHashed(
  databaseConnection: Queryable,
  unhashedAppleSub: string,
  hashedAppleSub: string,
): Promise<void> {
  // unhashedAppleSub: unhashed, 44-length apple identifier or 64-length sha-256 hash of apple identifier
  if (hash(unhashedAppleSub) !== hashedAppleSub) {
    return;
  }

  await databaseQuery(
    databaseConnection,
    `UPDATE users
    SET appleSub = ?
    WHERE appleSub = ?`,
    [unhashedAppleSub, hashedAppleSub],
  );
}

export { updateUserNotificationToken, updateUserForUserId, updateUserAppleSubIfHashed };
