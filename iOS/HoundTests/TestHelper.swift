//
//  TestHelper.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/27/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation
@testable import Hound

enum TestHelper {}

extension TestHelper {
    enum Time {}
    enum Reminder {}

    typealias TimeZone = Time.Zone
    typealias Calendar = Time.Calendar
    typealias Date = Time.Date
    typealias ReminderComponents = Reminder.Components
}

extension TestHelper.Time {
    enum Zone {}
    enum Calendar {}
    enum Date {}
}

extension TestHelper.Time.Zone {
    static var utc: Foundation.TimeZone {
        return Foundation.TimeZone.houndUTC
    }

    static func named(_ identifier: String) -> Foundation.TimeZone {
        guard let timeZone = Foundation.TimeZone(identifier: identifier) else {
            preconditionFailure("Invalid time zone identifier: \(identifier)")
        }
        return timeZone
    }
}

extension TestHelper.Time.Calendar {
    static var utc: Foundation.Calendar {
        return gregorian(in: Zone.utc)
    }

    static func gregorian(in timeZone: Foundation.TimeZone) -> Foundation.Calendar {
        var calendar = Foundation.Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }
}

extension TestHelper.Time.Date {
    static func iso8601(_ string: String) -> Foundation.Date {
        guard let date = string.formatISO8601IntoDate() else {
            preconditionFailure("Invalid ISO-8601 date string: \(string)")
        }
        return date
    }
}

extension TestHelper.Reminder {
    enum Components {}
}

extension TestHelper.Reminder.Components {
    static func countdown(_ interval: TimeInterval?) -> CountdownComponents {
        return CountdownComponents(executionInterval: interval)
    }

    static func weekly(days: [Weekday], hour: Int, minute: Int, skipped: Foundation.Date?) -> WeeklyComponents {
        let components = WeeklyComponents()
        _ = components.setZonedWeekdays(days)
        components.zonedHour = hour
        components.zonedMinute = minute
        components.skippedDate = skipped
        return components
    }

    static func monthly(day: Int, hour: Int, minute: Int, skipped: Foundation.Date?) -> MonthlyComponents {
        return MonthlyComponents(zonedDay: day, zonedHour: hour, zonedMinute: minute, skippedDate: skipped)
    }

    static func oneTime(date: Foundation.Date) -> OneTimeComponents {
        return OneTimeComponents(oneTimeDate: date)
    }

    static func snooze(_ interval: TimeInterval?) -> SnoozeComponents {
        return SnoozeComponents(executionInterval: interval)
    }
}

extension TestHelper.Reminder {
    static func make(
        uuid: UUID? = nil,
        type: ReminderType,
        basis: Foundation.Date,
        timeZone: Foundation.TimeZone? = nil,
        isEnabled: Bool = true,
        isTriggerResult: Bool = false,
        actionTypeId: Int? = nil,
        customActionName: String? = nil,
        countdownInterval: TimeInterval? = nil,
        countdownComponents: CountdownComponents? = nil,
        weekly: (days: [Weekday], hour: Int, minute: Int, skipped: Foundation.Date?)? = nil,
        weeklyComponents: WeeklyComponents? = nil,
        monthly: (day: Int, hour: Int, minute: Int, skipped: Foundation.Date?)? = nil,
        monthlyComponents: MonthlyComponents? = nil,
        oneTimeDate: Foundation.Date? = nil,
        oneTimeComponents: OneTimeComponents? = nil,
        snoozeInterval: TimeInterval? = nil,
        snoozeComponents: SnoozeComponents? = nil
    ) -> Reminder {
        let resolvedCountdown = countdownComponents ?? countdownInterval.map(ReminderComponents.countdown)
        let resolvedWeekly = weeklyComponents ?? weekly.map { ReminderComponents.weekly(days: $0.days, hour: $0.hour, minute: $0.minute, skipped: $0.skipped) }
        let resolvedMonthly = monthlyComponents ?? monthly.map { ReminderComponents.monthly(day: $0.day, hour: $0.hour, minute: $0.minute, skipped: $0.skipped) }
        let resolvedOneTime = oneTimeComponents ?? oneTimeDate.map(ReminderComponents.oneTime)
        let resolvedSnooze = snoozeComponents ?? snoozeInterval.map(ReminderComponents.snooze)

        return Reminder(
            reminderUUID: uuid,
            reminderActionTypeId: actionTypeId,
            reminderCustomActionName: customActionName,
            reminderType: type,
            reminderExecutionBasis: basis,
            reminderIsTriggerResult: isTriggerResult,
            reminderIsEnabled: isEnabled,
            reminderTimeZone: timeZone,
            countdownComponents: resolvedCountdown,
            weeklyComponents: resolvedWeekly,
            monthlyComponents: resolvedMonthly,
            oneTimeComponents: resolvedOneTime,
            snoozeComponents: resolvedSnooze
        )
    }
}
