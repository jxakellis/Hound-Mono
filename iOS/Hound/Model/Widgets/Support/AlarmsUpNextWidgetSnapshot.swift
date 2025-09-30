//
//  AlarmsUpNextWidgetSnapshot.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//

import Foundation

struct AlarmsUpNextWidgetSnapshot: Codable, Equatable {
    struct Reminder: Codable, Equatable, Identifiable {
        let reminderUUID: UUID
        let dogName: String
        let emoji: String
        let actionName: String
        let isSnoozing: Bool
        let executionDate: Date

        var id: UUID { reminderUUID }

        init(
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

    let generatedAt: Date
    let familyHasMultipleDogs: Bool
    let reminders: [Reminder]

    init(
        generatedAt: Date,
        familyHasMultipleDogs: Bool,
        reminders: [Reminder]
    ) {
        self.generatedAt = generatedAt
        self.familyHasMultipleDogs = familyHasMultipleDogs
        self.reminders = reminders
    }
}

extension AlarmsUpNextWidgetSnapshot {
    static func placeholder(date: Date = Date()) -> AlarmsUpNextWidgetSnapshot {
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

    func upcomingReminders(relativeTo referenceDate: Date) -> [Reminder] {
        reminders
            .filter { $0.executionDate >= referenceDate }
            .sorted { $0.executionDate < $1.executionDate }
    }

    func upcomingReminders(relativeTo referenceDate: Date, maximumCount: Int) -> [Reminder] {
        guard maximumCount > 0 else { return [] }
        let upcoming = upcomingReminders(relativeTo: referenceDate)
        if upcoming.count <= maximumCount { return upcoming }
        return Array(upcoming.prefix(maximumCount))
    }

    func isStale(relativeTo referenceDate: Date, allowedAge: TimeInterval) -> Bool {
        referenceDate.timeIntervalSince(generatedAt) > allowedAge
    }
}
