//
//  LimitConstant.swift
//  HoundConstants
//
//  Created by Jonathan Xakellis on 9/16/25.
//

import Foundation

/**
 Keep LimitConstant.swift aligned with the LIMIT constant in Node/src/main/config/constants.ts.

 Task
 - Treat constants.ts as the source of truth for LIMIT. Read both files and update the Swift enum so it mirrors the server values exactly.

 Transformations
 - Guarantee every LIMIT key exists in Constant.Limit.Key with an identical raw value.
 - Match each fallback value to the corresponding LIMIT value and add new cases/properties whenever the server gains a key.
 - Retain the ordering from LIMIT for keys, fallback declarations, and computed accessors.

 Code edit scope and style
 - Only adjust the enum cases, fallback constants, and computed accessors that surface LIMIT data.
 - Preserve current Swift formatting and naming conventions.

 Notes
 - Never invent or drop values—mirror constants.ts exactly, including any explanatory comments when applicable.
 */

extension Constant {
    public enum Limit {
        public enum Key: String, CaseIterable, Sendable {
            case numberOfScheduledJobsAllowed = "NUMBER_OF_SCHEDULED_JOBS_ALLOWED"
            case numberOfMutationObjectsPerRequest = "NUMBER_OF_MUTATION_OBJECTS_PER_REQUEST"
            case numberOfLogsPerDog = "NUMBER_OF_LOGS_PER_DOG"
            case numberOfRemindersPerDog = "NUMBER_OF_REMINDERS_PER_DOG"
            case numberOfTriggersPerDog = "NUMBER_OF_TRIGGERS_PER_DOG"
            case numberOfDogsPerFamily = "NUMBER_OF_DOGS_PER_FAMILY"
            case numberOfLogNotificationsPerRequest = "NUMBER_OF_LOG_NOTIFICATIONS_PER_REQUEST"
        }

        private enum Fallback {
            static let numberOfScheduledJobsAllowed = 10_000
            static let numberOfMutationObjectsPerRequest = 100
            static let numberOfLogsPerDog = 100_000
            static let numberOfRemindersPerDog = 100
            static let numberOfTriggersPerDog = 25
            static let numberOfDogsPerFamily = 10
            static let numberOfLogNotificationsPerRequest = 10
        }

        private static let overrideStore = ConstantOverrideStore<Key>(label: "com.hound.constants.limitOverrideStore")

        // Keep in sync with Node/src/main/config/constants.ts LIMIT.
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
            case .numberOfScheduledJobsAllowed:
                return Fallback.numberOfScheduledJobsAllowed
            case .numberOfMutationObjectsPerRequest:
                return Fallback.numberOfMutationObjectsPerRequest
            case .numberOfLogsPerDog:
                return Fallback.numberOfLogsPerDog
            case .numberOfRemindersPerDog:
                return Fallback.numberOfRemindersPerDog
            case .numberOfTriggersPerDog:
                return Fallback.numberOfTriggersPerDog
            case .numberOfDogsPerFamily:
                return Fallback.numberOfDogsPerFamily
            case .numberOfLogNotificationsPerRequest:
                return Fallback.numberOfLogNotificationsPerRequest
            }
        }

        private static func resolvedValue(for key: Key) -> Int {
            return overrideStore.value(for: key) {
                fallbackValue(for: key)
            }
        }

        public static var numberOfScheduledJobsAllowed: Int {
            return resolvedValue(for: .numberOfScheduledJobsAllowed)
        }

        public static var mutationObjectsPerRequest: Int {
            return resolvedValue(for: .numberOfMutationObjectsPerRequest)
        }

        public static var numberOfLogsPerDog: Int {
            return resolvedValue(for: .numberOfLogsPerDog)
        }

        public static var numberOfRemindersPerDog: Int {
            return resolvedValue(for: .numberOfRemindersPerDog)
        }

        public static var numberOfTriggersPerDog: Int {
            return resolvedValue(for: .numberOfTriggersPerDog)
        }

        public static var numberOfDogsPerFamily: Int {
            return resolvedValue(for: .numberOfDogsPerFamily)
        }

        public static var numberOfLogNotificationsPerRequest: Int {
            return resolvedValue(for: .numberOfLogNotificationsPerRequest)
        }
    }
}
