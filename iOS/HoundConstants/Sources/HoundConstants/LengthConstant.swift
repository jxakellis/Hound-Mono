//
//  LengthConstant.swift
//  HoundConstants
//
//  Created by Jonathan Xakellis on 9/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

extension Constant {
    public enum Length {
        public enum Family {
            public static let code = 8
        }

        public enum User {
            public static let firstName = 32
            public static let lastName = 32
        }

        public enum Dog {
            public static let name = 32
            public static let sex = 16
            public static let microchipNumber = 64
            public static let licenseNumber = 64
            public static let rabiesVaccineNumber = 64
            public static let notes = 500
            public static let breed = 32
        }

        public enum Log {
            public static let customActionName = 32
            public static let note = 500
        }

        public enum Reminder {
            public static let customActionName = 32
        }

        public enum DogContact {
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

        public enum Feedback {
            public static let subscriptionCancellationSuggestion = 1000
            public static let appExperienceSuggestion = 1000
        }
    }
}
