//
//  LengthConstant.swift
//  HoundConstants
//
//  Created by Jonathan Xakellis on 9/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

/**
Keep LengthConstant.swift aligned with the LENGTH constant in Node/src/main/config/constants.ts.

Task
- Treat constants.ts as the source of truth for LENGTH. Read both files and update the Swift enums so they mirror the server definitions exactly.

Transformations
- Represent every nested LENGTH key as a case within Constant.Length.Key whose raw value matches the server path (e.g., ERROR.SOURCE_FUNCTIONS).
- Ensure every fallback value equals the matching LENGTH value; update or add properties when new keys appear on the server.
- Maintain the same ordering as the LENGTH object for cases, fallback declarations, and computed accessors.

Code edit scope and style
- Only modify the enum cases, fallback constants, and computed accessors that expose LENGTH data.
- Preserve existing Swift formatting and naming conventions (including underscores and grouping enums).

Notes
- Never invent values—mirror constants.ts exactly, including any new groups or keys.
*/

extension Constant {
    public enum Length {
        public enum Key: String, CaseIterable, Sendable {
            case errorSourceFunctions = "ERROR.SOURCE_FUNCTIONS"
            case errorName = "ERROR.NAME"
            case errorMessage = "ERROR.MESSAGE"
            case errorCode = "ERROR.CODE"
            case errorStack = "ERROR.STACK"
            case errorDebugInfo = "ERROR.DEBUG_INFO"

            case requestIP = "REQUEST.IP"
            case requestMethod = "REQUEST.METHOD"
            case requestOriginalUrl = "REQUEST.ORIGINAL_URL"
            case requestBody = "REQUEST.BODY"
            case requestAppVersion = "REQUEST.APP_VERSION"
            case requestUserId = "REQUEST.USER_ID"
            case requestFamilyId = "REQUEST.FAMILY_ID"

            case responseBody = "RESPONSE.BODY"

            case surveyUserCancellationFeedback = "SURVEY.USER_CANCELLATION_FEEDBACK"
            case surveyAppExperienceFeedback = "SURVEY.APP_EXPERIENCE_FEEDBACK"
            case surveyDeviceModel = "SURVEY.DEVICE_MODEL"
            case surveyDeviceSystemVersion = "SURVEY.DEVICE_SYSTEM_VERSION"
            case surveyDeviceAppVersion = "SURVEY.DEVICE_APP_VERSION"
            case surveyDeviceLocale = "SURVEY.DEVICE_LOCALE"

            case familyCode = "FAMILY.CODE"

            case userIdentifier = "USER.IDENTIFIER"
            case userFirstName = "USER.FIRST_NAME"
            case userLastName = "USER.LAST_NAME"
            case userNotificationToken = "USER.NOTIFICATION_TOKEN"

            case timeZone = "TIME_ZONE"

            case dogUUID = "DOG.UUID"
            case dogName = "DOG.NAME"
            case dogSex = "DOG.SEX"
            case dogMicrochipNumber = "DOG.MICROCHIP_NUMBER"
            case dogLicenseNumber = "DOG.LICENSE_NUMBER"
            case dogRabiesVaccineNumber = "DOG.RABIES_VACCINE_NUMBER"
            case dogNotes = "DOG.NOTES"
            case dogBreed = "DOG.BREED"

            case logUUID = "LOG.UUID"
            case logNote = "LOG.NOTE"
            case logCustomActionName = "LOG.CUSTOM_ACTION_NAME"

            case reminderUUID = "REMINDER.UUID"
            case reminderCustomActionName = "REMINDER.CUSTOM_ACTION_NAME"

            case triggerUUID = "TRIGGER.UUID"

            case dogContactUUID = "DOG_CONTACT.UUID"
            case dogContactName = "DOG_CONTACT.NAME"
            case dogContactPolicyNumber = "DOG_CONTACT.POLICY_NUMBER"
            case dogContactAddress = "DOG_CONTACT.ADDRESS"
            case dogContactCity = "DOG_CONTACT.CITY"
            case dogContactState = "DOG_CONTACT.STATE"
            case dogContactZip = "DOG_CONTACT.ZIP"
            case dogContactPhone = "DOG_CONTACT.PHONE"
            case dogContactEmail = "DOG_CONTACT.EMAIL"
            case dogContactWebsite = "DOG_CONTACT.WEBSITE"
            case dogContactNotes = "DOG_CONTACT.NOTES"

            case appStoreOfferIdentifier = "APP_STORE.OFFER_IDENTIFIER"

            case appStoreNotificationType = "APP_STORE_NOTIFICATION.TYPE"
            case appStoreNotificationVersion = "APP_STORE_NOTIFICATION.VERSION"
        }

        private enum Fallback {
            enum Error {
                static let sourceFunctions = 500
                static let name = 500
                static let message = 500
                static let code = 500
                static let stack = 2_500
                static let debugInfo = 2_500
            }

            enum Request {
                static let ip = 32
                static let method = 6
                static let originalUrl = 500
                static let body = 2_000
                static let appVersion = 10
                static let userId = 64
                static let familyId = 64
            }

            enum Response {
                static let body = 500
            }

            enum Survey {
                static let userCancellationFeedback = 1_000
                static let appExperienceFeedback = 1_000
                static let deviceModel = 100
                static let deviceSystemVersion = 10
                static let deviceAppVersion = 10
                static let deviceLocale = 100
            }

            enum Family {
                static let code = 8
            }

            enum User {
                static let identifier = 64
                static let firstName = 32
                static let lastName = 32
                static let notificationToken = 256
            }

            static let timeZone = 100

            enum Dog {
                static let uuid = 36
                static let name = 32
                static let sex = 16
                static let microchipNumber = 64
                static let licenseNumber = 64
                static let rabiesVaccineNumber = 64
                static let notes = 500
                static let breed = 32
            }

            enum Log {
                static let uuid = 36
                static let note = 500
                static let customActionName = 32
            }

            enum Reminder {
                static let uuid = 36
                static let customActionName = 32
            }

            enum Trigger {
                static let uuid = 36
            }

            enum DogContact {
                static let uuid = 36
                static let name = 64
                static let policyNumber = 64
                static let address = 128
                static let city = 64
                static let state = 32
                static let zip = 16
                static let phone = 32
                static let email = 64
                static let website = 128
                static let notes = 500
            }

            enum AppStore {
                static let offerIdentifier = 64
            }

            enum AppStoreNotification {
                static let type = 100
                static let version = 3
            }
        }

        private static let overrideStore = ConstantOverrideStore<Key>(label: "com.hound.constants.lengthOverrideStore")

        // Keep in sync with Node/src/main/config/constants.ts LENGTH.
        public static func update(with overrides: [Key: Int]) {
            overrideStore.update(with: overrides)
        }

        public static func reset() {
            overrideStore.reset()
        }

        public static func value(for key: Key) -> Int {
            return resolvedValue(for: key)
        }

        public static func fallbackValue(for key: Key) -> Int {
            switch key {
            case .errorSourceFunctions: return Fallback.Error.sourceFunctions
            case .errorName: return Fallback.Error.name
            case .errorMessage: return Fallback.Error.message
            case .errorCode: return Fallback.Error.code
            case .errorStack: return Fallback.Error.stack
            case .errorDebugInfo: return Fallback.Error.debugInfo

            case .requestIP: return Fallback.Request.ip
            case .requestMethod: return Fallback.Request.method
            case .requestOriginalUrl: return Fallback.Request.originalUrl
            case .requestBody: return Fallback.Request.body
            case .requestAppVersion: return Fallback.Request.appVersion
            case .requestUserId: return Fallback.Request.userId
            case .requestFamilyId: return Fallback.Request.familyId

            case .responseBody: return Fallback.Response.body

            case .surveyUserCancellationFeedback: return Fallback.Survey.userCancellationFeedback
            case .surveyAppExperienceFeedback: return Fallback.Survey.appExperienceFeedback
            case .surveyDeviceModel: return Fallback.Survey.deviceModel
            case .surveyDeviceSystemVersion: return Fallback.Survey.deviceSystemVersion
            case .surveyDeviceAppVersion: return Fallback.Survey.deviceAppVersion
            case .surveyDeviceLocale: return Fallback.Survey.deviceLocale

            case .familyCode: return Fallback.Family.code

            case .userIdentifier: return Fallback.User.identifier
            case .userFirstName: return Fallback.User.firstName
            case .userLastName: return Fallback.User.lastName
            case .userNotificationToken: return Fallback.User.notificationToken

            case .timeZone: return Fallback.timeZone

            case .dogUUID: return Fallback.Dog.uuid
            case .dogName: return Fallback.Dog.name
            case .dogSex: return Fallback.Dog.sex
            case .dogMicrochipNumber: return Fallback.Dog.microchipNumber
            case .dogLicenseNumber: return Fallback.Dog.licenseNumber
            case .dogRabiesVaccineNumber: return Fallback.Dog.rabiesVaccineNumber
            case .dogNotes: return Fallback.Dog.notes
            case .dogBreed: return Fallback.Dog.breed

            case .logUUID: return Fallback.Log.uuid
            case .logNote: return Fallback.Log.note
            case .logCustomActionName: return Fallback.Log.customActionName

            case .reminderUUID: return Fallback.Reminder.uuid
            case .reminderCustomActionName: return Fallback.Reminder.customActionName

            case .triggerUUID: return Fallback.Trigger.uuid

            case .dogContactUUID: return Fallback.DogContact.uuid
            case .dogContactName: return Fallback.DogContact.name
            case .dogContactPolicyNumber: return Fallback.DogContact.policyNumber
            case .dogContactAddress: return Fallback.DogContact.address
            case .dogContactCity: return Fallback.DogContact.city
            case .dogContactState: return Fallback.DogContact.state
            case .dogContactZip: return Fallback.DogContact.zip
            case .dogContactPhone: return Fallback.DogContact.phone
            case .dogContactEmail: return Fallback.DogContact.email
            case .dogContactWebsite: return Fallback.DogContact.website
            case .dogContactNotes: return Fallback.DogContact.notes

            case .appStoreOfferIdentifier: return Fallback.AppStore.offerIdentifier

            case .appStoreNotificationType: return Fallback.AppStoreNotification.type
            case .appStoreNotificationVersion: return Fallback.AppStoreNotification.version
            }
        }

        private static func resolvedValue(for key: Key) -> Int {
            return overrideStore.value(for: key) {
                fallbackValue(for: key)
            }
        }

        public enum Error {
            public static var sourceFunctions: Int { Constant.Length.resolvedValue(for: .errorSourceFunctions) }
            public static var name: Int { Constant.Length.resolvedValue(for: .errorName) }
            public static var message: Int { Constant.Length.resolvedValue(for: .errorMessage) }
            public static var code: Int { Constant.Length.resolvedValue(for: .errorCode) }
            public static var stack: Int { Constant.Length.resolvedValue(for: .errorStack) }
            public static var debugInfo: Int { Constant.Length.resolvedValue(for: .errorDebugInfo) }
        }

        public enum Request {
            public static var ip: Int { Constant.Length.resolvedValue(for: .requestIP) }
            public static var method: Int { Constant.Length.resolvedValue(for: .requestMethod) }
            public static var originalUrl: Int { Constant.Length.resolvedValue(for: .requestOriginalUrl) }
            public static var body: Int { Constant.Length.resolvedValue(for: .requestBody) }
            public static var appVersion: Int { Constant.Length.resolvedValue(for: .requestAppVersion) }
            public static var userId: Int { Constant.Length.resolvedValue(for: .requestUserId) }
            public static var familyId: Int { Constant.Length.resolvedValue(for: .requestFamilyId) }
        }

        public enum Response {
            public static var body: Int { Constant.Length.resolvedValue(for: .responseBody) }
        }

        public enum Survey {
            public static var userCancellationFeedback: Int { Constant.Length.resolvedValue(for: .surveyUserCancellationFeedback) }
            public static var appExperienceFeedback: Int { Constant.Length.resolvedValue(for: .surveyAppExperienceFeedback) }
            public static var deviceModel: Int { Constant.Length.resolvedValue(for: .surveyDeviceModel) }
            public static var deviceSystemVersion: Int { Constant.Length.resolvedValue(for: .surveyDeviceSystemVersion) }
            public static var deviceAppVersion: Int { Constant.Length.resolvedValue(for: .surveyDeviceAppVersion) }
            public static var deviceLocale: Int { Constant.Length.resolvedValue(for: .surveyDeviceLocale) }
        }

        public enum Family {
            public static var code: Int { Constant.Length.resolvedValue(for: .familyCode) }
        }

        public enum User {
            public static var identifier: Int { Constant.Length.resolvedValue(for: .userIdentifier) }
            public static var firstName: Int { Constant.Length.resolvedValue(for: .userFirstName) }
            public static var lastName: Int { Constant.Length.resolvedValue(for: .userLastName) }
            public static var notificationToken: Int { Constant.Length.resolvedValue(for: .userNotificationToken) }
        }

        public static var timeZone: Int { Constant.Length.resolvedValue(for: .timeZone) }

        public enum Dog {
            public static var uuid: Int { Constant.Length.resolvedValue(for: .dogUUID) }
            public static var name: Int { Constant.Length.resolvedValue(for: .dogName) }
            public static var sex: Int { Constant.Length.resolvedValue(for: .dogSex) }
            public static var microchipNumber: Int { Constant.Length.resolvedValue(for: .dogMicrochipNumber) }
            public static var licenseNumber: Int { Constant.Length.resolvedValue(for: .dogLicenseNumber) }
            public static var rabiesVaccineNumber: Int { Constant.Length.resolvedValue(for: .dogRabiesVaccineNumber) }
            public static var notes: Int { Constant.Length.resolvedValue(for: .dogNotes) }
            public static var breed: Int { Constant.Length.resolvedValue(for: .dogBreed) }
        }

        public enum Log {
            public static var uuid: Int { Constant.Length.resolvedValue(for: .logUUID) }
            public static var note: Int { Constant.Length.resolvedValue(for: .logNote) }
            public static var customActionName: Int { Constant.Length.resolvedValue(for: .logCustomActionName) }
        }

        public enum Reminder {
            public static var uuid: Int { Constant.Length.resolvedValue(for: .reminderUUID) }
            public static var customActionName: Int { Constant.Length.resolvedValue(for: .reminderCustomActionName) }
        }

        public enum Trigger {
            public static var uuid: Int { Constant.Length.resolvedValue(for: .triggerUUID) }
        }

        public enum DogContact {
            public static var uuid: Int { Constant.Length.resolvedValue(for: .dogContactUUID) }
            public static var name: Int { Constant.Length.resolvedValue(for: .dogContactName) }
            public static var policyNumber: Int { Constant.Length.resolvedValue(for: .dogContactPolicyNumber) }
            public static var address: Int { Constant.Length.resolvedValue(for: .dogContactAddress) }
            public static var city: Int { Constant.Length.resolvedValue(for: .dogContactCity) }
            public static var state: Int { Constant.Length.resolvedValue(for: .dogContactState) }
            public static var zip: Int { Constant.Length.resolvedValue(for: .dogContactZip) }
            public static var phone: Int { Constant.Length.resolvedValue(for: .dogContactPhone) }
            public static var email: Int { Constant.Length.resolvedValue(for: .dogContactEmail) }
            public static var website: Int { Constant.Length.resolvedValue(for: .dogContactWebsite) }
            public static var notes: Int { Constant.Length.resolvedValue(for: .dogContactNotes) }
        }

        public enum AppStore {
            public static var offerIdentifier: Int { Constant.Length.resolvedValue(for: .appStoreOfferIdentifier) }
        }

        public enum AppStoreNotification {
            public static var type: Int { Constant.Length.resolvedValue(for: .appStoreNotificationType) }
            public static var version: Int { Constant.Length.resolvedValue(for: .appStoreNotificationVersion) }
        }
    }
}
