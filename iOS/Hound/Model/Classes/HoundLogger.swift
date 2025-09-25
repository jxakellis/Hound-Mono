//
//  HoundLogger.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/6/25.
//  Updated by OpenAI on 8/6/24.
//

import Foundation
import os.log
import UIKit

struct HoundLogger {
    enum Level: Int, Comparable {
        case debug = 0
        case info = 1
        case notice = 2
        case warning = 3
        case error = 4
        case critical = 5

        static func < (lhs: Level, rhs: Level) -> Bool {
            return lhs.rawValue < rhs.rawValue
        }

        init(_ level: Constant.Logging.Level) {
            self = Level(rawValue: level.rawValue) ?? .debug
        }

        var name: String {
            switch self {
            case .debug:
                return "debug"
            case .info:
                return "info"
            case .notice:
                return "notice"
            case .warning:
                return "warning"
            case .error:
                return "error"
            case .critical:
                return "critical"
            }
        }

        var osLogType: OSLogType {
            switch self {
            case .debug:
                return .debug
            case .info, .notice:
                return .info
            case .warning:
                return .default
            case .error:
                return .error
            case .critical:
                return .fault
            }
        }
    }

    private final class ConfigurationNode {
        let identifier: String
        let isEnabled: Bool
        let minimumLevel: Level
        private var children: [String: ConfigurationNode] = [:]

        init(node: Constant.Logging.Node, parent: ConfigurationNode?) {
            identifier = node.identifier
            let parentIsEnabled = parent?.isEnabled ?? true
            isEnabled = parentIsEnabled && node.isEnabled
            let parentMinimumLevel = parent?.minimumLevel ?? .debug
            minimumLevel = max(parentMinimumLevel, Level(node.minimumLevel))
            for child in node.children {
                children[child.identifier] = ConfigurationNode(node: child, parent: self)
            }
        }

        func configuration(for path: ArraySlice<String>) -> ConfigurationNode {
            guard let current = path.first else {
                return self
            }
            guard let child = children[current] else {
                return self
            }
            return child.configuration(for: path.dropFirst())
        }
    }

    private final class ConfigurationStore {
        private let root: ConfigurationNode

        init(root: Constant.Logging.Node) {
            self.root = ConfigurationNode(node: root, parent: nil)
        }

        func configuration(for path: [String]) -> ConfigurationNode {
            guard !path.isEmpty else {
                return root
            }
            return root.configuration(for: ArraySlice(path))
        }
    }

    private enum Identifier {
        static let logStoreQueue = "com.hound.logger.store"
        static let outputQueue = "com.hound.logger.output"
    }

    private static let configurationStore = ConfigurationStore(root: Constant.Logging.configurationRoot)
    private static let timeFormat: HoundDateFormat = .template("HH:mm:ss")
    private static let logStoreQueue = DispatchQueue(label: Identifier.logStoreQueue, attributes: .concurrent)
    private static var logStore: [String] = []
    private static let outputQueue = DispatchQueue(label: Identifier.outputQueue, qos: .utility)

    static var logs: [String] {
        logStoreQueue.sync {
            logStore
        }
    }

    static let general = HoundLogger(path: ["general"], category: "General")

    struct App {
        static let root = HoundLogger(path: ["app"], category: "App")
        static let lifecycle = HoundLogger(path: ["app", "lifecycle"], category: "App Lifecycle")
        static let configuration = HoundLogger(path: ["app", "configuration"], category: "App Configuration")
        static let diagnostics = HoundLogger(path: ["app", "diagnostics"], category: "App Diagnostics")
        static let services = HoundLogger(path: ["app", "services"], category: "App Services")
    }

    struct Network {
        static let root = HoundLogger(path: ["network"], category: "Network")
        static let request = HoundLogger(path: ["network", "request"], category: "Network Request")
        static let response = HoundLogger(path: ["network", "response"], category: "Network Response")
        static let queue = HoundLogger(path: ["network", "queue"], category: "Network Queue")
        static let connectivity = HoundLogger(path: ["network", "connectivity"], category: "Network Connectivity")
    }

    struct UI {
        static let root = HoundLogger(path: ["ui"], category: "UI")
        static let presentation = HoundLogger(path: ["ui", "presentation"], category: "UI Presentation")
        static let logs = HoundLogger(path: ["ui", "logs"], category: "UI Logs")
        static let components = HoundLogger(path: ["ui", "components"], category: "UI Components")
        static let controllers = HoundLogger(path: ["ui", "controllers"], category: "UI Controllers")
        static let feedback = HoundLogger(path: ["ui", "feedback"], category: "UI Feedback")
        static let utilities = HoundLogger(path: ["ui", "utilities"], category: "UI Utilities")
    }

    struct Features {
        static let root = HoundLogger(path: ["features"], category: "Features")
        static let authentication = HoundLogger(path: ["features", "authentication"], category: "Authentication")
        static let purchases = HoundLogger(path: ["features", "purchases"], category: "Purchases")
        static let reminders = HoundLogger(path: ["features", "reminders"], category: "Reminders")
        static let guidance = HoundLogger(path: ["features", "guidance"], category: "Guidance")
        static let deviceFeedback = HoundLogger(path: ["features", "deviceFeedback"], category: "Device Feedback")
        static let liveActivities = HoundLogger(path: ["features", "liveActivities"], category: "Live Activities")
        static let sharing = HoundLogger(path: ["features", "sharing"], category: "Sharing")
        static let generation = HoundLogger(path: ["features", "generation"], category: "Generation")

        struct Notifications {
            static let root = HoundLogger(path: ["features", "notifications"], category: "Notifications")
            static let actions = HoundLogger(path: ["features", "notifications", "actions"], category: "Notification Actions")
            static let permissions = HoundLogger(path: ["features", "notifications", "permissions"], category: "Notification Permissions")
        }
    }

    struct DataStore {
        static let root = HoundLogger(path: ["data"], category: "Data")
        static let persistence = HoundLogger(path: ["data", "persistence"], category: "Data Persistence")
        static let media = HoundLogger(path: ["data", "media"], category: "Data Media")

        struct Configuration {
            static let root = HoundLogger(path: ["data", "configuration"], category: "Data Configuration")
            static let user = HoundLogger(path: ["data", "configuration", "user"], category: "User Configuration Data")
            static let local = HoundLogger(path: ["data", "configuration", "local"], category: "Local Configuration Data")
        }

        struct Account {
            static let root = HoundLogger(path: ["data", "account"], category: "Account Data")
            static let user = HoundLogger(path: ["data", "account", "user"], category: "User Account Data")
            static let family = HoundLogger(path: ["data", "account", "family"], category: "Family Account Data")
        }

        struct Offline {
            static let root = HoundLogger(path: ["data", "offline"], category: "Offline Data")
            static let manager = HoundLogger(path: ["data", "offline", "manager"], category: "Offline Data Manager")
            static let deletedObjects = HoundLogger(path: ["data", "offline", "deletedObjects"], category: "Offline Deleted Objects")
        }

        struct Global {
            static let root = HoundLogger(path: ["data", "global"], category: "Global Data")
            static let types = HoundLogger(path: ["data", "global", "types"], category: "Global Types Data")
        }
    }

    static let lifecycle = App.lifecycle
    static let apiRequest = Network.request
    static let apiResponse = Network.response

    struct Diagnostics {
        static let root = HoundLogger(path: ["diagnostics"], category: "Diagnostics")
        static let errors = HoundLogger(path: ["diagnostics", "errors"], category: "Diagnostics Errors")
    }

    private let logger: Logger
    private let category: String
    private let path: [String]
    private let forwardToLogger: Bool = false

    private init(path: [String], category: String) {
        logger = Logger(subsystem: Constant.Logging.subsystemIdentifier, category: category)
        self.category = category
        self.path = path
    }

    /// Generates a detailed string describing the provided value using Swift's `dump`.
    /// - Parameter value: The value to describe.
    /// - Returns: A string containing the type and all of its properties.
    static func describe(_ value: Any) -> String {
        var description = ""
        dump(value, to: &description)
        return description
    }

    private func formattedMessage(_ message: String, level: Level) -> String {
        let time = Date().houndFormatted(Self.timeFormat, displayTimeZone: TimeZone.current)
        return "\(time) [\(category)] [\(level.name.uppercased())] \(message)"
    }

    private func record(_ formatted: String) {
        Self.logStoreQueue.async(flags: .barrier) {
            Self.logStore.append(formatted)
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: .didAddHoundLog, object: formatted)
            }
        }
    }

    private func log(_ level: Level, message: String) {
        let configuration = Self.configurationStore.configuration(for: path)
        guard configuration.isEnabled, level >= configuration.minimumLevel else {
            return
        }

        let formatted = formattedMessage(message, level: level)
        Self.outputQueue.async {
            print(formatted)
        }
        record(formatted)

        guard forwardToLogger else {
            return
        }

        logger.log(level: level.osLogType, "\(message)")
    }

    func debug(_ message: String) {
        log(.debug, message: message)
    }

    func info(_ message: String) {
        log(.info, message: message)
    }

    func notice(_ message: String) {
        log(.notice, message: message)
    }

    func warning(_ message: String) {
        log(.warning, message: message)
    }

    func error(_ message: String) {
        log(.error, message: message)
    }

    func critical(_ message: String) {
        log(.critical, message: message)
    }
}
