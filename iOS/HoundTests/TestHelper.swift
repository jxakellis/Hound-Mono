//
//  TestHelper.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/27/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation
@testable import Hound

enum TestHelper {
    enum Time {
        enum Zone {}
        enum Calendar {}
        enum Date {}
    }
    
    enum Reminder {
        enum Components {
            enum Weekdays {}
        }
        
        enum Builder {}
    }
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
        return gregorian(in: TestHelper.Time.Zone.utc)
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
    
    static func iso8601OrNil(_ string: String) -> Foundation.Date? {
        return string.formatISO8601IntoDate()
    }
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

extension TestHelper.Reminder.Components.Weekdays {
    static var everyday: [Weekday] {
        return Weekday.allCases
    }
    
    static var weekdays: [Weekday] {
        return [.monday, .tuesday, .wednesday, .thursday, .friday]
    }
    
    static var weekends: [Weekday] {
        return [.sunday, .saturday]
    }
}

extension TestHelper.Reminder.Builder {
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
        let resolvedCountdown = countdownComponents ?? countdownInterval.map(TestHelper.Reminder.Components.countdown)
        let resolvedWeekly = weeklyComponents ?? weekly.map { TestHelper.Reminder.Components.weekly(days: $0.days, hour: $0.hour, minute: $0.minute, skipped: $0.skipped) }
        let resolvedMonthly = monthlyComponents ?? monthly.map { TestHelper.Reminder.Components.monthly(day: $0.day, hour: $0.hour, minute: $0.minute, skipped: $0.skipped) }
        let resolvedOneTime = oneTimeComponents ?? oneTimeDate.map(TestHelper.Reminder.Components.oneTime)
        let resolvedSnooze = snoozeComponents ?? snoozeInterval.map(TestHelper.Reminder.Components.snooze)
        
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
    
    static func countdown(
        basis: Foundation.Date,
        timeZone: Foundation.TimeZone? = TestHelper.Time.Zone.utc,
        interval: TimeInterval,
        uuid: UUID? = nil,
        isEnabled: Bool = true,
        isTriggerResult: Bool = false,
        actionTypeId: Int? = nil,
        customActionName: String? = nil,
        snoozeInterval: TimeInterval? = nil,
        snoozeComponents: SnoozeComponents? = nil
    ) -> Reminder {
        return make(
            uuid: uuid,
            type: .countdown,
            basis: basis,
            timeZone: timeZone,
            isEnabled: isEnabled,
            isTriggerResult: isTriggerResult,
            actionTypeId: actionTypeId,
            customActionName: customActionName,
            countdownInterval: interval,
            snoozeInterval: snoozeInterval,
            snoozeComponents: snoozeComponents
        )
    }
    
    static func weekly(
        basis: Foundation.Date,
        timeZone: Foundation.TimeZone? = TestHelper.Time.Zone.utc,
        days: [Weekday],
        hour: Int,
        minute: Int,
        skipped: Foundation.Date? = nil,
        uuid: UUID? = nil,
        isEnabled: Bool = true,
        isTriggerResult: Bool = false,
        actionTypeId: Int? = nil,
        customActionName: String? = nil,
        snoozeInterval: TimeInterval? = nil,
        snoozeComponents: SnoozeComponents? = nil
    ) -> Reminder {
        return make(
            uuid: uuid,
            type: .weekly,
            basis: basis,
            timeZone: timeZone,
            isEnabled: isEnabled,
            isTriggerResult: isTriggerResult,
            actionTypeId: actionTypeId,
            customActionName: customActionName,
            weekly: (days: days, hour: hour, minute: minute, skipped: skipped),
            snoozeInterval: snoozeInterval,
            snoozeComponents: snoozeComponents
        )
    }
    
    static func monthly(
        basis: Foundation.Date,
        timeZone: Foundation.TimeZone? = TestHelper.Time.Zone.utc,
        day: Int,
        hour: Int,
        minute: Int,
        skipped: Foundation.Date? = nil,
        uuid: UUID? = nil,
        isEnabled: Bool = true,
        isTriggerResult: Bool = false,
        actionTypeId: Int? = nil,
        customActionName: String? = nil,
        snoozeInterval: TimeInterval? = nil,
        snoozeComponents: SnoozeComponents? = nil
    ) -> Reminder {
        return make(
            uuid: uuid,
            type: .monthly,
            basis: basis,
            timeZone: timeZone,
            isEnabled: isEnabled,
            isTriggerResult: isTriggerResult,
            actionTypeId: actionTypeId,
            customActionName: customActionName,
            monthly: (day: day, hour: hour, minute: minute, skipped: skipped),
            snoozeInterval: snoozeInterval,
            snoozeComponents: snoozeComponents
        )
    }
    
    static func oneTime(
        basis: Foundation.Date,
        timeZone: Foundation.TimeZone? = TestHelper.Time.Zone.utc,
        fireDate: Foundation.Date,
        uuid: UUID? = nil,
        isEnabled: Bool = true,
        isTriggerResult: Bool = false,
        actionTypeId: Int? = nil,
        customActionName: String? = nil,
        snoozeInterval: TimeInterval? = nil,
        snoozeComponents: SnoozeComponents? = nil
    ) -> Reminder {
        return make(
            uuid: uuid,
            type: .oneTime,
            basis: basis,
            timeZone: timeZone,
            isEnabled: isEnabled,
            isTriggerResult: isTriggerResult,
            actionTypeId: actionTypeId,
            customActionName: customActionName,
            oneTimeDate: fireDate,
            snoozeInterval: snoozeInterval,
            snoozeComponents: snoozeComponents
        )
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
        return Builder.make(
            uuid: uuid,
            type: type,
            basis: basis,
            timeZone: timeZone,
            isEnabled: isEnabled,
            isTriggerResult: isTriggerResult,
            actionTypeId: actionTypeId,
            customActionName: customActionName,
            countdownInterval: countdownInterval,
            countdownComponents: countdownComponents,
            weekly: weekly,
            weeklyComponents: weeklyComponents,
            monthly: monthly,
            monthlyComponents: monthlyComponents,
            oneTimeDate: oneTimeDate,
            oneTimeComponents: oneTimeComponents,
            snoozeInterval: snoozeInterval,
            snoozeComponents: snoozeComponents
        )
    }
    
    static func makeCountdown(
        basis: Foundation.Date,
        timeZone: Foundation.TimeZone? = TestHelper.Time.Zone.utc,
        interval: TimeInterval,
        uuid: UUID? = nil,
        isEnabled: Bool = true,
        isTriggerResult: Bool = false,
        actionTypeId: Int? = nil,
        customActionName: String? = nil,
        snoozeInterval: TimeInterval? = nil,
        snoozeComponents: SnoozeComponents? = nil
    ) -> Reminder {
        return Builder.countdown(
            basis: basis,
            timeZone: timeZone,
            interval: interval,
            uuid: uuid,
            isEnabled: isEnabled,
            isTriggerResult: isTriggerResult,
            actionTypeId: actionTypeId,
            customActionName: customActionName,
            snoozeInterval: snoozeInterval,
            snoozeComponents: snoozeComponents
        )
    }
    
    static func makeWeekly(
        basis: Foundation.Date,
        timeZone: Foundation.TimeZone? = TestHelper.Time.Zone.utc,
        days: [Weekday],
        hour: Int,
        minute: Int,
        skipped: Foundation.Date? = nil,
        uuid: UUID? = nil,
        isEnabled: Bool = true,
        isTriggerResult: Bool = false,
        actionTypeId: Int? = nil,
        customActionName: String? = nil,
        snoozeInterval: TimeInterval? = nil,
        snoozeComponents: SnoozeComponents? = nil
    ) -> Reminder {
        return Builder.weekly(
            basis: basis,
            timeZone: timeZone,
            days: days,
            hour: hour,
            minute: minute,
            skipped: skipped,
            uuid: uuid,
            isEnabled: isEnabled,
            isTriggerResult: isTriggerResult,
            actionTypeId: actionTypeId,
            customActionName: customActionName,
            snoozeInterval: snoozeInterval,
            snoozeComponents: snoozeComponents
        )
    }
    
    static func makeMonthly(
        basis: Foundation.Date,
        timeZone: Foundation.TimeZone? = TestHelper.Time.Zone.utc,
        day: Int,
        hour: Int,
        minute: Int,
        skipped: Foundation.Date? = nil,
        uuid: UUID? = nil,
        isEnabled: Bool = true,
        isTriggerResult: Bool = false,
        actionTypeId: Int? = nil,
        customActionName: String? = nil,
        snoozeInterval: TimeInterval? = nil,
        snoozeComponents: SnoozeComponents? = nil
    ) -> Reminder {
        return Builder.monthly(
            basis: basis,
            timeZone: timeZone,
            day: day,
            hour: hour,
            minute: minute,
            skipped: skipped,
            uuid: uuid,
            isEnabled: isEnabled,
            isTriggerResult: isTriggerResult,
            actionTypeId: actionTypeId,
            customActionName: customActionName,
            snoozeInterval: snoozeInterval,
            snoozeComponents: snoozeComponents
        )
    }
    
    static func makeOneTime(
        basis: Foundation.Date,
        timeZone: Foundation.TimeZone? = TestHelper.Time.Zone.utc,
        fireDate: Foundation.Date,
        uuid: UUID? = nil,
        isEnabled: Bool = true,
        isTriggerResult: Bool = false,
        actionTypeId: Int? = nil,
        customActionName: String? = nil,
        snoozeInterval: TimeInterval? = nil,
        snoozeComponents: SnoozeComponents? = nil
    ) -> Reminder {
        return Builder.oneTime(
            basis: basis,
            timeZone: timeZone,
            fireDate: fireDate,
            uuid: uuid,
            isEnabled: isEnabled,
            isTriggerResult: isTriggerResult,
            actionTypeId: actionTypeId,
            customActionName: customActionName,
            snoozeInterval: snoozeInterval,
            snoozeComponents: snoozeComponents
        )
    }
}
