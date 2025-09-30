//
//  AlarmsUpNextWidgetSnapshot.swift
//  HoundConstants
//
//  Created by Jonathan Xakellis on 9/30/25.
//

import Foundation

public struct AlarmsUpNextWidgetSnapshot: Codable, Equatable {
    public struct Reminder: Codable, Equatable, Identifiable {
        public let reminderUUID: UUID
        public let dogName: String
        public let emoji: String
        public let actionName: String
        public let isSnoozing: Bool
        public let executionDate: Date

        public var id: UUID { reminderUUID }

        public init(
            reminderUUID: UUID,
            dogName: String,
            emoji: String,
            actionName: String,
            isSnoozing: Bool,
            executionDate: Date
        ) {
            self.reminderUUID = reminderUUID
            self.dogName = dogName
            self.emoji = emoji
            self.actionName = actionName
            self.isSnoozing = isSnoozing
            self.executionDate = executionDate
        }
    }

    public let generatedAt: Date
    public let familyHasMultipleDogs: Bool
    public let reminders: [Reminder]

    public init(
        generatedAt: Date,
        familyHasMultipleDogs: Bool,
        reminders: [Reminder]
    ) {
        self.generatedAt = generatedAt
        self.familyHasMultipleDogs = familyHasMultipleDogs
        self.reminders = reminders
    }
}

public extension AlarmsUpNextWidgetSnapshot {
    static func placeholder(date: Date = Date()) -> AlarmsUpNextWidgetSnapshot {
        let sampleDate = date.addingTimeInterval(60.0 * 60.0)
        return AlarmsUpNextWidgetSnapshot(
            generatedAt: date,
            familyHasMultipleDogs: true,
            reminders: [
                Reminder(
                    reminderUUID: UUID(),
                    dogName: "Ginger",
                    emoji: "🚽",
                    actionName: "Potty",
                    isSnoozing: false,
                    executionDate: sampleDate
                ),
                Reminder(
                    reminderUUID: UUID(),
                    dogName: "Ginger",
                    emoji: "🍗",
                    actionName: "Feed",
                    isSnoozing: false,
                    executionDate: sampleDate.addingTimeInterval(60.0 * 60.0)
                )
            ]
        )
    }
}
