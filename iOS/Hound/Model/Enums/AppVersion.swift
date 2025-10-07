//
//  AppVersion.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/28/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

enum AppVersion: Comparable {
    case v4_0_0
    case v4_0_1
    case v4_1_0
    case v4_2_0
    case v4_2_1
    case v4_3_0
    case v4_4_0
    case v4_4_1
    case v4_5_0
    case other(String)

    // MARK: - Init

    /// Creates an AppVersion from a raw value. Unknown values are stored in the `.other` case.
    init(from string: String) {
        let normalized = string.trimmingCharacters(in: .whitespacesAndNewlines)
        switch normalized {
        case "4.0.0": self = .v4_0_0
        case "4.0.1": self = .v4_0_1
        case "4.1.0": self = .v4_1_0
        case "4.2.0": self = .v4_2_0
        case "4.2.1": self = .v4_2_1
        case "4.3.0": self = .v4_3_0
        case "4.4.0": self = .v4_4_0
        case "4.4.1": self = .v4_4_1
        case "4.5.0": self = .v4_5_0
        default: self = .other(normalized)
        }
    }

    // MARK: - Raw Value

    var rawValue: String {
        switch self {
        case .v4_0_0: return "4.0.0"
        case .v4_0_1: return "4.0.1"
        case .v4_1_0: return "4.1.0"
        case .v4_2_0: return "4.2.0"
        case .v4_2_1: return "4.2.1"
        case .v4_3_0: return "4.3.0"
        case .v4_4_0: return "4.4.0"
        case .v4_4_1: return "4.4.1"
        case .v4_5_0: return "4.5.0"
        case let .other(value): return value
        }
    }

    // MARK: - CaseIterable replacement

    static var allCases: [AppVersion] {
        [.v4_0_0, .v4_0_1, .v4_1_0, .v4_2_0, .v4_2_1, .v4_3_0, .v4_4_0, .v4_4_1, .v4_5_0].filter { $0 <= AppVersion.current }
    }

    // MARK: - Comparable

    static func < (lhs: AppVersion, rhs: AppVersion) -> Bool {
        let lhsComponents = lhs.semanticVersionComponents
        let rhsComponents = rhs.semanticVersionComponents
        let count = max(lhsComponents.count, rhsComponents.count)

        for index in 0 ..< count {
            let lhsComponent = index < lhsComponents.count ? lhsComponents[index] : .empty
            let rhsComponent = index < rhsComponents.count ? rhsComponents[index] : .empty

            if let result = lhsComponent.isLessThanComparingSuffixAware(rhsComponent) {
                return result
            }
        }

        return false
    }

    // MARK: - Compatibility

    private static let bundledOldestCompatibleAppVersionWithAPI: AppVersion = min(.v4_5_0, AppVersion.current)

    /// Oldest version of the app that still works with the Hound api. Any version older than this should
    /// have its considered incompatible and must update. Unless overridden via `LocalConfiguration`, this
    /// defaults to the bundled compatibility baseline.
    static var oldestCompatibleAppVersionWithAPI: AppVersion? {
        if let override = LocalConfiguration.oldestCompatibleAppVersionWithAPI {
            return AppVersion(from: override)
        }
        return bundledOldestCompatibleAppVersionWithAPI
    }

    /// Oldest version of the app that still works with local data storage. Any version older than this should
    /// have its considered incompatible and we must refresh from the server
    static let oldestCompatibleDataVersion: AppVersion = min(.v4_5_0, AppVersion.current)

    enum CompatibilityType {
        case api
        case data
    }

    static func isCompatible(for compatibilityType: CompatibilityType, with: AppVersion?) -> Bool {
        guard let with else {
            return false
        }
        switch compatibilityType {
        case .api:
            guard let oldestCompatibleAppVersionWithAPI else { return false }
            return with >= oldestCompatibleAppVersionWithAPI
        case .data:
            return with >= oldestCompatibleDataVersion
        }
    }

    // MARK: - Release Notes

    var releaseNotes: NSAttributedString {
        switch self {
        case .v4_0_0, .v4_0_1:
            var builder = ReleaseNotesBuilder()
            builder.addFeature(
                title: "Automations",
                description: "Hound can now create reminders for you when you add certain logs.\n\nFor example, setup an automation to get reminded to take Ginger out 30 mins after you feed her!"
            )
            builder.addFeature(
                title: "Fresh Interface",
                description: "A snazzy look built to shine on iPad, plus a slew of visual enhancements"
            )
            builder.addFeature(
                title: "Per‑Reminder Notifications",
                description: "Want to be notified for certain reminders but not others? Now you can choose which reminders send notifications and to who"
            )
            builder.addFeature(
                title: "New Log Type",
                description: "When your pet doesn't eat, now you can add a \"Did't Eat 🍽️\" log to track it!"
            )
            builder.addFeature(
                title: "Skippable Reminders",
                description: "Easily skip a reminder when playtime runs long"
            )
            builder.addFeature(
                title: "More Filter Options",
                description: "Filter your logs by text or time range to fetch just what you need"
            )
            builder.addFeature(
                title: "Haptics",
                description: "Give your fingertips a break or feel each tap - flip haptics on or off in Settings"
            )
            builder.addFeature(
                title: "Time Zones",
                description: "Hound can now adjust to your desired time zone, allowing you to collaborate from anywhere in the world"
            )
            builder.addFeature(
                title: "Duplicate-able Reminders",
                description: "Copy a reminder and tweak the details in seconds"
            )
            builder.addFeature(
                title: "Release Notes",
                description: "This page keeps you up to date on every new trick"
            )
            builder.addFeature(
                title: "Reliable Timing",
                description: "We tuned up our calculations so reminders pop up right on cue"
            )
            builder.addFeature(
                title: "New App Icon",
                description: "Spot Hound faster with our crisp new look"
            )
            return builder.buildAttributedString()
        case .v4_1_0:
            var builder = ReleaseNotesBuilder()
            builder.addFeature(
                title: "Log Favoriting",
                description: "Show some love! Logs can now be liked by family members, and the creator will get a notification when someone taps the heart"
            )
            builder.addFeature(
                title: "Log Sorting",
                description: "Sort your logs however you like—by start date, end date, when they were created, or when they were last modified"
            )
            builder.addFeature(
                title: "Log Attributes",
                description: "Add more detail to your logs with new attributes like Stool Quality, Food Type, Appetite, Vaccine Type, Medicine Name, and Training Outcome"
            )
            builder.addFeature(
                title: "Automation History",
                description: "See when each automation last activated, so you always know the most recent action it took"
            )
            builder.addFeature(
                title: "Log History Tracking",
                description: "Each log now keeps track of when it was created, when it was modified, and who made the changes"
            )
            return builder.buildAttributedString()
        case .v4_2_0, .v4_2_1:
            var builder = ReleaseNotesBuilder()
            builder.addFeature(
                title: "Sign in with Google",
                description: "Link your Google account and hop into Hound without a password"
            )
            builder.addFeature(
                title: "Notification Actions",
                description: "Log, snooze, or dismiss reminders straight from the notification, without opening the app"
            )
            builder.addFeature(
                title: "24-Hour Time",
                description: "Prefer 13:00 over 1 PM? Switch Hound to a 24‑hour clock in Settings"
            )
            builder.addFeature(
                title: "Swipe & Double-Tap Likes",
                description: "Show some love faster by double-tapping or swiping right on a log to like"
            )
            builder.addFeature(
                title: "Custom Alerts",
                description: "Every alert now uses Hound's sleek style for a consistent, polished feel"
            )
            return builder.buildAttributedString()
        case .v4_3_0:
            var builder = ReleaseNotesBuilder()
            builder.addFeature(
                title: "Live Activities",
                description: "Start a Live Activity when logging walks, naps, and more. Watch a live timer from your Lock Screen to follow along even when Hound is closed"
            )
            builder.addFeature(
                title: "Pet Details",
                description: "Record birthdays, sex, microchip numbers, and personal notes right on each pet's profile so the whole pack stays in sync"
            )
            builder.addFeature(
                title: "Pet Contacts",
                description: "Keep vets, groomers, walkers, and insurance info in one place. Store phone numbers, addresses, policy numbers, and notes per contact so everyone knows who to call"
            )
            builder.addFeature(
                title: "Temperature Logs",
                description: "Track your pet's body temperature with the new Temperature log"
            )
            return builder.buildAttributedString()
        case .v4_4_0, .v4_4_1:
            var builder = ReleaseNotesBuilder()
            builder.addFeature(
                title: "Display Modes",
                description: "View your logs by most recent (default) or browse a calendar to view specific days"
            )
            builder.addFeature(
                title: "Sync Icon",
                description: "Created an item while offline? Now, an icon is displayed if an item is waiting sync with Hound's server"
            )
            builder.addFeature(
                title: "About Page",
                description: "Want to learn more about Hound? Visit the About page"
            )
            return builder.buildAttributedString()
        case .v4_5_0:
            var builder = ReleaseNotesBuilder()
            builder.addFeature(
                title: "Stats Page",
                description: "Track your pet's routines at a glance with a variety charts"
            )
            builder.addFeature(
                title: "Lock Screen Widget",
                description: "Keep tabs on what alarm is coming next with the Reminders widget on your Lock Screen"
            )
            builder.addFeature(
                title: "Week / Month Day Badges",
                description: "Spot busy days on the Logs page instantly—each day in the calendar now shows a badge with the number of logs it holds"
            )
            builder.addFeature(
                title: "Bug Fixes",
                description: "Resolved an issue where some reminder alarms wouldn't appear in-app"
            )
            return builder.buildAttributedString()
        case .other:
            return NSAttributedString(string: "")
        }
    }

    // MARK: - Helpers

    static var current: AppVersion {
        guard let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString").decodeAsString() else {
            return AppVersion.allCases.max() ?? AppVersion.oldestCompatibleDataVersion
        }
        return AppVersion(from: version)
    }

    static var previousAppVersion: AppVersion?
}

// MARK: - Comparable Helpers

private extension AppVersion {
    var semanticVersionComponents: [SemanticVersionComponent] {
        rawValue.split(separator: ".", omittingEmptySubsequences: false).map { SemanticVersionComponent(segment: $0) }
    }
}

private enum SemanticVersionComponent: Equatable {
    case numeric(value: Int, suffix: SemanticVersionSuffix?)
    case text(SemanticVersionText)
    case empty

    init(segment: Substring) {
        let trimmed = segment.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else {
            self = .empty
            return
        }

        let string = String(trimmed)
        let numericPrefix = string.prefix { $0.isNumber }

        if numericPrefix.isEmpty == false, let value = Int(numericPrefix) {
            let suffixStartIndex = string.index(string.startIndex, offsetBy: numericPrefix.count)
            let suffixRaw = String(string[suffixStartIndex...])
            self = .numeric(value: value, suffix: SemanticVersionSuffix(rawValue: suffixRaw))
        }
        else {
            self = .text(SemanticVersionText(rawValue: string))
        }
    }

    func isLessThanComparingSuffixAware(_ other: SemanticVersionComponent) -> Bool? {
        switch (self, other) {
        case let (.numeric(lhsValue, lhsSuffix), .numeric(rhsValue, rhsSuffix)):
            if lhsValue != rhsValue {
                return lhsValue < rhsValue
            }

            switch (lhsSuffix, rhsSuffix) {
            case (.none, .none):
                return nil
            case (.some, .none):
                return true
            case (.none, .some):
                return false
            case let (.some(lhs), .some(rhs)):
                if lhs.normalized != rhs.normalized {
                    return lhs.normalized < rhs.normalized
                }

                if lhs.raw != rhs.raw {
                    return lhs.raw < rhs.raw
                }

                return nil
            }
        case (.numeric, .text), (.numeric, .empty):
            return false
        case (.text, .numeric), (.empty, .numeric):
            return true
        case let (.text(lhsText), .text(rhsText)):
            if lhsText.normalized != rhsText.normalized {
                return lhsText.normalized < rhsText.normalized
            }

            if lhsText.raw != rhsText.raw {
                return lhsText.raw < rhsText.raw
            }

            return nil
        case (.text, .empty):
            return false
        case (.empty, .text):
            return true
        case (.empty, .empty):
            return nil
        }
    }
}

private struct SemanticVersionSuffix: Equatable {
    let raw: String
    let normalized: String

    init?(rawValue: String) {
        guard rawValue.isEmpty == false else { return nil }

        raw = rawValue
        let trimmed = rawValue.trimmingCharacters(in: Self.trimCharacters)
        let candidate = trimmed.isEmpty ? rawValue : trimmed
        normalized = candidate.lowercased()
    }

    private static let trimCharacters = CharacterSet(charactersIn: "-_")
}

private struct SemanticVersionText: Equatable {
    let raw: String
    let normalized: String

    init(rawValue: String) {
        raw = rawValue
        normalized = rawValue.lowercased()
    }
}
