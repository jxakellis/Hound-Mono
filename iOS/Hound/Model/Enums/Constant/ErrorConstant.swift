//
//  ErrorConstant.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/22/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

private protocol ServerErrorType: CaseIterable, RawRepresentable, HoundErrorType where RawValue == String {
    func error(requestId: Int) -> HoundServerError
}

private protocol NonServerErrorType {
    func error() -> HoundError
}

public enum ErrorConstant {
    // MARK: - Lookup

    private typealias ErrorFactory = (Int?) -> HoundError?

    private static let defaultServerRequestId: Int = -1

    private static let errorLookup: [String: ErrorFactory] = {
        var lookup: [String: ErrorFactory] = [:]
        register(APIGeneralRequest.self, in: &lookup)
        register(APIFamilyRequest.self, in: &lookup)
        register(APIGeneralResponse.self, in: &lookup)
        register(APIGeneralResponse.Failure.self, in: &lookup)
        register(APIGeneralResponse.NoResponse.self, in: &lookup)
        register(APIPermissionResponse.self, in: &lookup)
        register(APIUserResponse.self, in: &lookup)
        register(APIFamilyReponse.self, in: &lookup)
        register(InAppPurchaseError.self, in: &lookup)
        register(SignInWithAppleError.self, in: &lookup)
//        register(SignInWithFacebookError.self, in: &lookup)
        register(UnknownError.self, in: &lookup)
        register(ExportError.self, in: &lookup)
        return lookup
    }()

    static func error(errorCode: String, requestId: Int?) -> HoundError? {
        errorLookup[errorCode]?(requestId)
    }

    private static func register<ErrorEnum>(
        _ type: ErrorEnum.Type,
        in lookup: inout [String: ErrorFactory]
    ) where ErrorEnum: CaseIterable, ErrorEnum: HoundErrorType {
        ErrorEnum.allCases.forEach { errorCase in
            register(errorCase, in: &lookup)
        }
    }

    private static func register(
        _ errorCase: any HoundErrorType,
        in lookup: inout [String: ErrorFactory]
    ) {
        lookup[errorCase.code] = { requestId in
            if let serverErrorCase = errorCase as? any ServerErrorType {
                let resolvedRequestId = requestId ?? defaultServerRequestId
                return serverErrorCase.error(requestId: resolvedRequestId)
            }

            guard let nonServerErrorCase = errorCase as? any NonServerErrorType else {
                return nil
            }

            return nonServerErrorCase.error()
        }
    }

    // MARK: - Text Constants

    private static let contactHoundSupport: String = "If the issue persists, please contact Hound support"
    private static let restartHoundAndRetry: String = "If the issue persists, please restart and retry"
    private static let verifyInternetConnection: String = "Please verify that you are connected to the internet and retry"
    private static let tryShorterOne: String = "Please try a shorter one"
    private static let enterValidCode: String = "Please enter in a valid code and retry"

    // MARK: - Helpers

    private static func makeError(
        code: any HoundErrorType,
        description: String,
        onTap: (() -> Void)? = nil
    ) -> HoundError {
        HoundError(code: code, description: description, onTap: onTap)
    }

    private static func makeServerError(
        code: any HoundErrorType,
        description: String,
        requestId: Int,
        onTap: (() -> Void)? = nil,
        canAlert: Bool = true
    ) -> HoundServerError {
        HoundServerError(
            code: code,
            description: description,
            onTap: onTap,
            canAlert: canAlert,
            requestId: requestId
        )
    }

    private static let spellOutFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .spellOut
        return formatter
    }()

    private static func spelledOut(_ number: Int) -> String {
        spellOutFormatter.string(from: number as NSNumber) ?? "\(number)"
    }

    // MARK: - API Request

    enum APIGeneralRequest: String, CaseIterable, HoundErrorType, NonServerErrorType {
        case noInternetConnection = "ER_GENERAL_REQUEST_NO_INTERNET_CONNECTION"

        func error() -> HoundError {
            switch self {
            case .noInternetConnection:
                return ErrorConstant.makeError(
                    code: self,
                    description: "Your device doesn't appear to be connected to the internet. \(Constant.Error.verifyInternetConnection)"
                )
            }
        }
    }

    enum APIFamilyRequest: String, CaseIterable, HoundErrorType, NonServerErrorType {
        case familyCodeBlank = "ER_FAMILY_REQUEST_FAMILY_CODE_BLANK"
        case familyCodeInvalid = "ER_FAMILY_REQUEST_FAMILY_CODE_INVALID"

        func error() -> HoundError {
            switch self {
            case .familyCodeBlank:
                return ErrorConstant.makeError(
                    code: self,
                    description: "Your family code is blank! \(Constant.Error.enterValidCode)"
                )
            case .familyCodeInvalid:
                return ErrorConstant.makeError(
                    code: self,
                    description: "Your family code's format is invalid! \(Constant.Error.enterValidCode)"
                )
            }
        }
    }

    // MARK: - API Response

    enum APIGeneralResponse: String, CaseIterable, ServerErrorType {
        /// The app version that the user is using is out dated
        case appVersionOutdated = "ER_GENERAL_APP_VERSION_OUTDATED"
        case appleServerFailed = "ER_GENERAL_APPLE_SERVER_FAILED"
        case rateLimitExceeded = "ER_RATE_LIMIT_EXCEEDED"

        func error(requestId: Int) -> HoundServerError {
            switch self {
            case .appVersionOutdated:
                return makeServerError(
                    code: self,
                    description: "It looks like you're using an outdated version of Hound. Update now for the latest features and improvements!",
                    requestId: requestId
                )
            case .appleServerFailed:
                return makeServerError(
                    code: self,
                    description: "Hound couldn't reach Apple's iTunes server. \(Constant.Error.restartHoundAndRetry)",
                    requestId: requestId
                )
            case .rateLimitExceeded:
                return makeServerError(
                    code: self,
                    description: "You have exceeded Hound's rate limit. Please wait 10 seconds before retrying your request",
                    requestId: requestId
                )
            }
        }

        enum Failure: String, CaseIterable, ServerErrorType {
            case getFailureResponse = "ER_GENERAL_RESPONSE_GET_FAILURE"
            case postFailureResponse = "ER_GENERAL_RESPONSE_POST_FAILURE"
            case putFailureResponse = "ER_GENERAL_RESPONSE_PUT_FAILURE"
            case deleteFailureResponse = "ER_GENERAL_RESPONSE_DELETE_FAILURE"
            
            func error(requestId: Int) -> HoundServerError {
                switch self {
                case .getFailureResponse:
                    return makeServerError(
                        code: Failure.getFailureResponse,
                        description: "We had trouble getting your data from Hound's server. \(Constant.Error.restartHoundAndRetry)",
                        requestId: requestId
                    )
                case .postFailureResponse:
                    return makeServerError(
                        code: Failure.postFailureResponse,
                        description: "Hound couldn't save your data. \(Constant.Error.restartHoundAndRetry)",
                        requestId: requestId
                    )
                case .putFailureResponse:
                    return makeServerError(
                        code: Failure.putFailureResponse,
                        description: "Hound couldn't update your data. \(Constant.Error.restartHoundAndRetry)",
                        requestId: requestId
                    )
                case  .deleteFailureResponse:
                    return makeServerError(
                        code: Failure.deleteFailureResponse,
                        description: "Hound couldn't delete your data. \(Constant.Error.restartHoundAndRetry)",
                        requestId: requestId
                    )
                }
            }
        }

        enum NoResponse: String, CaseIterable, HoundErrorType, NonServerErrorType {
            case getNoResponse = "ER_GENERAL_RESPONSE_GET_NO_RESPONSE"
            case postNoResponse = "ER_GENERAL_RESPONSE_POST_NO_RESPONSE"
            case putNoResponse = "ER_GENERAL_RESPONSE_PUT_NO_RESPONSE"
            case deleteNoResponse = "ER_GENERAL_RESPONSE_DELETE_NO_RESPONSE"
            
            func error() -> HoundError {
                switch self {
                case .getNoResponse:
                    return makeError(
                        code: NoResponse.getNoResponse,
                        description: "We couldn't reach Hound's server to fetch your data. \(Constant.Error.verifyInternetConnection)"
                    )
                case .postNoResponse:
                    return makeError(
                        code: NoResponse.postNoResponse,
                        description: "We couldn't reach Hound's server to save your data. \(Constant.Error.verifyInternetConnection)"
                    )
                case .putNoResponse:
                    return makeError(
                        code: NoResponse.putNoResponse,
                        description: "We couldn't reach Hound's server to update your data. \(Constant.Error.verifyInternetConnection)"
                    )
                case  .deleteNoResponse:
                    return makeError(
                        code: NoResponse.deleteNoResponse,
                        description: "We couldn't reach Hound's server to delete your data. \(Constant.Error.verifyInternetConnection)"
                    )
                }
            }
        }
    }

    enum APIPermissionResponse: String, CaseIterable, ServerErrorType {
        case noUser = "ER_PERMISSION_NO_USER"
        case noFamily = "ER_PERMISSION_NO_FAMILY"
        case noDog = "ER_PERMISSION_NO_DOG"
        case noLog = "ER_PERMISSION_NO_LOG"
        case noReminder = "ER_PERMISSION_NO_REMINDER"
        case noTrigger = "ER_PERMISSION_NO_TRIGGER"
        case invalidFamily = "ER_PERMISSION_INVALID_FAMILY"
        case invalidSession = "ER_PERMISSION_INVALID_SESSION"
        case invalidSignInMethod = "ER_PERMISSION_INVALID_SIGNIN_METHOD"
        case tokenExpired = "ER_PERMISSION_TOKEN_EXPIRED"

        func error(requestId: Int) -> HoundServerError {
            switch self {
            case .noUser:
                return makeServerError(
                    code: self,
                    description: "That user doesn't exist or you don't have access. \(Constant.Error.restartHoundAndRetry)",
                    requestId: requestId
                )
            case .noFamily:
                return makeServerError(
                    code: self,
                    description: "That family doesn't exist or you don't have access. \(Constant.Error.restartHoundAndRetry)",
                    requestId: requestId
                )
            case .noDog:
                return makeServerError(
                    code: self,
                    description: "That pet doesn't exist or you don't have access. \(Constant.Error.restartHoundAndRetry)",
                    requestId: requestId
                )
            case .noLog:
                return makeServerError(
                    code: self,
                    description: "That log doesn't exist or you don't have access. \(Constant.Error.restartHoundAndRetry)",
                    requestId: requestId
                )
            case .noReminder:
                return makeServerError(
                    code: self,
                    description: "That reminder doesn't exist or you don't have access. \(Constant.Error.restartHoundAndRetry)",
                    requestId: requestId
                )
            case .noTrigger:
                return makeServerError(
                    code: self,
                    description: "That trigger doesn't exist or you don't have access. \(Constant.Error.restartHoundAndRetry)",
                    requestId: requestId
                )
            case .invalidFamily:
                return makeServerError(
                    code: self,
                    description: "Only the family head can do this. Ask them to finish it. \(Constant.Error.contactHoundSupport)",
                    requestId: requestId
                )
            case .invalidSession:
                return makeServerError(
                    code: self,
                    description: "Your session is invalid. Sign out and back in to keep using Hound",
                    requestId: requestId
                )
            case .invalidSignInMethod:
                return makeServerError(
                    code: self,
                    description: "Your sign-in method is no longer valid. Sign in again to continue using Hound",
                    requestId: requestId
                )
            case .tokenExpired:
                return makeServerError(
                    code: self,
                    description: "Your authentication token expired. Refreshing…",
                    requestId: requestId,
                    canAlert: false
                )
            }
        }
    }

    enum APIUserResponse: String, CaseIterable, ServerErrorType {
        case emailInUse = "ER_USER_EMAIL_IN_USE"
        case nameRequired = "ER_USER_NAME_REQUIRED"

        func error(requestId: Int) -> HoundServerError {
            switch self {
            case .emailInUse:
                return makeServerError(
                    code: self,
                    description: "That email is already associated with another account. Please sign in or use a different email",
                    requestId: requestId
                )
            case .nameRequired:
                return makeServerError(
                    code: self,
                    description: "We need your first and last name to finish setting up your account. Enter them to continue",
                    requestId: requestId
                )
            }
        }
    }

    enum APIFamilyReponse: String, CaseIterable, ServerErrorType {
        // MARK: Limit
        case limitFamilyMemberTooLow = "ER_FAMILY_LIMIT_FAMILY_MEMBER_TOO_LOW"
        case limitDogTooLow = "ER_FAMILY_LIMIT_DOG_TOO_LOW"
        case limitLogTooLow = "ER_FAMILY_LIMIT_LOG_TOO_LOW"
        case limitReminderTooLow = "ER_FAMILY_LIMIT_REMINDER_TOO_LOW"
        case limitTriggerTooLow = "ER_FAMILY_LIMIT_TRIGGER_TOO_LOW"
        case limitFamilyMemberExceeded = "ER_FAMILY_LIMIT_FAMILY_MEMBER_EXCEEDED"

        // MARK: Deleted
        case deletedDog = "ER_FAMILY_DELETED_DOG"
        case deletedLog = "ER_FAMILY_DELETED_LOG"
        case deletedReminder = "ER_FAMILY_DELETED_REMINDER"
        case deletedTrigger = "ER_FAMILY_DELETED_TRIGGER"

        // MARK: Join
        case joinFamilyCodeInvalid = "ER_FAMILY_JOIN_FAMILY_CODE_INVALID"
        case joinFamilyLocked = "ER_FAMILY_JOIN_FAMILY_LOCKED"
        case joinInFamilyAlready = "ER_FAMILY_JOIN_IN_FAMILY_ALREADY"

        // MARK: Leave
        case leaveSubscriptionActive = "ER_FAMILY_LEAVE_SUBSCRIPTION_ACTIVE"
        case leaveStillFamilyMembers = "ER_FAMILY_LEAVE_STILL_FAMILY_MEMBERS"
        case subscriptionDifferentAccount = "ER_FAMILY_SUBSCRIPTION_DIFFERENT_ACCOUNT"

        func error(requestId: Int) -> HoundServerError {
            switch self {
            case .limitFamilyMemberTooLow:
                return makeServerError(
                    code: self,
                    // DON'T MAKE THIS MESSAGE DYNAMIC. User is attempting to join a family but failed, therefore familyActiveSubscription will be inaccurate as user currently has no family.
                    description: "This family has reached its member limit. Ask the family head to upgrade before joining",
                    requestId: requestId
                )
            case .limitDogTooLow:
                let dogLimitSpelledOut = spelledOut(Dog.Default.maximumNumberOfDogs)
                return makeServerError(
                    code: self,
                    description: "Your family can only have \(dogLimitSpelledOut) pet\(Dog.Default.maximumNumberOfDogs == 1 ? "" : "s"). Remove one before adding another",
                    requestId: requestId
                )
            case .limitLogTooLow:
                let logLimitSpelledOut = spelledOut(Dog.Default.maximumNumberOfLogs)
                return makeServerError(
                    code: self,
                    description: "Your pet can only have \(logLimitSpelledOut) log\(Dog.Default.maximumNumberOfLogs == 1 ? "" : "s"). Remove one before adding another",
                    requestId: requestId
                )
            case .limitReminderTooLow:
                let reminderLimitSpelledOut = spelledOut(Dog.Default.maximumNumberOfReminders)
                return makeServerError(
                    code: self,
                    description: "Your pet can only have \(reminderLimitSpelledOut) reminder\(Dog.Default.maximumNumberOfReminders == 1 ? "" : "s"). Remove one before adding another",
                    requestId: requestId
                )
            case .limitTriggerTooLow:
                let triggerLimitSpelledOut = spelledOut(Dog.Default.maximumNumberOfTriggers)
                return makeServerError(
                    code: self,
                    description: "Your pet can only have \(triggerLimitSpelledOut) trigger\(Dog.Default.maximumNumberOfTriggers == 1 ? "" : "s"). Remove one before adding another",
                    requestId: requestId
                )
            case .limitFamilyMemberExceeded:
                let allowedNumberOfFamilyMembers = FamilyInformation.familyActiveSubscription.numberOfFamilyMembers
                let familyMemberLimitSpelledOut = spelledOut(allowedNumberOfFamilyMembers)
                let numberOfExceededFamilyMembers = FamilyInformation.familyMembers.count - allowedNumberOfFamilyMembers
                let numberOfExceededFamilyMembersSpelledOut = spelledOut(numberOfExceededFamilyMembers)
                var description = "Your family is over the \(familyMemberLimitSpelledOut)-member limit, so data can't be added or updated. Please "
                if UserInformation.isUserFamilyHead == false {
                    description.append("ask the the family head to ")
                }
                if numberOfExceededFamilyMembers >= 1 {
                    description.append("remove \(numberOfExceededFamilyMembersSpelledOut) member\(numberOfExceededFamilyMembers == 1 ? "" : "s") or ")
                }
                description.append("upgrade your subscription")
                return makeServerError(
                    code: self,
                    description: description,
                    requestId: requestId
                )
            case .deletedDog:
                return makeServerError(
                    code: self,
                    description: "That pet was deleted. Refreshing your data...",
                    requestId: requestId
                )
            case .deletedLog:
                return makeServerError(
                    code: self,
                    description: "That log was deleted. Refreshing your data...",
                    requestId: requestId
                )
            case .deletedReminder:
                return makeServerError(
                    code: self,
                    description: "That reminder was deleted. Refreshing your data...",
                    requestId: requestId
                )
            case .deletedTrigger:
                return makeServerError(
                    code: self,
                    description: "That trigger was deleted. Refreshing your data...",
                    requestId: requestId
                )
            case .joinFamilyCodeInvalid:
                return makeServerError(
                    code: self,
                    description: "The family code you input isn't linked to any family. \(Constant.Error.enterValidCode)",
                    requestId: requestId
                )
            case .joinFamilyLocked:
                return makeServerError(
                    code: self,
                    description: "The family you're trying to join is locked. Ask a member to unlock it and try again",
                    requestId: requestId
                )
            case .joinInFamilyAlready:
                return makeServerError(
                    code: self,
                    description: "You're already in a family. Leave it before joining another. \(Constant.Error.contactHoundSupport)",
                    requestId: requestId
                )
            case .leaveSubscriptionActive:
                return makeServerError(
                    code: self,
                    description: "You can't delete this family while a subscription is active. Tap this banner to cancel it. \(Constant.Error.contactHoundSupport)",
                    requestId: requestId,
                    onTap: {
                        InAppPurchaseManager.shared.showManageSubscriptions()
                    }
                )
            case .leaveStillFamilyMembers:
                var description = "You can't leave your family right now. "
                if UserInformation.isUserFamilyHead {
                    description.append("Remove all members first. ")
                }
                description.append("\(Constant.Error.contactHoundSupport)")
                return makeServerError(
                    code: self,
                    description: description,
                    requestId: requestId
                )
            case .subscriptionDifferentAccount:
                return makeServerError(
                    code: self,
                    description: "We couldn't restore your purchases because this Apple ID's subscription is tied to another Hound account or family",
                    requestId: requestId
                )
            }
        }
    }

    // MARK: - Class

    enum InAppPurchaseError: String, CaseIterable, HoundErrorType, NonServerErrorType {
        case productRequestInProgress = "ER_IAP_PRODUCT_REQUEST_IN_PROGRESS"
        /// The app cannot request App Store about available IAP products for some reason.
        case productRequestFailed = "ER_IAP_PRODUCT_REQUEST_FAILED"
        /// No in-app purchase products were returned by the App Store because none was found.
        case productRequestNotFound = "ER_IAP_PRODUCT_REQUEST_NOT_FOUND"
        /// User can't make any in-app purchase because SKPaymentQueue.canMakePayment() == false
        case purchaseRestricted = "ER_IAP_PURCHASE_RESTRICTED"
        /// User can't make any in-app purchase because they are not the family head
        case purchasePermission = "ER_IAP_PURCHASE_PERMISSION_DENIED"
        /// There is a in-app purchases in progress, so a new one cannot be initiated currentProductPurchase != nil || productPurchaseCompletionHandler != nil
        case purchaseInProgress = "ER_IAP_PURCHASE_IN_PROGRESS"
        /// Deferred. Most likely due to pending parent approval from Ask to Buy
        case purchaseDeferred = "ER_IAP_PURCHASE_DEFERRED"
        /// The in app purchase failed and was not completed
        case purchaseFailed = "ER_IAP_PURCHASE_FAILED"
        /// Unknown error
        case purchaseUnknown = "ER_IAP_PURCHASE_UNKNOWN"
        /// User can't make any in-app purchase restoration because they are not the family head
        case restorePermission = "ER_IAP_RESTORE_PERMISSION_DENIED"
        /// There is a in-app purchases restoration in progress, so a new one cannot be initiated
        case restoreInProgress = "ER_IAP_RESTORE_IN_PROGRESS"
        case restoreFailed = "ER_IAP_RESTORE_FAILED"
        case backgroundPurchaseInProgress = "ER_IAP_BACKGROUND_PURCHASE_IN_PROGRESS"

        func error() -> HoundError {
            switch self {
            case .productRequestInProgress:
                return ErrorConstant.makeError(
                    code: self,
                    description: "An in-app purchase product request is already in progress. Wait for it to finish before trying again. \(Constant.Error.restartHoundAndRetry)"
                )
            case .productRequestFailed:
                return ErrorConstant.makeError(
                    code: self,
                    description: "Your in-app purchase product request failed. \(Constant.Error.restartHoundAndRetry)"
                )
            case .productRequestNotFound:
                return ErrorConstant.makeError(
                    code: self,
                    description: "No in-app purchase products were found. \(Constant.Error.restartHoundAndRetry)"
                )
            case .purchaseRestricted:
                return ErrorConstant.makeError(
                    code: self,
                    description: "This device is restricted from the App Store and can't make purchases. Remove the restriction before trying again"
                )
            case .purchasePermission:
                return ErrorConstant.makeError(
                    code: self,
                    description: "Only the family head can do this. Ask them to complete the action. \(Constant.Error.contactHoundSupport)"
                )
            case .purchaseInProgress:
                return ErrorConstant.makeError(
                    code: self,
                    description: "An in-app purchase is already in progress. Wait for it to finish. \(Constant.Error.restartHoundAndRetry)"
                )
            case .purchaseDeferred:
                return ErrorConstant.makeError(
                    code: self,
                    description: "Your purchase is waiting on parent approval. Have them approve it within 24 hours to complete it"
                )
            case .purchaseFailed:
                return ErrorConstant.makeError(
                    code: self,
                    description: "Your in-app purchase failed. \(Constant.Error.restartHoundAndRetry)"
                )
            case .purchaseUnknown:
                return ErrorConstant.makeError(
                    code: self,
                    description: "Your in-app purchase hit an unknown error. \(Constant.Error.restartHoundAndRetry)"
                )
            case .restorePermission:
                return ErrorConstant.makeError(
                    code: self,
                    description: "Only the family head can do this. Ask them to finish it. \(Constant.Error.contactHoundSupport)"
                )
            case .restoreInProgress:
                return ErrorConstant.makeError(
                    code: self,
                    description: "An in-app purchase restoration is already in progress. Wait for it to finish. \(Constant.Error.restartHoundAndRetry)"
                )
            case .restoreFailed:
                return ErrorConstant.makeError(
                    code: self,
                    description: "Your in-app purchase restoration failed. \(Constant.Error.restartHoundAndRetry)"
                )
            case .backgroundPurchaseInProgress:
                return ErrorConstant.makeError(
                    code: self,
                    description: "A transaction is processing in the background, likely a subscription renewal. Please wait. \(Constant.Error.restartHoundAndRetry)"
                )
            }
        }
    }

    enum ContactError {
        static let nameMissing = "Enter a name"
        static let invalidEmail = "Enter a valid email"
        static let invalidPhone = "Enter a valid phone number"
        static let invalidWebsite = "Enter a valid website URL"
    }

    enum UserError {
        static let firstNameMissing = "Enter a first name"
        static let lastNameMissing = "Enter a last name"
    }

    enum DogError {
        static let dogNameMissing = "Choose a name"
    }

    enum LogError {
        static let parentDogMissing = "Choose at least one pet"
        static let logActionMissing = "Choose an action"
        static let logStartDateMissing = "Choose a start date"
        static let logStartTooLate = "Start date can't be after end date"
        static let logEndTooEarly = "End date can't be before start date"
    }

    enum ReminderError {
        static let reminderActionMissing = "Choose an action"
        static let reminderTimeZoneMissing = "Choose a time zone"
    }

    enum TriggerError {
        static let reminderResultMissing = "Choose a reminder to create"
        static let logReactionMissing = "Choose at least one log type"
        static let conditionsInvalid = "Choose at least one condition"
        static let timeDelayInvalid = "Choose a valid time delay"
        static let fixedTimeTypeAmountInvalid = "Choose a valid amount of fixed time"
    }

    enum SignInWithAppleError: String, CaseIterable, HoundErrorType, NonServerErrorType {
        case canceled = "ER_SIGN_IN_WITH_APPLE_CANCELED"
        case notSignedIn = "ER_SIGN_IN_WITH_APPLE_NOT_SIGNED_IN"
        case other = "ER_SIGN_IN_WITH_APPLE_OTHER"

        func error() -> HoundError {
            switch self {
            case .canceled:
                return ErrorConstant.makeError(
                    code: self,
                    description: "The 'Sign In With Apple' page was canceled early. \(Constant.Error.restartHoundAndRetry)"
                )
            case .notSignedIn:
                return ErrorConstant.makeError(
                    code: self,
                    description: "The 'Sign In With Apple' page failed because you're not signed in. Create an Apple ID with two-factor authentication and try again"
                )
            case .other:
                return ErrorConstant.makeError(
                    code: self,
                    description: "The 'Sign In With Apple' page failed. Make sure you have an Apple ID with two-factor authentication and try again"
                )
            }
        }
    }

//    enum SignInWithFacebookError: String, CaseIterable, HoundErrorType, NonServerErrorType {
//        case tokenMissing = "ER_SIGN_IN_WITH_FACEBOOK_TOKEN_MISSING"
//        case other = "ER_SIGN_IN_WITH_FACEBOOK_OTHER"
//
//        func error() -> HoundError {
//            switch self {
//            case .tokenMissing:
//                return ErrorConstant.makeError(
//                    code: self,
//                    description: "The 'Sign In with Facebook' page failed to provide a valid token. \(Constant.Error.restartHoundAndRetry)"
//                )
//            case .other:
//                return ErrorConstant.makeError(
//                    code: self,
//                    description: "The 'Sign In with Facebook' page failed. \(Constant.Error.restartHoundAndRetry)"
//                )
//            }
//        }
//    }

    enum UnknownError: String, CaseIterable, HoundErrorType, NonServerErrorType {
        case unknown = "ER_UNKNOWN_GENERAL"

        func error() -> HoundError {
            switch self {
            case .unknown:
                return ErrorConstant.makeError(
                    code: self,
                    description: "Hound ran into an unknown error. \(Constant.Error.contactHoundSupport)"
                )
            }
        }
    }

    enum WeeklyComponentsError {
        static let weekdaysInvalid = "Choose at least one day of week"
    }

    enum ExportError: String, CaseIterable, HoundErrorType, NonServerErrorType {
        case shareHound = "ER_EXPORT_SHARE_HOUND"
        case shareFamilyCode = "ER_EXPORT_SHARE_FAMILY_CODE"
        case exportLogs = "ER_EXPORT_LOGS"

        func error() -> HoundError {
            switch self {
            case .shareHound:
                return ErrorConstant.makeError(
                    code: self,
                    description: "Unable to present menu to share Hound"
                )
            case .shareFamilyCode:
                return ErrorConstant.makeError(
                    code: self,
                    description: "Unable to present menu to share family code"
                )
            case .exportLogs:
                return ErrorConstant.makeError(
                    code: self,
                    description: "Unable to display the export logs menu"
                )
            }
        }
    }
}
