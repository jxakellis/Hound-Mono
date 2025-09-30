//
//  LocalConfiguration.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/7/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import StoreKit
import UIKit

/// Configuration that is local to the app only. If the app is reinstalled then this data should be fresh
final class LocalConfiguration: UserDefaultPersistable {
    // MARK: - UserDefaultPersistable

    /// Persists all of the LocalConfiguration variables and the globalDogManager to the specified UserDefaults
    static func persist() {
        if let previousSynchronization = LocalConfiguration.previousDogManagerSynchronization {
            UserDefaults.standard.set(previousSynchronization, forKey: Constant.Key.previousDogManagerSynchronization.rawValue)
        }
        else {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.persist: previousDogManagerSynchronization is nil, cannot persist to UserDefaults")
        }

        if let dogManager = LocalConfiguration.globalDogManager {
            do {
                let dataDogManager = try NSKeyedArchiver.archivedData(withRootObject: dogManager, requiringSecureCoding: false)
                do {
                    try DiskStorageManager.shared.persist(.dogManager, data: dataDogManager)
                }
                catch {
                    HoundLogger.Storage.Configuration.local.error("LocalConfiguration.persist: Failed to persist dogManager to disk: \(error)")
                }
            }
            catch {
                HoundLogger.Storage.Configuration.local.error("LocalConfiguration.persist: Failed to persist dogManager with NSKeyedArchiver: \(error)")
            }
        }
        else {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.persist: globalDogManager is nil, cannot persist to disk")
        }
        do {
            let dataLocalPreviousLogCustomActionNames = try NSKeyedArchiver.archivedData(withRootObject: LocalConfiguration.localPreviousLogCustomActionNames, requiringSecureCoding: false)
            UserDefaults.standard.set(dataLocalPreviousLogCustomActionNames, forKey: Constant.Key.localPreviousLogCustomActionNames.rawValue)
        }
        catch {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.persist: Failed to persist localPreviousLogCustomActionNames with NSKeyedArchiver: \(error)")
        }
        do {
            let dataLocalPreviousReminderCustomActionNames = try NSKeyedArchiver.archivedData(withRootObject: LocalConfiguration.localPreviousReminderCustomActionNames, requiringSecureCoding: false)
            UserDefaults.standard.set(dataLocalPreviousReminderCustomActionNames, forKey: Constant.Key.localPreviousReminderCustomActionNames.rawValue)
        }
        catch {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.persist: Failed to persist localPreviousReminderCustomActionNames with NSKeyedArchiver: \(error)")
        }
        UserDefaults.standard.set(LocalConfiguration.localIsNotificationAuthorized, forKey: Constant.Key.localIsNotificationAuthorized.rawValue)
        UserDefaults.standard.set(LocalConfiguration.localPreviousDatesUserSurveyFeedbackAppExperienceRequested, forKey: Constant.Key.localPreviousDatesUserSurveyFeedbackAppExperienceRequested.rawValue)
        UserDefaults.standard.set(LocalConfiguration.localPreviousDatesUserSurveyFeedbackAppExperienceSubmitted, forKey: Constant.Key.localPreviousDatesUserSurveyFeedbackAppExperienceSubmitted.rawValue)
        persistPreviousDatesUserReviewRequested()
        let versionsRaw = LocalConfiguration.localAppVersionsWithReleaseNotesShown.map { $0.rawValue }
        UserDefaults.standard.set(versionsRaw, forKey: Constant.Key.localAppVersionsWithReleaseNotesShown.rawValue)
        let outdatedBannerVersionsRaw = LocalConfiguration.localAppVersionsWithOutdatedAppVersionBannerShown.map { $0.rawValue }
        UserDefaults.standard.set(outdatedBannerVersionsRaw, forKey: Constant.Key.localAppVersionsWithOutdatedAppVersionBannerShown.rawValue)
        persistLocalShownHintBubbleIdentifiers()
        persistLocalLogsDisplayMode()
        persistLocalHasUsedLiveActivity()
        UserDefaults.standard.set(LocalConfiguration.localHasCompletedHoundIntroductionViewController, forKey: Constant.Key.localHasCompletedHoundIntroductionViewController.rawValue)
        UserDefaults.standard.set(LocalConfiguration.localHasCompletedRemindersIntroductionViewController, forKey: Constant.Key.localHasCompletedRemindersIntroductionViewController.rawValue)
        UserDefaults.standard.set(LocalConfiguration.localHasCompletedFamilyUpgradeIntroductionViewController, forKey: Constant.Key.localHasCompletedFamilyUpgradeIntroductionViewController.rawValue)
        persistLatestAppVersion()
        persistOldestCompatibleAppVersionWithAPI()

        // Don't persist value. This is purposefully reset everytime the app reopens
        LocalConfiguration.localDateWhenAppLastEnteredBackground = Date()
    }

    /// Load all of the LocalConfiguration variables and the globalDogManager from the specified UserDefaults
    static func retrieve() {
        if let any = UserDefaults.standard.object(forKey: Constant.Key.previousDogManagerSynchronization.rawValue) {
            if let date = any as? Date {
                LocalConfiguration.previousDogManagerSynchronization = date
            }
            else {
                HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: previousDogManagerSynchronization exists but is not a Date")
            }
        }
        else {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: No data found for previousDogManagerSynchronization in UserDefaults")
        }

        func decodeDogManager(data: Data) -> DogManager? {
            if let dogManager = try? NSKeyedUnarchiver.unarchivedObject(ofClass: DogManager.self, from: data) {
                return dogManager
            }

            do {
                let unarchiver = try NSKeyedUnarchiver(forReadingFrom: data)
                unarchiver.requiresSecureCoding = false
                defer { unarchiver.finishDecoding() }

                if let dogManager = unarchiver.decodeObject(forKey: NSKeyedArchiveRootObjectKey) as? DogManager {
                    return dogManager
                }

                HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: Failed to unarchive dogManager")
            }
            catch {
                HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: Failed to unarchive dogManager: \(error)")
            }

            return nil
        }

        do {
            let dataDogManager = try DiskStorageManager.shared.retrieve(.dogManager)
            if let dogManager = decodeDogManager(data: dataDogManager) {
                LocalConfiguration.globalDogManager = dogManager
                AlarmsUpNextWidgetManager.shared.synchronize(dogManager: dogManager)
            }
            else {
                LocalConfiguration.resetDogManager()
            }
        }
        catch let storageError as DiskStorageManager.StorageError {
            HoundLogger.Storage.Configuration.local.error(storageError.logMessage(prefix: "LocalConfiguration.retrieve: dogManager"))
            switch storageError {
            case .dataNotFound:
                break
            default:
                LocalConfiguration.resetDogManager()
            }
        }
        catch {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: Failed to retrieve dogManager from disk: \(error)")
            LocalConfiguration.resetDogManager()
        }

        if let dataLocalPreviousLogCustomActionNames = UserDefaults.standard.data(forKey: Constant.Key.localPreviousLogCustomActionNames.rawValue) {
            if let decoded = try? NSKeyedUnarchiver.unarchivedObject(ofClasses: [NSArray.self, PreviousLogCustomActionName.self], from: dataLocalPreviousLogCustomActionNames) as? [PreviousLogCustomActionName] {
                LocalConfiguration.localPreviousLogCustomActionNames = decoded
            }
            else {
                do {
                    let unarchiver = try NSKeyedUnarchiver(forReadingFrom: dataLocalPreviousLogCustomActionNames)
                    unarchiver.requiresSecureCoding = false
                    if let decoded = unarchiver.decodeObject(forKey: NSKeyedArchiveRootObjectKey) as? [PreviousLogCustomActionName] {
                        LocalConfiguration.localPreviousLogCustomActionNames = decoded
                    }
                    else {
                        HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: Failed to unarchive localPreviousLogCustomActionNames")
                    }
                    unarchiver.finishDecoding()
                }
                catch {
                    HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: Failed to unarchive localPreviousLogCustomActionNames: \(error)")
                }
            }
        }
        else {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: No data found for localPreviousLogCustomActionNames in UserDefaults")
        }

        if let dataLocalPreviousReminderCustomActionNames = UserDefaults.standard.data(forKey: Constant.Key.localPreviousReminderCustomActionNames.rawValue) {
            if let decoded = try? NSKeyedUnarchiver.unarchivedObject(ofClasses: [NSArray.self, PreviousReminderCustomActionName.self], from: dataLocalPreviousReminderCustomActionNames) as? [PreviousReminderCustomActionName] {
                LocalConfiguration.localPreviousReminderCustomActionNames = decoded
            }
            else {
                do {
                    let unarchiver = try NSKeyedUnarchiver(forReadingFrom: dataLocalPreviousReminderCustomActionNames)
                    unarchiver.requiresSecureCoding = false
                    if let decoded = unarchiver.decodeObject(forKey: NSKeyedArchiveRootObjectKey) as? [PreviousReminderCustomActionName] {
                        LocalConfiguration.localPreviousReminderCustomActionNames = decoded
                    }
                    else {
                        HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: Failed to unarchive localPreviousReminderCustomActionNames")
                    }
                    unarchiver.finishDecoding()
                }
                catch {
                    HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: Failed to unarchive localPreviousReminderCustomActionNames: \(error)")
                }
            }
        }
        else {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: No data found for localPreviousReminderCustomActionNames in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.localIsNotificationAuthorized.rawValue) {
            if let boolVal = any as? Bool {
                LocalConfiguration.localIsNotificationAuthorized = boolVal
            }
            else {
                HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: localIsNotificationAuthorized exists but is not a Bool")
            }
        }
        else {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: No data found for localIsNotificationAuthorized in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.localPreviousDatesUserSurveyFeedbackAppExperienceRequested.rawValue) {
            if let dates = any as? [Date] {
                LocalConfiguration.localPreviousDatesUserSurveyFeedbackAppExperienceRequested = dates
            }
            else {
                HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: localPreviousDatesUserSurveyFeedbackAppExperienceRequested exists but is not a [Date]")
            }
        }
        else {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: No data found for localPreviousDatesUserSurveyFeedbackAppExperienceRequested in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.localPreviousDatesUserSurveyFeedbackAppExperienceSubmitted.rawValue) {
            if let dates = any as? [Date] {
                LocalConfiguration.localPreviousDatesUserSurveyFeedbackAppExperienceSubmitted = dates
            }
            else {
                HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: localPreviousDatesUserSurveyFeedbackAppExperienceSubmitted exists but is not a [Date]")
            }
        }
        else {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: No data found for localPreviousDatesUserSurveyFeedbackAppExperienceSubmitted in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.localPreviousDatesUserReviewRequested.rawValue) {
            if let dates = any as? [Date] {
                LocalConfiguration.localPreviousDatesUserReviewRequested = dates
            }
            else {
                HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: localPreviousDatesUserReviewRequested exists but is not a [Date]")
            }
        }
        else {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: No data found for localPreviousDatesUserReviewRequested in UserDefaults")
        }

        if let rawStringsAny = UserDefaults.standard.object(forKey: Constant.Key.localAppVersionsWithReleaseNotesShown.rawValue) {
            if let rawStrings = rawStringsAny as? [String] {
                LocalConfiguration.localAppVersionsWithReleaseNotesShown = rawStrings.map { AppVersion(from: $0) }
            }
            else {
                HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: localAppVersionsWithReleaseNotesShown exists but is not a [String]")
            }
        }
        else {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: No data found for localAppVersionsWithReleaseNotesShown in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.localAppVersionsWithOutdatedAppVersionBannerShown.rawValue) {
            if let rawStrings = any as? [String] {
                LocalConfiguration.localAppVersionsWithOutdatedAppVersionBannerShown = rawStrings.map { AppVersion(from: $0) }
            }
            else {
                HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: localAppVersionsWithOutdatedAppVersionBannerShown exists but is not a [String]")
            }
        }
        else {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: No data found for localAppVersionsWithOutdatedAppVersionBannerShown in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.localLogsDisplayMode.rawValue) {
            if let str = any as? String {
                if let mode = LogsDisplayMode(rawValue: str) {
                    LocalConfiguration.localLogsDisplayMode = mode
                }
                else {
                    LocalConfiguration.localLogsDisplayMode = .chronological
                    HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: localLogsDisplayMode exists but is not a valid LogsDisplayMode raw value")
                }
            }
            else {
                LocalConfiguration.localLogsDisplayMode = .chronological
                HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: localLogsDisplayMode exists but is not a String")
            }
        }
        else {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: No data found for localLogsDisplayMode in UserDefaults")
        }

        // before 4.3.0 we used "localShownInfoBubbleIdentifiers"
        if let any = UserDefaults.standard.object(forKey: Constant.Key.localShownHintBubbleIdentifiers.rawValue) ?? UserDefaults.standard.object(forKey: "localShownInfoBubbleIdentifiers") {
            if let ids = any as? [String] {
                LocalConfiguration.localShownHintBubbleIdentifiers = Set(ids)
            }
            else {
                HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: localShownHintBubbleIdentifiers exists but is not a [String]")
            }
        }
        else {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: No data found for localShownHintBubbleIdentifiers in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.localHasUsedLiveActivity.rawValue) {
            if let boolVal = any as? Bool {
                LocalConfiguration.localHasUsedLiveActivity = boolVal
            }
            else {
                HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: localHasUsedLiveActivity exists but is not a Bool")
            }
        }
        else {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: No data found for localHasUsedLiveActivity in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.localHasCompletedHoundIntroductionViewController.rawValue) {
            if let boolVal = any as? Bool {
                LocalConfiguration.localHasCompletedHoundIntroductionViewController = boolVal
            }
            else {
                HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: localHasCompletedHoundIntroductionViewController exists but is not a Bool")
            }
        }
        else {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: No data found for localHasCompletedHoundIntroductionViewController in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.localHasCompletedRemindersIntroductionViewController.rawValue) {
            if let boolVal = any as? Bool {
                LocalConfiguration.localHasCompletedRemindersIntroductionViewController = boolVal
            }
            else {
                HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: localHasCompletedRemindersIntroductionViewController exists but is not a Bool")
            }
        }
        else {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: No data found for localHasCompletedRemindersIntroductionViewController in UserDefaults")
        }

        // Before 4.0.0 "localHasCompletedFamilyUpgradeIntroductionViewController" was "localHasCompletedSettingsFamilyIntroductionViewController"
        if let legacyValue = UserDefaults.standard.value(forKey: "localHasCompletedSettingsFamilyIntroductionViewController").decodeAsBool() {
            UserDefaults.standard.set(legacyValue, forKey: Constant.Key.localHasCompletedFamilyUpgradeIntroductionViewController.rawValue)
            UserDefaults.standard.removeObject(forKey: "localHasCompletedSettingsFamilyIntroductionViewController")
        }
        if let any = UserDefaults.standard.object(forKey: Constant.Key.localHasCompletedFamilyUpgradeIntroductionViewController.rawValue) {
            if let boolVal = any as? Bool {
                LocalConfiguration.localHasCompletedFamilyUpgradeIntroductionViewController = boolVal
            }
            else {
                HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: localHasCompletedFamilyUpgradeIntroductionViewController exists but is not a Bool")
            }
        }
        else {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: No data found for localHasCompletedFamilyUpgradeIntroductionViewController in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.latestAppVersion.rawValue) {
            if let str = any as? String {
                LocalConfiguration.latestAppVersion = str
            }
            else {
                HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: Failed to decode latestAppVersion from UserDefaults")
            }
        }
        else {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: No data found for latestAppVersion in UserDefaults")
        }

        if let any = UserDefaults.standard.object(forKey: Constant.Key.oldestCompatibleAppVersionWithAPI.rawValue) {
            if let str = any as? String {
                LocalConfiguration.oldestCompatibleAppVersionWithAPI = str
            }
            else {
                HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: Failed to decode oldestCompatibleAppVersionWithAPI from UserDefaults")
            }
        }
        else {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.retrieve: No data found for oldestCompatibleAppVersionWithAPI in UserDefaults")
        }
    }

    static func reset() {
        HoundLogger.Storage.Configuration.local.debug("LocalConfiguration.reset: Resetting")
        resetDogManager()
        LocalConfiguration.localPreviousLogCustomActionNames = []
        LocalConfiguration.localPreviousReminderCustomActionNames = []
        LocalConfiguration.localShownHintBubbleIdentifiers = []
        LocalConfiguration.localLogsDisplayMode = .chronological
        LocalConfiguration.localHasUsedLiveActivity = false
        // these values need to remain persisted through all versions/accounts
//        LocalConfiguration.localIsNotificationAuthorized
//        LocalConfiguration.localPreviousDatesUserSurveyFeedbackAppExperienceRequested
//        LocalConfiguration.localPreviousDatesUserSurveyFeedbackAppExperienceSubmitted
//        LocalConfiguration.localAppVersionsWithReleaseNotesShown
//        LocalConfiguration.localAppVersionsWithOutdatedAppVersionBannerShown
        LocalConfiguration.localHasCompletedHoundIntroductionViewController = false
        LocalConfiguration.localHasCompletedRemindersIntroductionViewController = false
        LocalConfiguration.localHasCompletedFamilyUpgradeIntroductionViewController = false
        LocalConfiguration.latestAppVersion = nil
        LocalConfiguration.oldestCompatibleAppVersionWithAPI = nil

        UserDefaults.standard.removeObject(forKey: Constant.Key.localPreviousLogCustomActionNames.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.localPreviousReminderCustomActionNames.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.localHasCompletedHoundIntroductionViewController.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.localHasCompletedRemindersIntroductionViewController.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.localHasCompletedFamilyUpgradeIntroductionViewController.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.localShownHintBubbleIdentifiers.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.localLogsDisplayMode.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.localHasUsedLiveActivity.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.liveActivityCurrentSession.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.liveActivityLastCompletedSession.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.latestAppVersion.rawValue)
        UserDefaults.standard.removeObject(forKey: Constant.Key.oldestCompatibleAppVersionWithAPI.rawValue)
    }

    static func resetDogManager() {
        HoundLogger.Storage.Configuration.local.debug("LocalConfiguration.resetDogManager: Resetting")
        LocalConfiguration.previousDogManagerSynchronization = nil
        LocalConfiguration.globalDogManager = nil
        UserDefaults.standard.removeObject(forKey: Constant.Key.previousDogManagerSynchronization.rawValue)
        // Before 4.3.0, stored these properties in UserDefaults
        UserDefaults.standard.removeObject(forKey: "dogManager")

        do {
            try DiskStorageManager.shared.remove(.dogManager)
        }
        catch let storageError as DiskStorageManager.StorageError {
            switch storageError {
            case .dataNotFound:
                break
            default:
                HoundLogger.Storage.Configuration.local.error(storageError.logMessage(prefix: "LocalConfiguration.resetDogManager"))
            }
        }
        catch {
            HoundLogger.Storage.Configuration.local.error("LocalConfiguration.resetDogManager: Failed to remove dogManager from disk: \(error)")
        }

        if LiveActivityManager.shared.isActive {
            LiveActivityManager.shared.cancel()
        }

        AlarmsUpNextWidgetManager.shared.synchronize(dogManager: nil)
        OfflineModeManager.reset()
    }

    // MARK: Sync Related

    /// For our first every dogManager sync, we want to retrieve ever dog, reminder, and log (which can be a LOT of data as accounts accumlate logs over the years). To get everything the family has ever added, we set our last sync as far back in time as it will go. This will retrieve everything
    static var previousDogManagerSynchronization: Date?
    static var globalDogManager: DogManager?

    // MARK: Log Related

    /// An array storing the logCustomActionName input by the user. If the user selects a log as 'Custom' then puts in a custom name, it will be tracked here.
    static var localPreviousLogCustomActionNames: [PreviousLogCustomActionName] = []

    /// Add the custom log action name to the stored array of localPreviousLogCustomActionNames. If it is already present, then nothing changes, otherwise override the oldest one
    static func addLogCustomAction(logActionType: LogActionType, logCustomActionName: String) {
        // make sure its a valid custom type
        guard logActionType.allowsCustom else { return }

        // make sure the name actually contains something
        guard logCustomActionName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false else { return }

        // Remove any identical records to this, as we want these to all be unique
        localPreviousLogCustomActionNames.removeAll { previousLogCustomActionName in
            previousLogCustomActionName.logActionTypeId == logActionType.logActionTypeId && previousLogCustomActionName.logCustomActionName == logCustomActionName
        }

        // Re-add at beginning of array
        localPreviousLogCustomActionNames.insert(
            PreviousLogCustomActionName(
                logActionTypeId: logActionType.logActionTypeId,
                logCustomActionName: logCustomActionName
            ),
            at: 0
        )

        // check to see if we are over capacity for this specific action type
        var countForType = 0
        for (index, element) in localPreviousLogCustomActionNames.enumerated().reversed() where element.logActionTypeId == logActionType.logActionTypeId {
            countForType += 1
            if countForType > PreviousLogCustomActionName.maxStored {
                localPreviousLogCustomActionNames.remove(at: index)
            }
        }
    }

    // MARK: Reminder Related

    /// An array storing the localPreviousReminderCustomActionNames input by the user. If the user selects a reminder as 'Custom' then puts in a custom name, it will be tracked here.
    static var localPreviousReminderCustomActionNames: [PreviousReminderCustomActionName] = []

    /// Add the custom reminder action name to the stored array of localPreviousReminderCustomActionNames. If it is already present, then nothing changes, otherwise override the oldest one
    static func addReminderCustomAction(reminderActionType: ReminderActionType, reminderCustomActionName: String) {
        // make sure its a valid custom type
        guard reminderActionType.allowsCustom else { return }

        // make sure the name actually contains something
        guard reminderCustomActionName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false else { return }

        // Remove any identical records to this, as we want these to all be unique
        localPreviousReminderCustomActionNames.removeAll { previousReminderCustomActionName in
            previousReminderCustomActionName.reminderActionTypeId == reminderActionType.reminderActionTypeId && previousReminderCustomActionName.reminderCustomActionName == reminderCustomActionName
        }

        // Re-add at beginning of array
        localPreviousReminderCustomActionNames.insert(
            PreviousReminderCustomActionName(
                reminderActionTypeId: reminderActionType.reminderActionTypeId,
                reminderCustomActionName: reminderCustomActionName
            ),
            at: 0
        )

        // check to see if we are over capacity for this specific action type
        var countForType = 0
        for (index, element) in localPreviousReminderCustomActionNames.enumerated().reversed() where element.reminderActionTypeId == reminderActionType.reminderActionTypeId {
            countForType += 1
            if countForType > PreviousReminderCustomActionName.maxStored {
                localPreviousReminderCustomActionNames.remove(at: index)
            }
        }
    }

    // MARK: iOS Notification Related

    static var localIsNotificationAuthorized: Bool = false

    // MARK: Alert Related

    /// Used to track when the user was last asked to give survey feedback on their experience with Hound. We add a Date() to the array by default to signify when the app was installed (or the update for this feature was installed)
    static var localPreviousDatesUserSurveyFeedbackAppExperienceRequested: [Date] = []

    /// Used to track when the user last provided the survey feedback on their experience with Hound
    static var localPreviousDatesUserSurveyFeedbackAppExperienceSubmitted: [Date] = []

    /// Used to track when the user was shown Apple's request review pop-up that allows the user to one to five star Hound
    static var localPreviousDatesUserReviewRequested: [Date] = []
    /// It is important to persist this value to memory immediately. Apple keeps track of when we ask the user for a rate review and we must keep accurate track. But, if Hound crashes before we can save an updated value of localPreviousDatesUserReviewRequested, then our value and Apple's true value is mismatched.
    static func persistPreviousDatesUserReviewRequested() {
        UserDefaults.standard.set(LocalConfiguration.localPreviousDatesUserReviewRequested, forKey: Constant.Key.localPreviousDatesUserReviewRequested.rawValue)
    }

    /// Keeps track of what Hound versions the release notes have been shown for. For example, if we show the release notes for Hound 2.0.0, then we will store 2.0.0 in the array. This makes sure the release notes are only shown once for a given update
    static var localAppVersionsWithReleaseNotesShown: [AppVersion] = []

    /// Keeps track of what app versions the outdated app version banner has been shown for. If we show the
    /// banner to update to 2.0.0, then 2.0.0 will be stored so we only prompt once per version
    static var localAppVersionsWithOutdatedAppVersionBannerShown: [AppVersion] = []

    /// Identifiers of info bubbles already shown to the user so they are not repeated
    static var localShownHintBubbleIdentifiers: Set<String> = []
    /// Persist shown info bubble identifiers immediately so hints are not repeated if the app exits unexpectedly.
    static func persistLocalShownHintBubbleIdentifiers() {
        UserDefaults.standard.set(Array(LocalConfiguration.localShownHintBubbleIdentifiers), forKey: Constant.Key.localShownHintBubbleIdentifiers.rawValue)
    }

    /// Preferred presentation for the logs experience timeline control.
    static var localLogsDisplayMode: LogsDisplayMode = .chronological
    /// Persist the logs display mode so the logs tab restores the user's preference.
    static func persistLocalLogsDisplayMode() {
        UserDefaults.standard.set(LocalConfiguration.localLogsDisplayMode.rawValue, forKey: Constant.Key.localLogsDisplayMode.rawValue)
    }

    /// The latest app version according to the server. Used to determine if a new version is available (doesnt necessarily mean device is outdated)
    static var latestAppVersion: String?
    /// Persist latest app version once retrieved from the server for future comparisons.
    static func persistLatestAppVersion() {
        UserDefaults.standard.set(LocalConfiguration.latestAppVersion, forKey: Constant.Key.latestAppVersion.rawValue)
    }

    /// The oldest app version that remains compatible with the server. Used to explain why an update is required.
    static var oldestCompatibleAppVersionWithAPI: String?
    /// Persist the oldest compatible app version for future messaging.
    static func persistOldestCompatibleAppVersionWithAPI() {
        UserDefaults.standard.set(LocalConfiguration.oldestCompatibleAppVersionWithAPI, forKey: Constant.Key.oldestCompatibleAppVersionWithAPI.rawValue)
    }

    /// Tracks if the user has started a live activity before.
    static var localHasUsedLiveActivity: Bool = false
    /// Persist live activity usage immediately to ensure hints respect usage even if the app exits unexpectedly.
    static func persistLocalHasUsedLiveActivity() {
        UserDefaults.standard.set(LocalConfiguration.localHasUsedLiveActivity, forKey: Constant.Key.localHasUsedLiveActivity.rawValue)
    }

    // MARK: Dev Tools

    /// Tracks if dev tools have been unlocked during the current app session. This value is not persisted
    /// and resets whenever the app restarts.
    static var localDevToolsUnlocked: Bool = false

    /// Keeps track of if the user has viewed AND completed the family introduction view controller (which helps the user setup their first dog)
    static var localHasCompletedHoundIntroductionViewController: Bool = false

    /// Keeps track of if the user has viewed AND completed the reminders introduction view controller (which helps the user setup their first reminders)
    static var localHasCompletedRemindersIntroductionViewController: Bool = false

    /// Keeps track of if the user has viewed AND completed the settings family introduction view controller (which helps notify the user of their family limits)
    static var localHasCompletedFamilyUpgradeIntroductionViewController: Bool = false

    /// Everytime Hound is restarted and entering from a terminated state, this value is set to Date(). Then when the app closes, it is set to Date() again. If Hound is closed for more than a certain time frame, using this variable to track how long it was closed, then we do certain actions, e.g. refresh the dog manager for new updates.
    static var localDateWhenAppLastEnteredBackground: Date = .init()
}
