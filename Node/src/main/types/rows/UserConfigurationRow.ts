const userConfigurationColumns = `
uc.userNotificationToken,
uc.userConfigurationIsNotificationEnabled,
uc.userConfigurationIsLoudNotificationEnabled, 
uc.userConfigurationIsLogNotificationEnabled,
uc.userConfigurationInterfaceStyle,
uc.userConfigurationIsHapticsEnabled,
uc.userConfigurationUsesDeviceTimeZone,
uc.userConfigurationUserTimeZone,
uc.userConfigurationDeviceTimeZone,
uc.userConfigurationMeasurementSystem,
uc.userConfigurationSnoozeLength, 
uc.userConfigurationNotificationSound,
uc.userConfigurationIsReminderNotificationEnabled,
uc.userConfigurationIsSilentModeEnabled,
uc.userConfigurationSilentModeStartHour, 
uc.userConfigurationSilentModeEndHour,
uc.userConfigurationSilentModeStartMinute,
uc.userConfigurationSilentModeEndMinute,
uc.userConfigurationIs24HourTime
`;

type UserConfigurationRow = {
    // NOTE: database booleans (tinyint(1)) are returned as 0 or 1 numbers, not booleans. therefore, we have to use number instead of boolean
    userNotificationToken: string | null | undefined
    userConfigurationIsNotificationEnabled: number
    userConfigurationIsLoudNotificationEnabled: number
    userConfigurationIsLogNotificationEnabled: number
    userConfigurationIsReminderNotificationEnabled: number
    userConfigurationInterfaceStyle: number
    userConfigurationIsHapticsEnabled: number
    userConfigurationUsesDeviceTimeZone: number
    userConfigurationUserTimeZone: string | null | undefined
    userConfigurationDeviceTimeZone: string
    userConfigurationMeasurementSystem: number
    userConfigurationSnoozeLength: number
    userConfigurationNotificationSound: string
    userConfigurationIsSilentModeEnabled: number
    userConfigurationSilentModeStartHour: number
    userConfigurationSilentModeEndHour: number
    userConfigurationSilentModeStartMinute: number
    userConfigurationSilentModeEndMinute: number
    userConfigurationIs24HourTime: number
};

export {
  type UserConfigurationRow, userConfigurationColumns,
};
