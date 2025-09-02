//
//  Untitled.swift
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
    
    enum Reminder: String {
        case alarm
    }
    
    init?(identifier: String) {
        let lowercased = identifier.lowercased()
        if lowercased.contains(".") {
            let parts = lowercased.split(separator: ".")
            guard parts.count >= 2 else { return nil }
            let group = String(parts[0])
            let action = String(parts[1])
            switch group {
            case "user":
                guard let value = User(rawValue: action) else { return nil }
                self = .user(value)
            case "family":
                guard let value = Family(rawValue: action) else { return nil }
                self = .family(value)
            case "log":
                guard let value = Log(rawValue: action) else { return nil }
                self = .log(value)
            case "reminder":
                guard let value = Reminder(rawValue: action) else { return nil }
                self = .reminder(value)
            default:
                return nil
            }
        }
        else {
            let trimmed = lowercased.replacingOccurrences(of: "notification_category_", with: "")
            let parts = trimmed.split(separator: "_")
            guard parts.count >= 2 else { return nil }
            let group = String(parts[0])
            let action = String(parts[1])
            switch group {
            case "user":
                guard let value = User(rawValue: action) else { return nil }
                self = .user(value)
            case "family":
                guard let value = Family(rawValue: action) else { return nil }
                self = .family(value)
            case "log":
                guard let value = Log(rawValue: action) else { return nil }
                self = .log(value)
            case "reminder":
                guard let value = Reminder(rawValue: action) else { return nil }
                self = .reminder(value)
            default:
                return nil
            }
        }
    }
    
    var group: String {
        switch self {
        case .user: return "user"
        case .family: return "family"
        case .log: return "log"
        case .reminder: return "reminder"
        }
    }
    
    var action: String {
        switch self {
        case let .user(value): return value.rawValue
        case let .family(value): return value.rawValue
        case let .log(value): return value.rawValue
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
        case let .reminder(value):
            switch value {
            case .alarm: return ["NOTIFICATION_CATEGORY_REMINDER", "NOTIFICATION_CATEGORY_REMINDER_ALARM"]
            }
        }
    }
    
    /// All identifiers that represent this category, with the new hierarchical
    /// identifier first followed by legacy identifiers.
    var allIdentifiers: [String] {
        [identifier] + legacyIdentifiers
    }
}
