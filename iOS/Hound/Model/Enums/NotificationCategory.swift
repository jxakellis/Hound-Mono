//
//  NotificationCategory.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/2/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

enum NotificationCategory: Equatable {
    case user(User)
    case family(Family)
    case log(Log)
    case dog(Dog)
    case reminder(Reminder)

    enum User: String {
        case terminate
        case kicked
    }
    
    enum Family: String {
        case join
        case leave
        case lock
    }
    
    enum Log: String {
        case created
        case liked
    }

    enum Dog: String {
        case birthday
    }

    enum Reminder: String {
        case alarm
    }
    
    init?(identifier: String) {
        let lowercased = identifier.lowercased()

        let group: String
        let actionComponents: [Substring]

        if lowercased.contains(".") {
            let parts = lowercased.split(separator: ".")
            guard let first = parts.first else { return nil }
            group = String(first)
            actionComponents = Array(parts.dropFirst())
        }
        else {
            let legacyPrefix = "notification_category_"
            let trimmed = lowercased.hasPrefix(legacyPrefix)
                ? String(lowercased.dropFirst(legacyPrefix.count))
                : lowercased
            let parts = trimmed.split(separator: "_")
            guard let first = parts.first else { return nil }
            group = String(first)
            actionComponents = Array(parts.dropFirst())
        }

        let action = actionComponents.isEmpty ? nil : actionComponents.joined(separator: "_")

        guard let category = NotificationCategory.makeCategory(group: group, action: action) else {
            return nil
        }

        self = category
    }
    
    var group: String {
        switch self {
        case .user: return "user"
        case .family: return "family"
        case .log: return "log"
        case .dog: return "dog"
        case .reminder: return "reminder"
        }
    }

    var action: String {
        switch self {
        case let .user(value): return value.rawValue
        case let .family(value): return value.rawValue
        case let .log(value): return value.rawValue
        case let .dog(value): return value.rawValue
        case let .reminder(value): return value.rawValue
        }
    }
    
    var identifier: String {
        "\(group).\(action)"
    }
    
    /// Legacy identifiers expected by clients prior to the introduction of the
    /// hierarchical scheme.
    var legacyIdentifiers: [String] {
        switch self {
        case let .user(value):
            switch value {
            case .terminate: return ["NOTIFICATION_CATEGORY_USER_TERMINATE"]
            case .kicked: return ["NOTIFICATION_CATEGORY_USER_KICKED"]
            }
        case let .family(value):
            switch value {
            case .join: return ["NOTIFICATION_CATEGORY_FAMILY_JOIN"]
            case .leave: return ["NOTIFICATION_CATEGORY_FAMILY_LEAVE"]
            case .lock: return ["NOTIFICATION_CATEGORY_FAMILY_LOCK"]
            }
        case let .log(value):
            switch value {
            case .created: return ["NOTIFICATION_CATEGORY_LOG_CREATED"]
            case .liked: return ["NOTIFICATION_CATEGORY_LOG_LIKED"]
            }
        case let .dog(value):
            switch value {
            case .birthday: return ["NOTIFICATION_CATEGORY_DOG_BIRTHDAY"]
            }
        case let .reminder(value):
            switch value {
            case .alarm: return ["NOTIFICATION_CATEGORY_REMINDER", "NOTIFICATION_CATEGORY_REMINDER_ALARM"]
            }
        }
    }
    
    /// All identifiers that represent this category, with the new hierarchical
    /// identifier first followed by legacy identifiers and their lowercase
    /// variants so that we register every form currently in use.
    var allIdentifiers: [String] {
        var identifiers: [String] = []
        var seen: Set<String> = []

        func appendIdentifier(_ identifier: String) {
            guard seen.insert(identifier).inserted else { return }
            identifiers.append(identifier)
        }

        appendIdentifier(identifier)
        appendIdentifier(identifier.uppercased())

        for legacyIdentifier in legacyIdentifiers {
            appendIdentifier(legacyIdentifier)
            appendIdentifier(legacyIdentifier.lowercased())
        }

        return identifiers
    }

    private static func makeCategory(group: String, action: String?) -> NotificationCategory? {
        switch group {
        case "user":
            guard let action, let value = User(rawValue: action) else { return nil }
            return .user(value)
        case "family":
            guard let action, let value = Family(rawValue: action) else { return nil }
            return .family(value)
        case "log":
            guard let action, let value = Log(rawValue: action) else { return nil }
            return .log(value)
        case "dog":
            guard let action, let value = Dog(rawValue: action) else { return nil }
            return .dog(value)
        case "reminder":
            if let action {
                guard let value = Reminder(rawValue: action) else { return nil }
                return .reminder(value)
            }
            return .reminder(.alarm)
        default:
            return nil
        }
    }
}
