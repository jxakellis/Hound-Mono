//
//  UserConfiguration.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/7/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

/// Configuration that is local to the app only. If the app is reinstalled then this data should be pulled down from the cloud
final class UserConfiguration: UserDefaultPersistable {
    // MARK: - UserDefaultPersistable

    static func persist() {
        UserDefaults.standard.set(UserConfiguration.interfaceStyle.rawValue, forKey: Constant.Key.userConfigurationInterfaceStyle.rawValue)
        UserDefaults.standard.set(UserConfiguration.measurementSystem.rawValue, forKey: Constant.Key.userConfigurationMeasurementSystem.rawValue)
        UserDefaults.standard.set(UserConfiguration.isHapticsEnabled, forKey: Constant.Key.userConfigurationIsHapticsEnabled.rawValue)
        UserDefaults.standard.set(UserConfiguration.usesDeviceTimeZone, forKey: Constant.Key.userConfigurationUsesDeviceTimeZone.rawValue)
        UserDefaults.standard.set(UserConfiguration.userTimeZone?.identifier, forKey: Constant.Key.userConfigurationUserTimeZone.rawValue)
        UserDefaults.standard.set(UserConfiguration.is24HourTime, forKey: Constant.Key.userConfigurationIs24HourTime.rawValue)
        UserDefaults.standard.set(UserConfiguration.userNotificationToken, forKey: Constant.Key.userNotificationToken.rawValue)
        UserDefaults.standard.set(UserConfiguration.snoozeLength, forKey: Constant.Key.userConfigurationSnoozeLength.rawValue)

        UserDefaults.standard.set(UserConfiguration.notificationSound.rawValue, forKey: Constant.Key.userConfigurationNotificationSound.rawValue)

        UserDefaults.standard.set(UserConfiguration.isNotificationEnabled, forKey: Constant.Key.userConfigurationIsNotificationEnabled.rawValue)
        UserDefaults.standard.set(UserConfiguration.isLoudNotificationEnabled, forKey: Constant.Key.userConfigurationIsLoudNotificationEnabled.rawValue)
        UserDefaults.standard.set(UserConfiguration.isLogNotificationEnabled, forKey: Constant.Key.userConfigurationIsLogNotificationEnabled.rawValue)
        UserDefaults.standard.set(UserConfiguration.isReminderNotificationEnabled, forKey: Constant.Key.userConfigurationIsReminderNotificationEnabled.rawValue)

        UserDefaults.standard.set(UserConfiguration.isSilentModeEnabled, forKey: Constant.Key.userConfigurationIsSilentModeEnabled.rawValue)
        UserDefaults.standard.set(UserConfiguration.silentModeStartHour, forKey: Constant.Key.userConfigurationSilentModeStartHour.rawValue)
        UserDefaults.standard.set(UserConfiguration.silentModeEndHour, forKey: Constant.Key.userConfigurationSilentModeEndHour.rawValue)
        UserDefaults.standard.set(UserConfiguration.silentModeStartMinute, forKey: Constant.Key.userConfigurationSilentModeStartMinute.rawValue)
        UserDefaults.standard.set(UserConfiguration.silentModeEndMinute, forKey: Constant.Key.userConfigurationSilentModeEndMinute.rawValue)
    }

    static func retrieve() {
        // NOTE: User Configuration is stored on the Hound server and retrieved synced. However, if the user is in offline mode, they will need these values. Therefore, use local storage as a second backup for these values

        if let any = UserDefaults.standard.object(forKey: Constant.Key.userConfigurationInterfaceStyle.rawValue) {
            if let intVal = any as? Int, let style = UIUserInterfaceStyle(rawValue: intVal) {
                UserConfiguration.interfaceStyle = style
            }
            else {
                HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: Failed to decode interfaceStyle from UserDefaults")
            }
        }
        else {
            HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: No data found for interfaceStyle in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.userConfigurationMeasurementSystem.rawValue) {
            if let intVal = any as? Int, let system = MeasurementSystem(rawValue: intVal) {
                UserConfiguration.measurementSystem = system
            }
            else {
                HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: Failed to decode measurementSystem from UserDefaults")
            }
        }
        else {
            HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: No data found for measurementSystem in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.userConfigurationIsHapticsEnabled.rawValue) {
            if let boolVal = any as? Bool {
                UserConfiguration.isHapticsEnabled = boolVal
            }
            else {
                HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: isHapticsEnabled exists but is not a Bool")
            }
        }
        else {
            HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: No data found for isHapticsEnabled in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.userConfigurationUsesDeviceTimeZone.rawValue) {
            if let boolVal = any as? Bool {
                UserConfiguration.usesDeviceTimeZone = boolVal
            }
            else {
                HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: usesDeviceTimeZone exists but is not a Bool")
            }
        }
        else {
            HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: No data found for usesDeviceTimeZone in UserDefaults")
        }

        UserConfiguration.userTimeZone = {
            if let any = UserDefaults.standard.object(forKey: Constant.Key.userConfigurationUserTimeZone.rawValue) {
                if let str = any as? String, let tz = TimeZone(identifier: str) {
                    return tz
                }
                HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: Failed to decode userTimeZone from UserDefaults")
            }
            else {
                HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: No data found for userTimeZone in UserDefaults")
            }
            return nil
        }() ?? UserConfiguration.userTimeZone

        if let any = UserDefaults.standard.object(forKey: Constant.Key.userConfigurationIs24HourTime.rawValue) {
            if let boolVal = any as? Bool {
                UserConfiguration.is24HourTime = boolVal
            }
            else {
                HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: is24HourTime exists but is not a Bool")
            }
        }
        else {
            HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: No data found for is24HourTime in UserDefaults")
        }
        
        if let tokenAny = UserDefaults.standard.object(forKey: Constant.Key.userNotificationToken.rawValue) {
            if let token = tokenAny as? String {
                UserConfiguration.userNotificationToken = token
            }
            else {
                HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: Failed to decode userNotificationToken from UserDefaults")
            }
        }
        else {
            HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: No data found for userNotificationToken in UserDefaults")
        }

        if let snoozeAny = UserDefaults.standard.object(forKey: Constant.Key.userConfigurationSnoozeLength.rawValue) {
            if let dbl = snoozeAny as? Double {
                UserConfiguration.snoozeLength = dbl
            }
            else {
                HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: snoozeLength exists but is not a Double")
            }
        }
        else {
            HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: No data found for snoozeLength in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.userConfigurationIsNotificationEnabled.rawValue) {
            if let boolVal = any as? Bool {
                UserConfiguration.isNotificationEnabled = boolVal
            }
            else {
                HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: isNotificationEnabled exists but is not a Bool")
            }
        }
        else {
            HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: No data found for isNotificationEnabled in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.userConfigurationIsLoudNotificationEnabled.rawValue) {
            if let boolVal = any as? Bool {
                UserConfiguration.isLoudNotificationEnabled = boolVal
            }
            else {
                HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: isLoudNotificationEnabled exists but is not a Bool")
            }
        }
        else {
            HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: No data found for isLoudNotificationEnabled in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.userConfigurationIsLogNotificationEnabled.rawValue) {
            if let boolVal = any as? Bool {
                UserConfiguration.isLogNotificationEnabled = boolVal
            }
            else {
                HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: isLogNotificationEnabled exists but is not a Bool")
            }
        }
        else {
            HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: No data found for isLogNotificationEnabled in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.userConfigurationIsReminderNotificationEnabled.rawValue) {
            if let boolVal = any as? Bool {
                UserConfiguration.isReminderNotificationEnabled = boolVal
            }
            else {
                HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: isReminderNotificationEnabled exists but is not a Bool")
            }
        }
        else {
            HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: No data found for isReminderNotificationEnabled in UserDefaults")
        }

        if let soundAny = UserDefaults.standard.object(forKey: Constant.Key.userConfigurationNotificationSound.rawValue) {
            if let str = soundAny as? String, let sound = NotificationSound(rawValue: str) {
                UserConfiguration.notificationSound = sound
            }
            else {
                HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: Failed to decode notificationSound from UserDefaults")
            }
        }
        else {
            HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: No data found for notificationSound in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.userConfigurationIsSilentModeEnabled.rawValue) {
            if let boolVal = any as? Bool {
                UserConfiguration.isSilentModeEnabled = boolVal
            }
            else {
                HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: isSilentModeEnabled exists but is not a Bool")
            }
        }
        else {
            HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: No data found for isSilentModeEnabled in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.userConfigurationSilentModeStartHour.rawValue) {
            if let intVal = any as? Int {
                UserConfiguration.silentModeStartHour = intVal
            }
            else {
                HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: silentModeStartHour exists but is not an Int")
            }
        }
        else {
            HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: No data found for silentModeStartHour in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.userConfigurationSilentModeEndHour.rawValue) {
            if let intVal = any as? Int {
                UserConfiguration.silentModeEndHour = intVal
            }
            else {
                HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: silentModeEndHour exists but is not an Int")
            }
        }
        else {
            HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: No data found for silentModeEndHour in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.userConfigurationSilentModeStartMinute.rawValue) {
            if let intVal = any as? Int {
                UserConfiguration.silentModeStartMinute = intVal
            }
            else {
                HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: silentModeStartMinute exists but is not an Int")
            }
        }
        else {
            HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: No data found for silentModeStartMinute in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.userConfigurationSilentModeEndMinute.rawValue) {
            if let intVal = any as? Int {
                UserConfiguration.silentModeEndMinute = intVal
            }
            else {
                HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: silentModeEndMinute exists but is not an Int")
            }
        }
        else {
            HoundLogger.DataStore.Configuration.user.error("UserConfiguration.retrieve: No data found for silentModeEndMinute in UserDefaults")
        }
    }

    static func reset() {
        HoundLogger.DataStore.Configuration.user.debug("UserConfiguration.reset: Resetting")
        UserConfiguration.interfaceStyle = defaultInterfaceStyle
        UserConfiguration.measurementSystem = defaultMeasurementSystem
        UserConfiguration.isHapticsEnabled = defaultIsHapticsEnabled
        UserConfiguration.usesDeviceTimeZone = defaultUsesDeviceTimeZone
        UserConfiguration.userTimeZone = defaultUserTimeZone
        UserConfiguration.is24HourTime = defaultIs24HourTime
        UserConfiguration.userNotificationToken = nil
        UserConfiguration.snoozeLength = defaultSnoozeLength

        UserConfiguration.isNotificationEnabled = defaultIsNotificationEnabled
        UserConfiguration.isLoudNotificationEnabled = defaultIsLoudNotificationEnabled
        UserConfiguration.isLogNotificationEnabled = defaultIsLogNotificationEnabled
        UserConfiguration.isReminderNotificationEnabled = defaultIsReminderNotificationEnabled
        UserConfiguration.notificationSound = defaultNotificationSound

        UserConfiguration.isSilentModeEnabled = defaultIsSilentModeEnabled
        UserConfiguration.silentModeStartHour = defaultSilentModeStartHour
        UserConfiguration.silentModeEndHour = defaultSilentModeEndHour
        UserConfiguration.silentModeStartMinute = defaultSilentModeStartMinute
        UserConfiguration.silentModeEndMinute = defaultSilentModeEndMinute
    }

    // MARK: - Main

    /// If OfflineModeManager.shared.shouldUpdateUser is false, sets the UserConfiguration values equal to all the values found in the body.
    static func setup(fromBody body: JSONResponseBody) {
        // This is a unique edge case. If the user updated their UserConfiguration (while offline), then terminates Hound, then re-opens Hound, the first thing the app will do is a get request to the Hound server. This would overwrite the user's local changes. Therefore, don't overwrite these changes.
        guard OfflineModeManager.shared.shouldUpdateUser == false else { return }

        if let interfaceStyleInt = body[Constant.Key.userConfigurationInterfaceStyle.rawValue].decodeAsInt(), let interfaceStyle = UIUserInterfaceStyle(rawValue: interfaceStyleInt) {
            self.interfaceStyle = interfaceStyle
        }
        if let measurementSystemInt = body[Constant.Key.userConfigurationMeasurementSystem.rawValue].decodeAsInt(), let measurementSystem = MeasurementSystem(rawValue: measurementSystemInt) {
            self.measurementSystem = measurementSystem
        }
        if let isHapticsEnabled = body[Constant.Key.userConfigurationIsHapticsEnabled.rawValue]?.decodeAsBool() {
            self.isHapticsEnabled = isHapticsEnabled
        }
        if let usesDeviceTimeZone = body[Constant.Key.userConfigurationUsesDeviceTimeZone.rawValue]?.decodeAsBool() {
            self.usesDeviceTimeZone = usesDeviceTimeZone
        }
        if let userTimeZone = body[Constant.Key.userConfigurationUserTimeZone.rawValue].decodeAsString() {
            self.userTimeZone = TimeZone(identifier: userTimeZone)
        }
        if let is24HourTime = body[Constant.Key.userConfigurationIs24HourTime.rawValue]?.decodeAsBool() {
                   self.is24HourTime = is24HourTime
               }
        if let snoozeLength = body[Constant.Key.userConfigurationSnoozeLength.rawValue]?.decodeAsDouble() {
            self.snoozeLength = snoozeLength
        }
        if let isNotificationEnabled = body[Constant.Key.userConfigurationIsNotificationEnabled.rawValue]?.decodeAsBool() {
            self.isNotificationEnabled = isNotificationEnabled
        }
        if let isLoudNotificationEnabled = body[Constant.Key.userConfigurationIsLoudNotificationEnabled.rawValue]?.decodeAsBool() {
            self.isLoudNotificationEnabled = isLoudNotificationEnabled
        }
        if let isLogNotificationEnabled = body[Constant.Key.userConfigurationIsLogNotificationEnabled.rawValue]?.decodeAsBool() {
            self.isLogNotificationEnabled = isLogNotificationEnabled
        }
        if let isReminderNotificationEnabled = body[Constant.Key.userConfigurationIsReminderNotificationEnabled.rawValue]?.decodeAsBool() {
            self.isReminderNotificationEnabled = isReminderNotificationEnabled
        }
        if let notificationSoundString = body[Constant.Key.userConfigurationNotificationSound.rawValue].decodeAsString(), let notificationSound = NotificationSound(rawValue: notificationSoundString) {
            self.notificationSound = notificationSound
        }
        if let userNotificationToken = body[Constant.Key.userNotificationToken.rawValue].decodeAsString() {
            self.userNotificationToken = userNotificationToken
        }

        if let isSilentModeEnabled = body[Constant.Key.userConfigurationIsSilentModeEnabled.rawValue]?.decodeAsBool() {
            self.isSilentModeEnabled = isSilentModeEnabled
        }
        if let silentModeStartHour = body[Constant.Key.userConfigurationSilentModeStartHour.rawValue].decodeAsInt() {
            self.silentModeStartHour = silentModeStartHour
        }
        if let silentModeEndHour = body[Constant.Key.userConfigurationSilentModeEndHour.rawValue].decodeAsInt() {
            self.silentModeEndHour = silentModeEndHour
        }
        if let silentModeStartMinute = body[Constant.Key.userConfigurationSilentModeStartMinute.rawValue].decodeAsInt() {
            self.silentModeStartMinute = silentModeStartMinute
        }
        if let silentModeEndMinute = body[Constant.Key.userConfigurationSilentModeEndMinute.rawValue].decodeAsInt() {
            self.silentModeEndMinute = silentModeEndMinute
        }
    }

    // MARK: - In-App Appearance Related

    private static var defaultInterfaceStyle: UIUserInterfaceStyle = .unspecified
    static var interfaceStyle: UIUserInterfaceStyle = defaultInterfaceStyle {
        didSet {
            NotificationCenter.default.post(name: .didUpdateUserInterfaceStyle, object: nil)
        }
    }

    private static var defaultMeasurementSystem: MeasurementSystem = {
        if #available(iOS 16, *) {
            switch Locale.current.measurementSystem {
            case .metric:
                return .metric
            case .us:
                return .imperial
            case .uk:
                return .metric
            default:
                return .metric
            }
        }
        else {
            return Locale.current.usesMetricSystem ? .metric : .imperial
        }
    }()

    static var measurementSystem: MeasurementSystem = defaultMeasurementSystem
    
    private static var defaultIs24HourTime: Bool = false
    static var is24HourTime: Bool = defaultIs24HourTime

    private static var defaultIsHapticsEnabled: Bool = true
    static var isHapticsEnabled: Bool = defaultIsHapticsEnabled

    private static var defaultUsesDeviceTimeZone: Bool = true
    static var usesDeviceTimeZone: Bool = defaultUsesDeviceTimeZone

    private static var defaultUserTimeZone: TimeZone?
    static var userTimeZone: TimeZone? = defaultUserTimeZone

    static var deviceTimeZone: TimeZone {
        TimeZone.autoupdatingCurrent
    }

    /// If usesTimeZone is true, this simply returns the device timeZone. Otherwise, it attempts to use the userTimeZone (possibly configured) to load the TZ
    static var timeZone: TimeZone {
        return usesDeviceTimeZone ? deviceTimeZone : userTimeZone ?? deviceTimeZone
    }

    // MARK: - Alarm Timing Related

    private static var defaultSnoozeLength: Double = .init(60 * 5)
    static var snoozeLength: Double = defaultSnoozeLength

    // MARK: - iOS Notification Related

    static var userNotificationToken: String? {
        didSet {
            guard let userNotificationToken else { return }
            let clampedToken = userNotificationToken.clamped(toLength: Constant.Length.User.notificationToken)
            guard clampedToken != userNotificationToken else { return }
            self.userNotificationToken = clampedToken
        }
    }

    private static var defaultIsNotificationEnabled: Bool = false
    static var isNotificationEnabled: Bool = defaultIsNotificationEnabled

    private static var defaultIsLoudNotificationEnabled: Bool = false
    static var isLoudNotificationEnabled: Bool = defaultIsLoudNotificationEnabled

    private static var defaultIsLogNotificationEnabled: Bool = true
    static var isLogNotificationEnabled: Bool = defaultIsLogNotificationEnabled

    private static var defaultIsReminderNotificationEnabled: Bool = true
    static var isReminderNotificationEnabled: Bool = defaultIsReminderNotificationEnabled

    private static var defaultNotificationSound: NotificationSound = .radar
    static var notificationSound: NotificationSound = defaultNotificationSound

    private static var defaultIsSilentModeEnabled: Bool = false
    static var isSilentModeEnabled: Bool = defaultIsSilentModeEnabled

    private static var defaultSilentModeStartHour: Int = 22 // 10 PM
    static var silentModeStartHour: Int = defaultSilentModeStartHour

    private static var defaultSilentModeEndHour: Int = 5 // 5 AM
    static var silentModeEndHour: Int = defaultSilentModeEndHour

    private static var defaultSilentModeStartMinute: Int = 0
    static var silentModeStartMinute: Int = defaultSilentModeStartMinute

    private static var defaultSilentModeEndMinute: Int = 0
    static var silentModeEndMinute: Int = defaultSilentModeEndMinute
}

extension UserConfiguration {
    // MARK: - Request

    /// Returns an array literal of the user configurations's properties. This is suitable to be used as the JSON body for a HTTP request
    static func createBody(addingOntoBody: JSONRequestBody?) -> JSONRequestBody {
        var body: JSONRequestBody = addingOntoBody ?? [:]

        body[Constant.Key.userConfigurationInterfaceStyle.rawValue] = .int(UserConfiguration.interfaceStyle.rawValue)
        body[Constant.Key.userConfigurationMeasurementSystem.rawValue] = .int(UserConfiguration.measurementSystem.rawValue)
        body[Constant.Key.userConfigurationIsHapticsEnabled.rawValue] = .bool(UserConfiguration.isHapticsEnabled)
        body[Constant.Key.userConfigurationUsesDeviceTimeZone.rawValue] = .bool(UserConfiguration.usesDeviceTimeZone)
        body[Constant.Key.userConfigurationUserTimeZone.rawValue] = .string(UserConfiguration.userTimeZone?.identifier)
        body[Constant.Key.userConfigurationDeviceTimeZone.rawValue] = .string(UserConfiguration.deviceTimeZone.identifier)
        body[Constant.Key.userConfigurationIs24HourTime.rawValue] = .bool(UserConfiguration.is24HourTime)

        body[Constant.Key.userConfigurationSnoozeLength.rawValue] = .double(UserConfiguration.snoozeLength)

        body[Constant.Key.userConfigurationIsNotificationEnabled.rawValue] = .bool(UserConfiguration.isNotificationEnabled)
        body[Constant.Key.userConfigurationIsLoudNotificationEnabled.rawValue] = .bool(UserConfiguration.isLoudNotificationEnabled)
        body[Constant.Key.userConfigurationIsLogNotificationEnabled.rawValue] = .bool(UserConfiguration.isLogNotificationEnabled)
        body[Constant.Key.userConfigurationIsReminderNotificationEnabled.rawValue] = .bool(UserConfiguration.isReminderNotificationEnabled)
        body[Constant.Key.userConfigurationNotificationSound.rawValue] = .string(UserConfiguration.notificationSound.rawValue)

        body[Constant.Key.userConfigurationIsSilentModeEnabled.rawValue] = .bool(UserConfiguration.isSilentModeEnabled)
        body[Constant.Key.userConfigurationSilentModeStartHour.rawValue] = .int(UserConfiguration.silentModeStartHour)
        body[Constant.Key.userConfigurationSilentModeEndHour.rawValue] = .int(UserConfiguration.silentModeEndHour)
        body[Constant.Key.userConfigurationSilentModeStartMinute.rawValue] = .int(UserConfiguration.silentModeStartMinute)
        body[Constant.Key.userConfigurationSilentModeEndMinute.rawValue] = .int(UserConfiguration.silentModeEndMinute)
        body[Constant.Key.userNotificationToken.rawValue] = .string(UserConfiguration.userNotificationToken)
        return body
    }
}
