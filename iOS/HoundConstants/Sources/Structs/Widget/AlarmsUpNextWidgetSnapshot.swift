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

public extension AlarmsUpNextWidgetSnapshot.Reminder {
    func updating(
        isSnoozing: Bool? = nil,
        executionDate: Date? = nil
    ) -> AlarmsUpNextWidgetSnapshot.Reminder {
        return AlarmsUpNextWidgetSnapshot.Reminder(
            reminderUUID: reminderUUID,
            dogName: dogName,
            emoji: emoji,
            actionName: actionName,
            isSnoozing: isSnoozing ?? self.isSnoozing,
            executionDate: executionDate ?? self.executionDate
        )
    }
}

extension AlarmsUpNextWidgetSnapshot {
    public static func placeholder(date: Date = Date()) -> AlarmsUpNextWidgetSnapshot {
        let hour: TimeInterval = 60.0 * 60.0
        let minute: TimeInterval = 60.0
        let firstSampleDate = date.addingTimeInterval((3.0 * hour) + (3.0 * minute))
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
                    executionDate: firstSampleDate
                ),
                Reminder(
                    reminderUUID: UUID(),
                    dogName: "Ginger",
                    emoji: "🍗",
                    actionName: "Feed",
                    isSnoozing: false,
                    executionDate: firstSampleDate.addingTimeInterval((2.0 * hour) + (4.0 * minute))
                )
            ]
        )
    }

    public func upcomingReminders(relativeTo referenceDate: Date) -> [Reminder] {
        reminders
            .filter { $0.executionDate >= referenceDate }
            .sorted { $0.executionDate < $1.executionDate }
    }

    public func upcomingReminders(relativeTo referenceDate: Date, maximumCount: Int) -> [Reminder] {
        guard maximumCount > 0 else { return [] }
        let upcoming = upcomingReminders(relativeTo: referenceDate)
        if upcoming.count <= maximumCount { return upcoming }
        return Array(upcoming.prefix(maximumCount))
    }

    public func isStale(relativeTo referenceDate: Date, allowedAge: TimeInterval) -> Bool {
        referenceDate.timeIntervalSince(generatedAt) > allowedAge
    }

    public func upcomingReminderCount(relativeTo referenceDate: Date) -> Int {
        reminders.reduce(into: 0) { count, reminder in
            if reminder.executionDate >= referenceDate {
                count += 1
            }
        }
    }
}
