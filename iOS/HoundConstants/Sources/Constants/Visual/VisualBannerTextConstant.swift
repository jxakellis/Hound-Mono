//
//  VisualBannerTextConstant.swift
//  HoundConstants
//
//  Created by Jonathan Xakellis on 9/15/25.
//

import UIKit

extension Constant.Visual {
    public enum BannerText {
        // MARK: - .success (banner style)

        public static let successPurchasedSubscriptionTitle = "Welcome to Hound+"
        public static let successPurchasedSubscriptionSubtitle = "Dive into the full Hound experience with your family. Enjoy!"

        public static let successRestoreTransactionsTitle = "Transactions Back on Track"
        public static let successRestoreTransactionsSubtitle = "We've retrieved all your past Hound purchases. Enjoy!"

        public static let successRedownloadDataTitle = "Data Re-barked and Ready"
        public static let successRedownloadDataSubtitle = "Your pets, reminders, and logs have been redownloaded from the Hound server and are up-to-date"

        public static let successRefreshRemindersTitle = successRedownloadDataTitle
        public static let successRefreshRemindersSubtitle = "Your pets, reminders, and logs are now up-to-date"

        public static let successRefreshLogsTitle = successRedownloadDataTitle
        public static let successRefreshLogsSubtitle = successRefreshRemindersSubtitle

        public static let successRefreshFamilyTitle = "Family Fur-ever Refreshed"
        public static let successRefreshFamilySubtitle = "Your family is now up-to-date"

        public static let copiedToClipboardTitle = "Copied to Clipboard ✂️"
        public static var copiedToClipboardSubtitle: String {
            UIPasteboard.general.string ?? ""
        }

        public static let surveyFeedbackAppExperienceTitle = "Your Bark, Our Command! 📣"
        public static let surveyFeedbackAppExperienceSubtitle = "Thanks for sharing! We're listening and committed to enhancing your Hound experience"

        public static let automationActivatedTitle = "Automation Activated ⚡️"
        public static func automationActivatedSubtitle(
            reminderName: String,
            dogName: String,
            relativeText: String,
            absoluteText: String
        ) -> String {
            "Created \(reminderName) for \(dogName)\n\nIt'll go off \(relativeText) at \(absoluteText)"
        }

        public static let automationsActivatedTitle = "Automations Activated ⚡️"
        public static func automationsActivatedSubtitle(
            reminderCount: Int,
            reminderName: String,
            dogName: String,
            relativeText: String,
            absoluteText: String
        ) -> String {
            let reminderWord = reminderCount == 1 ? "reminder" : "reminders"
            return "Multiple automations ran and created \(reminderCount) follow-up \(reminderWord)\n\nNext up: \(reminderName) for \(dogName) goes off \(relativeText) at \(absoluteText)"
        }

        // MARK: - .info (banner style)

        public static let houndUpdatedTitle: String = "Fresh Paws on the Block! 🐾"
        public static func houndUpdatedSubtitle(appVersion: String) -> String {
            "Tap here to check v\(appVersion)!"
        }

        public static let infoEnteredOfflineModeTitle = "Switched to Offline Mode"
        public static let infoEnteredOfflineModeSubtitle = "Hang tight! We'll sync your data once you're back online"

        public static let infoRedownloadOnHoldTitle = "Your Updates, Coming Up!"
        public static let infoRedownloadOnHoldSubtitle = "Hang tight! We'll redownload the latest on your pets as soon as we reconnect to the Hound servers"

        public static let infoRefreshOnHoldTitle = "Your Updates, Coming Up!"
        public static let infoRefreshOnHoldSubtitle = "Hang tight! We'll fetch the latest on your pets as soon as we reconnect to the Hound servers"

        public static let infoProcessingSubscriptionTitle = "Purchase Still Fetching 🐾"
        public static let infoProcessingSubscriptionSubtitle = "We're confirming your subscription with Apple. We'll update this page once everything is ready"

        public static let outdatedAppVersionTitle = "Update Available 🐾"
        public static func outdatedAppVersionSubtitle(
            latestAppVersion: String?
        ) -> String {
            let latest = latestAppVersion ?? "?"
            return "Tap here to fetch v\(latest)"
        }

        // MARK: - .danger (banner style)

        public static let noCameraTitle = "Camera Needed for Snaps 📷"
        public static let noCameraSubtitle = "Enable camera access to capture moments with your pet"

        public static let errorAlertTitle = "Uh-oh! We sniffed out an issue 🐾"

        public static let notificationsDisabledTitle = "Heads Up! Notifications Disabled 🔕"
        public static let notificationsDisabledSubtitle = "To enable notifications go to Settings -> Notifications -> Hound and enable \"Allow Notifications\""

        public static let invalidLockedFamilyShareTitle = "Family Sharing Gate Locked 🔒"
        public static let invalidLockedFamilyShareSubtitle = "Currently, your Hound family is locked, preventing new users from joining. In order to share your family, please unlock it and retry"

        public static let liveActivitiesUnsupportedOsTitle = "Update iOS to Enable Live Activities"
        public static let liveActivitiesUnsupportedOsSubtitle = "Install iOS 16.2 or later to see your activity live while Hound is closed"

        public static let liveActivitiesDisabledTitle = "Turn On Live Activities"
        public static let liveActivitiesDisabledSubtitle = "Enable Live Activities in both Apps > Hound & Settings > Face ID & Passcode to see your activity live while Hound is closed"

        public static let liveActivitiesUnavailableTitle = "Live Activity Couldn't Start"
        public static let liveActivitiesUnavailableSubtitle = "Your activity is live in Hound. Enable Live Activities in both Apps > Hound & Settings > Face ID & Passcode to see your activity live while Hound is closed"

        public static let notFamilyHeadInvalidPermissionTitle = "Paws Off! Permission Needed 🚫"
        public static let notFamilyHeadInvalidPermissionSubtitle = "Only the family head can modify your family's subscription. Please contact them to complete this action"

        // MARK: .warning (banner style)

        public static let noEditNotificationSettingsTitle = "Heads Up!"
        public static let noEditNotificationSettingsSubtitle = "Notifications are turned off, so you'll need to enable them before you can make any changes"

        public static let noEditTriggerResultRemindersTitle = "Heads Up!"
        public static let noEditTriggerResultRemindersSubtitle = "Reminders created by automations can't be edited (only deleted)"

        public static func noAddMoreRemindersTitle(maximumNumberOfReminders: Int) -> String {
            "Heads up! Maximum of \(maximumNumberOfReminders) reminder\(maximumNumberOfReminders == 1 ? "" : "s") per pet 🛑"
        }
        public static let noAddMoreRemindersSubtitle: String = "Please remove an existing reminder before trying to add a new one. NOTE: Reminders created by automations do not count towards this limit"

        public static func noAddMoreTriggersTitle(maximumNumberOfTriggers: Int) -> String {
            "Heads up! Maximum of \(maximumNumberOfTriggers) automation\(maximumNumberOfTriggers == 1 ? "" : "s") per pet 🛑"
        }
        public static let noAddMoreTriggersSubtitle: String = "Please remove an existing trigger before trying to add a new one"
    }
}
