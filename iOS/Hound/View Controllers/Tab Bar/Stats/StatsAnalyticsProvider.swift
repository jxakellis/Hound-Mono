//
//  StatsAnalyticsProvider.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

// MARK: - StatsDailyBreakdown

struct StatsDailyBreakdown {
    struct Segment {
        let logActionType: LogActionType
        let count: Int
    }

    let date: Date
    let totalCount: Int
    let segments: [Segment]
}

// MARK: - StatsHourlyBin

struct StatsHourlyBin {
    let hour: Int
    let count: Int
}

// MARK: - StatsBinSize

enum StatsBinSize: CaseIterable {
    case hourly
    case daily
    case weekly
    case monthly

    var displayName: String {
        switch self {
        case .hourly:
            return "Hourly"
        case .daily:
            return "Daily"
        case .weekly:
            return "Weekly"
        case .monthly:
            return "Monthly"
        }
    }

    var calendarComponent: Calendar.Component {
        switch self {
        case .hourly:
            return .hour
        case .daily:
            return .day
        case .weekly:
            return .weekOfYear
        case .monthly:
            return .month
        }
    }
}

// MARK: - StatsTimeRange

enum StatsTimeRange: CaseIterable {
    case pastDay
    case pastWeek
    case pastTwoWeeks
    case pastMonth
    case pastThreeMonths

    var displayName: String {
        switch self {
        case .pastDay:
            return "Past Day"
        case .pastWeek:
            return "Past Week"
        case .pastTwoWeeks:
            return "Past 2 Weeks"
        case .pastMonth:
            return "Past Month"
        case .pastThreeMonths:
            return "Past 3 Months"
        }
    }

    var description: String {
        switch self {
        case .pastDay:
            return "Aggregated from the last 24 hours"
        case .pastWeek:
            return "Aggregated from the last 7 days"
        case .pastTwoWeeks:
            return "Aggregated from the last 14 days"
        case .pastMonth:
            return "Aggregated from the last month"
        case .pastThreeMonths:
            return "Aggregated from the last 3 months"
        }
    }

    func startDate(using calendar: Calendar, referenceDate: Date) -> Date {
        switch self {
        case .pastDay:
            return calendar.date(byAdding: .day, value: -1, to: referenceDate) ?? referenceDate
        case .pastWeek:
            return calendar.date(byAdding: .day, value: -7, to: referenceDate) ?? referenceDate
        case .pastTwoWeeks:
            return calendar.date(byAdding: .day, value: -14, to: referenceDate) ?? referenceDate
        case .pastMonth:
            return calendar.date(byAdding: .month, value: -1, to: referenceDate) ?? referenceDate
        case .pastThreeMonths:
            return calendar.date(byAdding: .month, value: -3, to: referenceDate) ?? referenceDate
        }
    }
}

// MARK: - StatsAnalyticsProvider

struct StatsAnalyticsProvider {
    private let dogManager: DogManager
    private let calendar: Calendar

    init(dogManager: DogManager, calendar: Calendar) {
        self.dogManager = dogManager
        self.calendar = calendar
    }

    // MARK: - Accessors

    func earliestLogDate() -> Date? {
        var earliestDate: Date?
        for dog in dogManager.dogs {
            for log in dog.logManager.dogLogs {
                if let existingDate = earliestDate {
                    earliestDate = min(existingDate, log.logStartDate)
                }
                else {
                    earliestDate = log.logStartDate
                }
            }
        }
        return earliestDate
    }

    // MARK: - Daily Analytics

    func dailyBreakdowns(last numberOfDays: Int, referenceDate: Date = Date()) -> [StatsDailyBreakdown] {
        guard numberOfDays > 0 else { return [] }

        let referenceDayStart = calendar.startOfDay(for: referenceDate)
        let earliestDayStart = calendar.date(byAdding: .day, value: -(numberOfDays - 1), to: referenceDayStart) ?? referenceDayStart

        var dayStarts: [Date] = []
        for offset in 0 ..< numberOfDays {
            if let date = calendar.date(byAdding: .day, value: offset, to: earliestDayStart) {
                dayStarts.append(date)
            }
        }

        var countsByDay: [Date: [Int: Int]] = [:]
        for day in dayStarts {
            countsByDay[day] = [:]
        }

        let latestIncludedDate = referenceDate

        // TODO it is probably more efficency to use the cached dog logs for each dog, since it persists the sort order and allows us to not have to go through it every time
        for dog in dogManager.dogs {
            for log in dog.logManager.dogLogs {
                let logDate = log.logStartDate
                guard logDate >= earliestDayStart, logDate <= latestIncludedDate else { continue }
                let dayStart = calendar.startOfDay(for: logDate)
                guard countsByDay[dayStart] != nil else { continue }
                var dayCounts = countsByDay[dayStart] ?? [:]
                dayCounts[log.logActionTypeId, default: 0] += 1
                countsByDay[dayStart] = dayCounts
            }
        }

        let sortedLogActionTypes = StatsLogActionTypeColorProvider.sortedLogActionTypes()

        return dayStarts.map { dayStart -> StatsDailyBreakdown in
            let dayCounts = countsByDay[dayStart] ?? [:]
            let segments: [StatsDailyBreakdown.Segment] = sortedLogActionTypes.compactMap { actionType in
                let count = dayCounts[actionType.logActionTypeId] ?? 0
                guard count > 0 else { return nil }
                return StatsDailyBreakdown.Segment(logActionType: actionType, count: count)
            }
            let total = dayCounts.values.reduce(0, +)
            return StatsDailyBreakdown(date: dayStart, totalCount: total, segments: segments)
        }
    }

    func aggregatedBreakdowns(binSize: StatsBinSize, count: Int, referenceDate: Date = Date()) -> [StatsDailyBreakdown] {
        guard count > 0 else { return [] }

        switch binSize {
        case .hourly:
            return []
        case .daily:
            return dailyBreakdowns(last: count, referenceDate: referenceDate)
        case .weekly:
            return weeklyBreakdowns(last: count, referenceDate: referenceDate)
        case .monthly:
            return monthlyBreakdowns(last: count, referenceDate: referenceDate)
        }
    }

    // MARK: - Hourly Analytics

    func hourlyBins(range: StatsTimeRange, referenceDate: Date = Date()) -> [StatsHourlyBin] {
        var bins: [StatsHourlyBin] = []
        bins.reserveCapacity(24)

        let startDate = range.startDate(using: calendar, referenceDate: referenceDate)
        var counts = Array(repeating: 0, count: 24)

        // TODO it is probably more efficency to use the cached dog logs for each dog, since it persists the sort order and allows us to not have to go through it every time
        for dog in dogManager.dogs {
            for log in dog.logManager.dogLogs {
                let logDate = log.logStartDate
                guard logDate >= startDate, logDate <= referenceDate else { continue }
                let hour = calendar.component(.hour, from: logDate)
                guard hour >= 0, hour < counts.count else { continue }
                counts[hour] += 1
            }
        }

        for (hour, count) in counts.enumerated() {
            bins.append(StatsHourlyBin(hour: hour, count: count))
        }

        return bins
    }

    // MARK: - Private Helpers

    private func weekStart(for referenceDate: Date) -> Date {
        if let weekInterval = calendar.dateInterval(of: .weekOfYear, for: referenceDate) {
            return weekInterval.start
        }
        return calendar.startOfDay(for: referenceDate)
    }

    private func monthStart(for referenceDate: Date) -> Date {
        if let monthInterval = calendar.dateInterval(of: .month, for: referenceDate) {
            return monthInterval.start
        }
        return calendar.startOfDay(for: referenceDate)
    }

    private func weeklyBreakdowns(last numberOfWeeks: Int, referenceDate: Date) -> [StatsDailyBreakdown] {
        guard numberOfWeeks > 0 else { return [] }

        let referenceWeekStart = weekStart(for: referenceDate)
        guard let earliestWeekStart = calendar.date(byAdding: .weekOfYear, value: -(numberOfWeeks - 1), to: referenceWeekStart) else {
            return []
        }

        var weekStarts: [Date] = []
        for offset in 0 ..< numberOfWeeks {
            if let start = calendar.date(byAdding: .weekOfYear, value: offset, to: earliestWeekStart) {
                weekStarts.append(start)
            }
        }

        var countsByWeek: [Date: [Int: Int]] = [:]
        for start in weekStarts {
            countsByWeek[start] = [:]
        }

        let latestIncludedDate = referenceDate

        for dog in dogManager.dogs {
            for log in dog.logManager.dogLogs {
                let logDate = log.logStartDate
                guard logDate >= earliestWeekStart, logDate <= latestIncludedDate else { continue }
                let weekStart = weekStart(for: logDate)
                guard weekStart >= earliestWeekStart, weekStart <= referenceWeekStart else { continue }
                var weekCounts = countsByWeek[weekStart] ?? [:]
                weekCounts[log.logActionTypeId, default: 0] += 1
                countsByWeek[weekStart] = weekCounts
            }
        }

        let sortedLogActionTypes = StatsLogActionTypeColorProvider.sortedLogActionTypes()

        return weekStarts.map { start -> StatsDailyBreakdown in
            let counts = countsByWeek[start] ?? [:]
            let segments: [StatsDailyBreakdown.Segment] = sortedLogActionTypes.compactMap { actionType in
                let count = counts[actionType.logActionTypeId] ?? 0
                guard count > 0 else { return nil }
                return StatsDailyBreakdown.Segment(logActionType: actionType, count: count)
            }
            let total = counts.values.reduce(0, +)
            return StatsDailyBreakdown(date: start, totalCount: total, segments: segments)
        }
    }

    private func monthlyBreakdowns(last numberOfMonths: Int, referenceDate: Date) -> [StatsDailyBreakdown] {
        guard numberOfMonths > 0 else { return [] }

        let referenceMonthStart = monthStart(for: referenceDate)
        guard let earliestMonthStart = calendar.date(byAdding: .month, value: -(numberOfMonths - 1), to: referenceMonthStart) else {
            return []
        }

        var monthStarts: [Date] = []
        for offset in 0 ..< numberOfMonths {
            if let start = calendar.date(byAdding: .month, value: offset, to: earliestMonthStart) {
                monthStarts.append(start)
            }
        }

        var countsByMonth: [Date: [Int: Int]] = [:]
        for start in monthStarts {
            countsByMonth[start] = [:]
        }

        let latestIncludedDate = referenceDate

        for dog in dogManager.dogs {
            for log in dog.logManager.dogLogs {
                let logDate = log.logStartDate
                guard logDate >= earliestMonthStart, logDate <= latestIncludedDate else { continue }
                let monthStart = monthStart(for: logDate)
                guard monthStart >= earliestMonthStart, monthStart <= referenceMonthStart else { continue }
                var monthCounts = countsByMonth[monthStart] ?? [:]
                monthCounts[log.logActionTypeId, default: 0] += 1
                countsByMonth[monthStart] = monthCounts
            }
        }

        let sortedLogActionTypes = StatsLogActionTypeColorProvider.sortedLogActionTypes()

        return monthStarts.map { start -> StatsDailyBreakdown in
            let counts = countsByMonth[start] ?? [:]
            let segments: [StatsDailyBreakdown.Segment] = sortedLogActionTypes.compactMap { actionType in
                let count = counts[actionType.logActionTypeId] ?? 0
                guard count > 0 else { return nil }
                return StatsDailyBreakdown.Segment(logActionType: actionType, count: count)
            }
            let total = counts.values.reduce(0, +)
            return StatsDailyBreakdown(date: start, totalCount: total, segments: segments)
        }
    }
}

// MARK: - StatsLogActionTypeColorProvider

private enum StatsLogActionTypeColorProvider {
    // TODO me might want to add color as a property of the log action types in the future
    private static let palette: [UIColor] = [
        UIColor.systemBlue,
        UIColor.systemGreen,
        UIColor.systemOrange,
        UIColor.systemPurple,
        UIColor.systemTeal,
        UIColor.systemPink,
        UIColor.systemIndigo,
        UIColor.systemBrown,
        UIColor.systemRed,
        UIColor.systemMint,
        UIColor.systemCyan,
        UIColor.systemYellow
    ]

    private static var cachedAssignments: [Int: UIColor] = [:]
    private static var cachedIdentifiers: [Int] = []

    static func color(for logActionTypeId: Int) -> UIColor {
        let currentActionTypes = sortedLogActionTypes()
        let identifiers = currentActionTypes.map(\.logActionTypeId)
        if identifiers != cachedIdentifiers {
            cachedIdentifiers = identifiers
            cachedAssignments = [:]
            for (index, actionType) in currentActionTypes.enumerated() {
                let paletteIndex = index % palette.count
                cachedAssignments[actionType.logActionTypeId] = palette[paletteIndex]
            }
        }

        return cachedAssignments[logActionTypeId] ?? UIColor.systemGray
    }

    static func sortedLogActionTypes() -> [LogActionType] {
        return GlobalTypes.shared.logActionTypes.sorted { lhs, rhs in
            if lhs.sortOrder != rhs.sortOrder {
                return lhs.sortOrder < rhs.sortOrder
            }
            return lhs.logActionTypeId < rhs.logActionTypeId
        }
    }
}

// MARK: - LogActionType + StatsColor

extension LogActionType {
    var statsColor: UIColor {
        return StatsLogActionTypeColorProvider.color(for: logActionTypeId)
    }
}
