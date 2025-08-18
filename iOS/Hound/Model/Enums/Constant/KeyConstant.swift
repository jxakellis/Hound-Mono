//
//  Key Constants.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/21/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

public enum KeyConstant: String {
    // MARK: API Response Body

    // client and server
    case requestId
    
    case data
    
    case error
    case message
    case code
    case sourceFunctions
    case name
    
    /*
     type ResponseBodyType = {
         // all
         requestId?: number
         // success
         data?: StringKeyDict
         // failure
         error?: {
             message: string
             code: string
             sourceFunctions: string
             name: string
             // make this explicity undefined so we dont accidently include it
             stack: undefined
             debugInfo: undefined
         }

     */

    // MARK: Authentication

    case idToken
    case accessToken
    case refreshToken
    case signInMethod
    case accessTokenExpiration

    // MARK: Family Information

    // client and server
    case familyHeadUserId
    case familyId
    case familyCode
    case familyKickUserId
    case familyActiveSubscription
    case familyMembers
    case familyHeadIsUser
    case previousFamilyMembers

    // MARK: User Information

    // client
    case userMiddleName
    case userNamePrefix
    case userNameSuffix
    case userNickname

    // client and server
    case userId
    case userAppAccountToken
    case userEmail
    case userFirstName
    case userLastName
    case userNotificationToken

    // MARK: User Configuration

    // client
    case previousDogManagerSynchronization

    // client and server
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

    // MARK: App Store Purchase

    // client
    case userPurchasedProduct
    case userPurchasedProductFromSubscriptionGroup20965379

    // client and server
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

    case offlineModeManagerShared
    case offlineModeManagerShouldUpdateUser
    case offlineModeManagerShouldGetUser
    case offlineModeManagerShouldGetFamily
    case offlineModeManagerShouldGetDogManager
    case offlineModeManagerOfflineModeDeletedObjects

    // MARK: Dog Manager

    // client
    case dogManager
    case dogs

    // MARK: Dog

    // client
    case dogIcon
    case dogLogs
    case dogReminders
    case dogTriggers

    // client and server
    case dogId
    case dogUUID
    case dogName
    case dogCreated
    case dogCreatedBy
    case dogLastModified
    case dogLastModifiedBy
    case dogIsDeleted

    // MARK: Log

    // client and server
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

    // client and server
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

    case globalTypes
    case logActionType
    case reminderActionType
    case mappingLogActionTypeReminderActionType
    case logUnitType
    case mappingLogActionTypeLogUnitType
    case logAttributeType
    case logAttributeOption
    case mappingLogActionTypeLogAttributeType

    // MARK: LogUnitType

    case unitSymbol
    case isImperial
    case isMetric
    case isUnitMass
    case isUnitVolume
    case isUnitLength

    // MARK: LogAttributeType/LogAttribute

    case logAttributeTypeId
    case valueType

    // MARK: LogAttributeOption

    case logAttributeOptionId

    // MARK: ReminderActionType/LogActionType

    case emoji
    case allowsCustom

    // MARK: MappingXXXType

    case mappingId

    // MARK: ReminderActionType/LogActionType/LogAttributeType/LogAttributeOption/ LogUnitType/

    case internalValue
    case readableValue
    case sortOrder
    case isDefault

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

    // client
    case snoozeComponents
    // client and server
    case snoozeExecutionInterval

    // MARK: Countdown Components

    // client
    case countdownComponents
    // client and server
    case countdownExecutionInterval

    // MARK: Weekly Components

    // client
    case weeklyComponents
    // client and server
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

    // client
    case monthlyComponents
    // client and server
    case monthlyZonedDay
    case monthlyZonedHour
    case monthlyZonedMinute
    case monthlySkippedDate

    // MARK: One Time Components

    // client
    case oneTimeComponents
    // client and server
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

    case latestAppVersion

    // MARK: Local

    // client
    case localIsNotificationAuthorized

    case localPreviousLogCustomActionNames
    case localPreviousReminderCustomActionNames

    case localPreviousDatesUserSurveyFeedbackAppExperienceRequested
    case localPreviousDatesUserSurveyFeedbackAppExperienceSubmitted
    case localPreviousDatesUserReviewRequested

    case localAppVersionsWithReleaseNotesShown

    case localHasCompletedFirstTimeSetup
    case localHasCompletedHoundIntroductionViewController
    case localHasCompletedRemindersIntroductionViewController
    case localHasCompletedFamilyUpgradeIntroductionViewController

    case localAppVersion
    case localHasIncompatibleData
}
