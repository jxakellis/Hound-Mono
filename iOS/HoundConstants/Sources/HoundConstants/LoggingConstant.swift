//
//  LoggingConstant.swift
//  HoundConstants
//
//  Created by OpenAI on 8/6/24.
//

import Foundation

extension Constant {
    public enum Logging {
        public enum Level: Int, Sendable {
            case debug = 0
            case info = 1
            case notice = 2
            case warning = 3
            case error = 4
            case critical = 5
        }

        public struct Node: Sendable {
            public let identifier: String
            public let isEnabled: Bool
            public let minimumLevel: Level
            public let children: [Node]

            public init(
                identifier: String,
                isEnabled: Bool,
                minimumLevel: Level,
                children: [Node]
            ) {
                self.identifier = identifier
                self.isEnabled = isEnabled
                self.minimumLevel = minimumLevel
                self.children = children
            }
        }

        public static let subsystemIdentifier: String = "com.houndorganizer.Hound"

        public static let configurationRoot: Node = Node(
            identifier: "hound",
            isEnabled: true,
            minimumLevel: .debug,
            children: [
                Node(
                    identifier: "general",
                    isEnabled: true,
                    minimumLevel: .debug,
                    children: []
                ),
                Node(
                    identifier: "app",
                    isEnabled: true,
                    minimumLevel: .debug,
                    children: [
                        Node(
                            identifier: "lifecycle",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        ),
                        Node(
                            identifier: "configuration",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        ),
                        Node(
                            identifier: "diagnostics",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        ),
                        Node(
                            identifier: "services",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        )
                    ]
                ),
                Node(
                    identifier: "network",
                    isEnabled: true,
                    minimumLevel: .debug,
                    children: [
                        Node(
                            identifier: "request",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        ),
                        Node(
                            identifier: "response",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        ),
                        Node(
                            identifier: "queue",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        ),
                        Node(
                            identifier: "connectivity",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        )
                    ]
                ),
                Node(
                    identifier: "ui",
                    isEnabled: true,
                    minimumLevel: .debug,
                    children: [
                        Node(
                            identifier: "presentation",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        ),
                        Node(
                            identifier: "logs",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        ),
                        Node(
                            identifier: "components",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        ),
                        Node(
                            identifier: "controllers",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        ),
                        Node(
                            identifier: "feedback",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        ),
                        Node(
                            identifier: "utilities",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        )
                    ]
                ),
                Node(
                    identifier: "features",
                    isEnabled: true,
                    minimumLevel: .debug,
                    children: [
                        Node(
                            identifier: "authentication",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        ),
                        Node(
                            identifier: "purchases",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        ),
                        Node(
                            identifier: "reminders",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        ),
                        Node(
                            identifier: "notifications",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: [
                                Node(
                                    identifier: "actions",
                                    isEnabled: true,
                                    minimumLevel: .debug,
                                    children: []
                                ),
                                Node(
                                    identifier: "permissions",
                                    isEnabled: true,
                                    minimumLevel: .debug,
                                    children: []
                                )
                            ]
                        ),
                        Node(
                            identifier: "guidance",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        ),
                        Node(
                            identifier: "deviceFeedback",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        ),
                        Node(
                            identifier: "liveActivities",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        ),
                        Node(
                            identifier: "sharing",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        ),
                        Node(
                            identifier: "generation",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        )
                    ]
                ),
                Node(
                    identifier: "data",
                    isEnabled: true,
                    minimumLevel: .debug,
                    children: [
                        Node(
                            identifier: "persistence",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        ),
                        Node(
                            identifier: "configuration",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: [
                                Node(
                                    identifier: "user",
                                    isEnabled: true,
                                    minimumLevel: .debug,
                                    children: []
                                ),
                                Node(
                                    identifier: "local",
                                    isEnabled: true,
                                    minimumLevel: .debug,
                                    children: []
                                )
                            ]
                        ),
                        Node(
                            identifier: "account",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: [
                                Node(
                                    identifier: "user",
                                    isEnabled: true,
                                    minimumLevel: .debug,
                                    children: []
                                ),
                                Node(
                                    identifier: "family",
                                    isEnabled: true,
                                    minimumLevel: .debug,
                                    children: []
                                )
                            ]
                        ),
                        Node(
                            identifier: "offline",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: [
                                Node(
                                    identifier: "manager",
                                    isEnabled: true,
                                    minimumLevel: .debug,
                                    children: []
                                ),
                                Node(
                                    identifier: "deletedObjects",
                                    isEnabled: true,
                                    minimumLevel: .debug,
                                    children: []
                                )
                            ]
                        ),
                        Node(
                            identifier: "global",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: [
                                Node(
                                    identifier: "types",
                                    isEnabled: true,
                                    minimumLevel: .debug,
                                    children: []
                                )
                            ]
                        ),
                        Node(
                            identifier: "media",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        )
                    ]
                ),
                Node(
                    identifier: "diagnostics",
                    isEnabled: true,
                    minimumLevel: .debug,
                    children: [
                        Node(
                            identifier: "errors",
                            isEnabled: true,
                            minimumLevel: .debug,
                            children: []
                        )
                    ]
                )
            ]
        )
    }
}
