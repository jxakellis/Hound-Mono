//
//  LengthConstant.swift
//  HoundConstants
//
//  Created by Jonathan Xakellis on 9/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

// TODO FUTURE this should be pulled from the backend on the globalTypes call (but we keep default values here)

import Foundation

extension Constant {
    public enum Length {
        // Keep in sync with Node/src/main/config/constants.ts LENGTH.
        public enum Error {
            public static let sourceFunctions = 500
            public static let name = 500
            public static let message = 500
            public static let code = 500
            public static let stack = 2_500
            public static let debugInfo = 2_500
        }

        public enum Request {
            public static let ip = 32
            public static let method = 6
            public static let originalUrl = 500
            public static let body = 2_000
            public static let appVersion = 10
            public static let userId = 64
            public static let familyId = 64
        }

        public enum Response {
            public static let body = 500
        }

        public enum Survey {
            public static let userCancellationFeedback = 1_000
            public static let appExperienceFeedback = 1_000
            public static let deviceModel = 100
            public static let deviceSystemVersion = 10
            public static let deviceAppVersion = 10
            public static let deviceLocale = 100
        }

        public enum Family {
            public static let code = 8
        }

        public enum User {
            public static let identifier = 64
            public static let firstName = 32
            public static let lastName = 32
            public static let notificationToken = 256
        }

        public static let timeZone = 100

        public enum Dog {
            public static let uuid = 36
            public static let name = 32
            public static let sex = 16
            public static let microchipNumber = 64
            public static let licenseNumber = 64
            public static let rabiesVaccineNumber = 64
            public static let notes = 500
            public static let breed = 32
        }

        public enum Log {
            public static let uuid = 36
            public static let note = 500
            public static let customActionName = 32
        }

        public enum Reminder {
            public static let uuid = 36
            public static let customActionName = 32
        }

        public enum Trigger {
            public static let uuid = 36
        }

        public enum DogContact {
            public static let uuid = 36
            public static let name = 64
            public static let policyNumber = 64
            public static let address = 128
            public static let city = 64
            public static let state = 32
            public static let zip = 16
            public static let phone = 32
            public static let email = 64
            public static let website = 128
            public static let notes = 500
        }

        public enum AppStore {
            public static let offerIdentifier = 64
        }

        public enum AppStoreNotification {
            public static let type = 100
            public static let version = 3
        }
    }
}
