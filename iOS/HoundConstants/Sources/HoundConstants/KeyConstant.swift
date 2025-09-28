//
//  Key Constants.swift
//  HoundConstants
//
//  Created by Jonathan Xakellis on 9/21/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

extension Constant {
    public enum Key: String {
        // MARK: API Response Body
        
        case requestId
        
        case data
        case id
        case row
        case rows
        
        case error
        case message
        case code
        case sourceFunctions
        
        // MARK: Authentication
        
        case idToken
        case accessToken
        case refreshToken
        case signInMethod
        case accessTokenExpiration
        
        // MARK: Family Information
        
        case familyHeadUserId
        case familyId
        case familyCode
        case familyKickUserId
        case familyActiveSubscription
        case familyMembers
        case previousFamilyMembers
        
        // MARK: User Information
        
        case userId
        case userAppAccountToken
        case userEmail
        case userFirstName
        case userLastName
        
        // MARK: User Configuration
        
        case previousDogManagerSynchronization
        
        case userNotificationToken
        
        case userConfigurationInterfaceStyle
        case userConfigurationIsHapticsEnabled
        case userConfigurationMeasurementSystem
        
        case userConfigurationUsesDeviceTimeZone
        case userConfigurationUserTimeZone
        case userConfigurationDeviceTimeZone
        
        case userConfigurationSnoozeLength
        
        case userConfigurationIsNotificationEnabled
        case userConfigurationIsLoudNotificationEnabled
        case userConfigurationIsLogNotificationEnabled
        case userConfigurationIsReminderNotificationEnabled
        case userConfigurationNotificationSound
        
        case userConfigurationIsSilentModeEnabled
        case userConfigurationSilentModeStartHour
        case userConfigurationSilentModeEndHour
        case userConfigurationSilentModeStartMinute
        case userConfigurationSilentModeEndMinute
        case userConfigurationIs24HourTime
        
        // MARK: App Store Purchase
        
        case userPurchasedProduct
        case userPurchasedProductFromSubscriptionGroup20965379
        
        case appStoreReceiptURL
        case transactionId
        case productId
        case purchaseDate
        case expiresDate
        case numberOfFamilyMembers
        case isActive
        case autoRenewStatus
        case autoRenewProductId
        
        // MARK: Offline Sync Components
        
        case offlineModeComponents
        case offlineModeComponentsInitialAttemptedSyncDate
        case offlineModeComponentsInitialCreationDate
        
        case offlineModeDeletedObjectDeletedDate
        
        case offlineModeManager
        case offlineModeManagerShouldUpdateUser
        case offlineModeManagerShouldGetUser
        case offlineModeManagerShouldGetFamily
        case offlineModeManagerShouldGetDogManager
        case offlineModeManagerOfflineModeDeletedObjects
        
        // MARK: Dog Manager
        
        case dogs
        
        // MARK: Dog
        
        case dogLogs
        case dogReminders
        case dogTriggers
        
        case dogId
        case dogUUID
        case dogName
        
        case dogBirthday
        case dogSex
        case dogMicrochip
        case dogLicenseNumber
        case dogNotes
        case dogContacts
        
        case dogCreated
        case dogCreatedBy
        case dogLastModified
        case dogLastModifiedBy
        case dogIsDeleted
        
        // MARK: DogContact
        
        case contactId
        case contactUUID
        case contactTypeId
        case contactName
        case contactPolicyNumber
        case contactAddress1
        case contactAddress2
        case contactCity
        case contactState
        case contactZip
        case contactPhone
        case contactEmail
        case contactWebsite
        case contactNotes
        case contactCreated
        case contactCreatedBy
        case contactLastModified
        case contactLastModifiedBy
        case contactIsDeleted
        
        // MARK: DogContactType
        
        case policyNumberEnabled
        case addressEnabled
        case phoneEnabled
        case emailEnabled
        case websiteEnabled
        case notesEnabled
        case dogContactType
        
        // MARK: Log
        
        case logId
        case logUUID
        case logActionTypeId
        case logCustomActionName
        case logStartDate
        case logEndDate
        case logNote
        case logUnitTypeId
        case logNumberOfLogUnits
        case logCreatedByReminderUUID
        case logCreated
        case logCreatedBy
        case logLastModified
        case logLastModifiedBy
        case logLikedByUserIds
        case logAttributeValues
        case logIsDeleted
        
        // MARK: LogAttributeValue
        
        case attributeValueId
        case valueText
        case valueNumber
        case valueBoolean
        case valueDateTime
        
        // MARK: Reminder
        
        case reminderId
        case reminderUUID
        case reminderActionTypeId // also used for ReminderActionType
        case reminderCustomActionName
        case reminderType
        case reminderExecutionBasis
        case reminderExecutionDate
        case reminderIsTriggerResult
        case reminderIsEnabled
        case reminderRecipientUserIds
        case reminderTimeZone
        case reminderCreated
        case reminderCreatedBy
        case reminderLastModified
        case reminderLastModifiedBy
        case reminderIsDeleted
        
        // MARK: GlobalTypes
        
        case logActionType
        case reminderActionType
        case mappingLogActionTypeReminderActionType
        case logUnitType
        case mappingLogActionTypeLogUnitType
        case logAttributeType
        case logAttributeOptionType
        case mappingLogActionTypeLogAttributeType
        case limit
        case length

        // MARK: LogUnitType

        case unitSymbol
        case isImperial
        case isMetric
        case isUnitMass
        case isUnitVolume
        case isUnitLength
        case isUnitTemperature
        case supportsPlural
        
        // MARK: LogAttributeType/LogAttribute
        
        case logAttributeTypeId
        case valueType
        
        // MARK: LogAttributeOptionType
        
        case logAttributeOptionTypeId
        
        // MARK: ReminderActionType/LogActionType
        
        case emoji
        case allowsCustom
        case supportsEndDate
        
        // MARK: MappingXXXType
        
        case mappingId
        
        // MARK: ReminderActionType/LogActionType/LogAttributeType/LogAttributeOptionType/LogUnitType/DogContactType
        
        case internalValue
        case readableValue
        case sortOrder
        
        // MARK: Trigger
        
        case triggerId
        case triggerUUID
        case triggerLogReactions
        case triggerReminderResult
        case triggerType
        case triggerTimeDelayComponents
        case triggerTimeDelay
        case triggerFixedTimeComponents
        case triggerFixedTimeType
        case triggerFixedTimeTypeAmount
        case triggerFixedTimeHour
        case triggerFixedTimeMinute
        case triggerManualCondition
        case triggerAlarmCreatedCondition
        case triggerCreated
        case triggerCreatedBy
        case triggerLastModified
        case triggerLastModifiedBy
        case triggerActivations
        case triggerIsDeleted
        
        // MARK: - Trigger Activation
        
        case activationDate
        
        // MARK: Snooze Components
        
        case snoozeComponents
        case snoozeExecutionInterval
        
        // MARK: Countdown Components
        
        case countdownComponents
        case countdownExecutionInterval
        
        // MARK: Weekly Components
        
        case weeklyComponents
        case weeklyZonedHour
        case weeklyZonedMinute
        case weeklyZonedSunday
        case weeklyZonedMonday
        case weeklyZonedTuesday
        case weeklyZonedWednesday
        case weeklyZonedThursday
        case weeklyZonedFriday
        case weeklyZonedSaturday
        case weeklySkippedDate
        
        // MARK: Monthly Components
        
        case monthlyComponents
        case monthlyZonedDay
        case monthlyZonedHour
        case monthlyZonedMinute
        case monthlySkippedDate
        
        // MARK: One Time Components
        
        case oneTimeComponents
        case oneTimeDate
        
        // MARK: Survey Feedback
        
        case surveyFeedback
        case surveyFeedbackType
        case surveyFeedbackDeviceMetricModel
        case surveyFeedbackDeviceMetricSystemVersion
        case surveyFeedbackDeviceMetricAppVersion
        case surveyFeedbackDeviceMetricLocale
        case surveyFeedbackUserCancellationReason
        case surveyFeedbackUserCancellationFeedback
        case surveyFeedbackAppExperienceNumberOfStars
        case surveyFeedbackAppExperienceFeedback
        
        // MARK: Latest App Version

        case latestAppVersion
        case oldestCompatibleAppVersionWithAPI

        // MARK: Local
        
        case localIsNotificationAuthorized
        
        case localPreviousLogCustomActionNames
        case localPreviousReminderCustomActionNames
        
        case localPreviousDatesUserSurveyFeedbackAppExperienceRequested
        case localPreviousDatesUserSurveyFeedbackAppExperienceSubmitted
        case localPreviousDatesUserReviewRequested
        
        case localAppVersionsWithReleaseNotesShown
        case localAppVersionsWithOutdatedAppVersionBannerShown
        case localShownHintBubbleIdentifiers
        case localLogsDisplayMode
        case localHasUsedLiveActivity

        case liveActivityCurrentSession
        case liveActivityLastCompletedSession
        
        case localHasCompletedHoundIntroductionViewController
        case localHasCompletedRemindersIntroductionViewController
        case localHasCompletedFamilyUpgradeIntroductionViewController
        
        case localAppVersion
        
    }
}
