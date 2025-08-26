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
        UserDefaults.standard.set(UserConfiguration.userNotificationToken, forKey: Constant.Key.userNotificationToken.rawValue)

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

        if let interfaceStyleInt = UserDefaults.standard.value(forKey: Constant.Key.userConfigurationInterfaceStyle.rawValue).decodeAsInt() {
            UserConfiguration.interfaceStyle = UIUserInterfaceStyle(rawValue: interfaceStyleInt) ?? UserConfiguration.interfaceStyle
        }
        if let measurementSystemInt = UserDefaults.standard.value(forKey: Constant.Key.userConfigurationMeasurementSystem.rawValue).decodeAsInt() {
            UserConfiguration.measurementSystem = MeasurementSystem(rawValue: measurementSystemInt) ?? UserConfiguration.measurementSystem
        }
        UserConfiguration.isHapticsEnabled = UserDefaults.standard.value(forKey: Constant.Key.userConfigurationIsHapticsEnabled.rawValue).decodeAsBool() ?? UserConfiguration.isHapticsEnabled
        UserConfiguration.usesDeviceTimeZone = UserDefaults.standard.value(forKey: Constant.Key.userConfigurationUsesDeviceTimeZone.rawValue).decodeAsBool() ?? UserConfiguration.usesDeviceTimeZone
        UserConfiguration.userTimeZone = {
            if let str = UserDefaults.standard.value(forKey: Constant.Key.userConfigurationUserTimeZone.rawValue).decodeAsString() {
                return TimeZone(identifier: str)
            }
            return nil
        }() ?? UserConfiguration.userTimeZone
        UserConfiguration.userNotificationToken = UserDefaults.standard.value(forKey: Constant.Key.userNotificationToken.rawValue).decodeAsString()

        UserConfiguration.snoozeLength = UserDefaults.standard.value(forKey: Constant.Key.userConfigurationSnoozeLength.rawValue).decodeAsDouble() ?? UserConfiguration.snoozeLength

        UserConfiguration.isNotificationEnabled = UserDefaults.standard.value(forKey: Constant.Key.userConfigurationIsNotificationEnabled.rawValue).decodeAsBool() ?? UserConfiguration.isNotificationEnabled
        UserConfiguration.isLoudNotificationEnabled = UserDefaults.standard.value(forKey: Constant.Key.userConfigurationIsLoudNotificationEnabled.rawValue).decodeAsBool() ?? UserConfiguration.isLoudNotificationEnabled
        UserConfiguration.isLogNotificationEnabled = UserDefaults.standard.value(forKey: Constant.Key.userConfigurationIsLogNotificationEnabled.rawValue).decodeAsBool() ?? UserConfiguration.isLogNotificationEnabled
        UserConfiguration.isReminderNotificationEnabled = UserDefaults.standard.value(forKey: Constant.Key.userConfigurationIsReminderNotificationEnabled.rawValue).decodeAsBool() ?? UserConfiguration.isReminderNotificationEnabled
        if let notificationSoundString = UserDefaults.standard.value(forKey: Constant.Key.userConfigurationNotificationSound.rawValue).decodeAsString() {
            UserConfiguration.notificationSound = NotificationSound(rawValue: notificationSoundString) ?? UserConfiguration.notificationSound
        }

        UserConfiguration.isSilentModeEnabled = UserDefaults.standard.value(forKey: Constant.Key.userConfigurationIsSilentModeEnabled.rawValue).decodeAsBool() ?? UserConfiguration.isSilentModeEnabled
        UserConfiguration.silentModeStartHour = UserDefaults.standard.value(forKey: Constant.Key.userConfigurationSilentModeStartHour.rawValue).decodeAsInt() ?? UserConfiguration.silentModeStartHour
        UserConfiguration.silentModeEndHour = UserDefaults.standard.value(forKey: Constant.Key.userConfigurationSilentModeEndHour.rawValue).decodeAsInt() ?? UserConfiguration.silentModeEndHour
        UserConfiguration.silentModeStartMinute = UserDefaults.standard.value(forKey: Constant.Key.userConfigurationSilentModeStartMinute.rawValue).decodeAsInt() ?? UserConfiguration.silentModeStartMinute
        UserConfiguration.silentModeEndMinute = UserDefaults.standard.value(forKey: Constant.Key.userConfigurationSilentModeEndMinute.rawValue).decodeAsInt() ?? UserConfiguration.silentModeEndMinute
    }

    static func reset() {
        UserConfiguration.interfaceStyle = defaultInterfaceStyle
        UserConfiguration.measurementSystem = defaultMeasurementSystem
        UserConfiguration.isHapticsEnabled = defaultIsHapticsEnabled
        UserConfiguration.usesDeviceTimeZone = defaultUsesDeviceTimeZone
        UserConfiguration.userTimeZone = defaultUserTimeZone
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

    private static var defaultIsHapticsEnabled: Bool = true
    static var isHapticsEnabled: Bool = defaultIsHapticsEnabled

    private static var defaultUsesDeviceTimeZone: Bool = true
    static var usesDeviceTimeZone: Bool = defaultUsesDeviceTimeZone {
        didSet {
            if oldValue != usesDeviceTimeZone {
                NotificationCenter.default.post(name: .didUpdateUserTimeZone, object: nil)
            }
        }
    }

    private static var defaultUserTimeZone: TimeZone?
    static var userTimeZone: TimeZone? = defaultUserTimeZone {
        didSet {
            if oldValue != userTimeZone {
                NotificationCenter.default.post(name: .didUpdateUserTimeZone, object: nil)
            }
        }
    }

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

    static var userNotificationToken: String?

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
