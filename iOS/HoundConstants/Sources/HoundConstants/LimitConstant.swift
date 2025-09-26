//
//  LimitConstant.swift
//  HoundConstants
//
//  Created by Jonathan Xakellis on 9/16/25.
//

import Foundation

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

        private static var overrides: [Key: Int] = [:]

        // Keep in sync with Node/src/main/config/constants.ts LIMIT.
        public static func update(with overrides: [Key: Int]) {
            self.overrides = overrides
        }

        public static func reset() {
            overrides = [:]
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
            return overrides[key] ?? fallbackValue(for: key)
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
