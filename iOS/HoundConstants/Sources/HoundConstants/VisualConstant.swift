//
//  View Tag swift
//  Hound
//
//  Created by Jonathan Xakellis on 4/6/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

public enum VisualConstant {
    public enum ViewTag {
        // reserve lower bound of tag for potential use within app. tags will never reach anywhere near the upper bound of this reserved range but it costs nothing to reserve some tags.
        
        public static let weekdayEnabled = 1_000_000_004
        public static let weekdayDisabled = 1_000_000_005
        public static let serverSyncViewControllerRetryLogin = 1_000_000_006
        public static let serverSyncViewControllerGoToLoginPage = 1_000_000_007
    }
    
    public enum Font {
        // MARK: Header Labels
        
        public static let megaHeaderLabel = UIFont.systemFont(ofSize: 47.5, weight: .bold)
        
        public static let primaryHeaderLabel = UIFont.systemFont(ofSize: 35.0, weight: .bold)
        
        public static let secondaryHeaderLabel = UIFont.systemFont(ofSize: 25.0, weight: .medium)
        public static let emphasizedSecondaryHeaderLabel = UIFont.systemFont(ofSize: 25.0, weight: .semibold)
        
        public static let tertiaryHeaderLabel = UIFont.systemFont(ofSize: 21.5, weight: .regular)
        public static let emphasizedTertiaryHeaderLabel = UIFont.systemFont(ofSize: 21.5, weight: .semibold)
        
        // MARK: Regular Labels
        
        public static let primaryRegularLabel = UIFont.systemFont(ofSize: 19.0, weight: .regular)
        public static let emphasizedPrimaryRegularLabel = UIFont.systemFont(ofSize: 19.0, weight: .semibold)
        
        public static let weakSecondaryRegularLabel = UIFont.systemFont(ofSize: 17.0, weight: .light)
        public static let secondaryRegularLabel = UIFont.systemFont(ofSize: 17.0, weight: .regular)
        public static let emphasizedSecondaryRegularLabel = UIFont.systemFont(ofSize: 17.0, weight: .semibold)
        
        public static let tertiaryRegularLabel = UIFont.systemFont(ofSize: 15.5, weight: .regular)
        public static let emphasizedTertiaryRegularLabel = UIFont.systemFont(ofSize: 15.5, weight: .semibold)
        
        // MARK: Description Labels
        
        public static let secondaryColorDescLabel = UIFont.systemFont(ofSize: 15.5, weight: .light)
        public static let emphasizedSecondaryColorDescLabel = UIFont.systemFont(ofSize: 15.5, weight: .semibold)
        
        public static let tertiaryColorDescLabel = UIFont.systemFont(ofSize: 15.5, weight: .regular)
        public static let emphasizedTertiaryColorDescLabel = UIFont.systemFont(ofSize: 15.5, weight: .semibold)
        
        // MARK: Buttons
        
        public static let regularButton = UIFont.systemFont(ofSize: 26.25, weight: .semibold)
        public static let smallButton = UIFont.systemFont(ofSize: 22.5, weight: .medium)
        
        // MARK: Badge
        
        public static let badgeLabel = UIFont.systemFont(ofSize: 12.5, weight: .bold)
    }
    
    public enum Layer {
        public static let defaultCornerRadius = 10.0
        public static let imageCoveringViewCornerRadius = 27.5
    }
    
    public enum BannerText {
        // MARK: - .success (banner style)
        
        public static let successPurchasedSubscriptionTitle = "Welcome to Hound+"
        public static let successPurchasedSubscriptionSubtitle = "Dive into the full Hound experience with your family. Enjoy!"
        
        public static let successRestoreTransactionsTitle = "Transactions Back on Track"
        public static let successRestoreTransactionsSubtitle = "We've retrieved all your past Hound purchases. Enjoy!"
        
        public static let successRedownloadDataTitle = "Data Re-barked and Ready"
        public static let successRedownloadDataSubtitle = "Your dogs, reminders, and logs have been redownloaded from the Hound server and are up-to-date"
        
        public static let successRefreshRemindersTitle = successRedownloadDataTitle
        public static let successRefreshRemindersSubtitle = "Your dogs, reminders, and logs are now up-to-date"
        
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
        
        // MARK: - .info (banner style)
        
        public static let houndUpdatedTitle: String = "Fresh Paws on the Block! 🐾"
        public static func houndUpdatedSubtitle(appVersion: String) -> String {
            "Tap here to check v\(appVersion)!"
        }
        
        public static let infoEnteredOfflineModeTitle = "Switched to Offline Mode"
        public static let infoEnteredOfflineModeSubtitle = "Hang tight! We'll sync your data as soon as we reconnect to the Hound servers"
        
        public static let infoRedownloadOnHoldTitle = "Your Updates, Coming Up!"
        public static let infoRedownloadOnHoldSubtitle = "Hang tight! We'll redownload the latest on your pups as soon as we reconnect to the Hound servers"
        
        public static let infoRefreshOnHoldTitle = "Your Updates, Coming Up!"
        public static let infoRefreshOnHoldSubtitle = "Hang tight! We'll fetch the latest on your pups as soon as we reconnect to the Hound servers"
        
        public static let outdatedAppVersionTitle = "Update Available 🐾"
        public static func outdatedAppVersionSubtitle(latestAppVersion: String?) -> String {
            let latest = latestAppVersion ?? "?"
            return "Version \(latest) is ready. Tap here to fetch the latest treats!"
        }
        
        // MARK: - .danger (banner style)
        
        public static let noCameraTitle = "Camera Needed for Snaps 📷"
        public static let noCameraSubtitle = "Enable camera access to capture moments with your pup"
        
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
            "Heads up! Maximum of \(maximumNumberOfReminders) reminder\(maximumNumberOfReminders == 1 ? "" : "s") per dog 🛑"
        }
        public static let noAddMoreRemindersSubtitle: String = "Please remove an existing reminder before trying to add a new one. NOTE: Reminders created by automations do not count towards this limit."
        
        public static func noAddMoreTriggersTitle(maximumNumberOfTriggers: Int) -> String {
            "Heads up! Maximum of \(maximumNumberOfTriggers) automation\(maximumNumberOfTriggers == 1 ? "" : "s") per dog 🛑"
        }
        public static let noAddMoreTriggersSubtitle: String = "Please remove an existing trigger before trying to add a new one."
    }
    
    public enum Text {
        public static let unknownText = "Unknown ⚠️"
        public static let unknownName = "Missing Name"
        public static let unknownEmail = "Missing Email"
        public static let unknownUserId = "Missing User ID"
        public static let unknownHash = "0123456789012345678901234567890123456789012345678901234567890123"
        public static let unknownUUID: UUID = .init(uuidString: "00000000-0000-4000-8000-000000000000")! // swiftlint:disable:this force_unwrapping
    }
    
    public enum InfoBubble {
        /// Delay between presenting an info bubble trigger and showing the bubble.
        public static let showDelay: TimeInterval = 0.4
    }
    
    public enum Animation {
        public static let moveMultipleElements = 0.3
        public static let showMultipleElements = 0.3
        public static let hideMultipleElements = 0.2
        /// Duration after selecting a ui element. For example: toggling weekday(s) for a weekly reminder or setCustomSelected for a drop down table view cell
        public static let selectSingleElement = 0.125
        public static let showOrHideSingleElement = 0.15
        public static let showOrHideAlert = 0.35
        /// Fraction of alert animation used for the initial fade
        public static let alertFadeFraction = 0.6
        /// Default damping ratio for subtle spring animations
        public static let defaultSpringDamping = 0.85
        /// Default initial velocity for subtle spring animations
        public static let defaultSpringVelocity = 0.0
        /// Default scale applied to slightly overshoot a view before returning to identity.
        public static let defaultOvershootScale = 1.05
        /// Default scale applied to slightly undershoot a view before returning to identity.
        public static let defaultUndershootScale = 0.95
    }
}
