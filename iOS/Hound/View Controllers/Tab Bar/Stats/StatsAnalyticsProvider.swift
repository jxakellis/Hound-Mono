//
//  StatsAnalyticsProvider.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

enum StatsConstant {
    enum Week {
        static let firstWeekday: Int = 1
    }
}

// TODO TEST that logs from future dates are included and shown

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

// MARK: - StatsBinSize

enum StatsBinSize: CaseIterable {
    case hourly
    case daily
    case weekly

    var displayName: String {
        switch self {
        case .hourly:
            return "Hourly"
        case .daily:
            return "Daily"
        case .weekly:
            return "Weekly"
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

    private static let numberFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter
    }()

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

    func description(totalLogs: Int) -> String {
        let safeTotal = max(totalLogs, 0)
        let formattedTotal = StatsTimeRange.numberFormatter.string(from: NSNumber(value: safeTotal)) ?? "\(safeTotal)"

        switch self {
        case .pastDay:
            // Option 1: Showing \(formattedTotal) logs from the past 24 hours.
            // Option 2: Viewing \(formattedTotal) logs recorded during the last 24 hours.
            // Option 3: Tracking \(formattedTotal) logs captured within the past 24 hours.
            return "Showing \(formattedTotal) logs from the past 24 hours"
        case .pastWeek:
            // Option 1: Showing \(formattedTotal) logs from the past 7 days.
            // Option 2: Viewing \(formattedTotal) logs recorded over the last 7 days.
            // Option 3: Tracking \(formattedTotal) logs captured within the past 7 days.
            return "Showing \(formattedTotal) logs from the past 7 days"
        case .pastTwoWeeks:
            // Option 1: Showing \(formattedTotal) logs from the past 14 days.
            // Option 2: Viewing \(formattedTotal) logs recorded over the last 14 days.
            // Option 3: Tracking \(formattedTotal) logs captured within the past 14 days.
            return "Showing \(formattedTotal) logs from the past 14 days"
        case .pastMonth:
            // Option 1: Showing \(formattedTotal) logs from the past month.
            // Option 2: Viewing \(formattedTotal) logs recorded over the last month.
            // Option 3: Tracking \(formattedTotal) logs captured within the past month.
            return "Showing \(formattedTotal) logs from the past month"
        case .pastThreeMonths:
            // Option 1: Showing \(formattedTotal) logs from the past 3 months.
            // Option 2: Viewing \(formattedTotal) logs recorded over the last 3 months.
            // Option 3: Tracking \(formattedTotal) logs captured within the past 3 months.
            return "Showing \(formattedTotal) logs from the past 3 months"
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
    private let filter: LogsFilter
    private let sort: LogsSort
    private let evaluator: LogsFilterEvaluator

    init(dogManager: DogManager, calendar: Calendar, filter: LogsFilter, sort: LogsSort) {
        self.dogManager = dogManager
        self.calendar = calendar

        let filterCopy = (filter.copy() as? LogsFilter) ?? LogsFilter(dogManagerForDogUUIDs: dogManager)
        filterCopy.dogManagerForDogUUIDs = dogManager
        self.filter = filterCopy

        let sortCopy = (sort.copy() as? LogsSort) ?? LogsSort()
        self.sort = sortCopy

        evaluator = filterCopy.makeEvaluator()
    }

    // MARK: - Accessors

    func earliestLogDate() -> Date? {
        let sequences = dogManager.filteredLogSequences(
            filter: filter,
            sort: sort,
            limitPerDog: nil,
            evaluator: evaluator
        )

        var earliestDate: Date?
        for sequence in sequences {
            for log in sequence.logs {
                let logDate = log.logStartDate
                if let existingDate = earliestDate {
                    earliestDate = min(existingDate, logDate)
                }
                else {
                    earliestDate = logDate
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
        var countsByDay: [Date: [Int: Int]] = [:]
                var includedDayStarts: Set<Date> = []

                func ensureDayStart(_ dayStart: Date) {
                    if includedDayStarts.contains(dayStart) == false {
                        includedDayStarts.insert(dayStart)
                        dayStarts.append(dayStart)
                    }

                    if countsByDay[dayStart] == nil {
                        countsByDay[dayStart] = [:]
                    }
        }

        for offset in 0 ..< numberOfDays {
                    if let date = calendar.date(byAdding: .day, value: offset, to: earliestDayStart) {
                        let normalizedDay = calendar.startOfDay(for: date)
                        ensureDayStart(normalizedDay)
                    }
                }
        let sequences = filteredSequences(startDate: earliestDayStart, endDate: referenceDate)

        for sequence in sequences {
            for log in sequence.logs {
                let logDate = log.logStartDate
                guard logDate >= earliestDayStart else { continue }
                let dayStart = calendar.startOfDay(for: logDate)
                ensureDayStart(dayStart)
                countsByDay[dayStart, default: [:]][log.logActionTypeId, default: 0] += 1
            }
        }

        let sortedLogActionTypes = StatsLogActionTypeColorProvider.sortedLogActionTypes()

        dayStarts.sort()

        return dayStarts.map { dayStart -> StatsDailyBreakdown in
            let dayCounts = countsByDay[dayStart] ?? [:]
            let segments = makeSegments(from: dayCounts, using: sortedLogActionTypes)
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
        }
    }

    // MARK: - Hourly Analytics

    func hourlyBreakdowns(range: StatsTimeRange, referenceDate: Date = Date()) -> [StatsDailyBreakdown] {
        let startOfReferenceDay = calendar.startOfDay(for: referenceDate)
        var countsByHour: [Int: [Int: Int]] = [:]

        for hour in 0 ..< 24 {
            countsByHour[hour] = [:]
        }

        let rangeStartDate = range.startDate(using: calendar, referenceDate: referenceDate)
        let sequences = filteredSequences(startDate: rangeStartDate, endDate: referenceDate)

        for sequence in sequences {
            for log in sequence.logs {
                let logDate = log.logStartDate
                guard logDate >= rangeStartDate, logDate <= referenceDate else { continue }
                let hour = calendar.component(.hour, from: logDate)
                guard (0 ..< 24).contains(hour) else { continue }

                countsByHour[hour, default: [:]][log.logActionTypeId, default: 0] += 1
            }
        }

        let sortedLogActionTypes = StatsLogActionTypeColorProvider.sortedLogActionTypes()

        return (0 ..< 24).map { hour -> StatsDailyBreakdown in
            let hourCounts = countsByHour[hour] ?? [:]
            let segments = makeSegments(from: hourCounts, using: sortedLogActionTypes)
            let total = hourCounts.values.reduce(0, +)
            let hourDate = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: startOfReferenceDay) ?? startOfReferenceDay
            return StatsDailyBreakdown(date: hourDate, totalCount: total, segments: segments)
        }
    }

    // MARK: - Private Helpers

    private func weekStart(for referenceDate: Date) -> Date {
        var calendar = self.calendar
        calendar.firstWeekday = StatsConstant.Week.firstWeekday
        calendar.minimumDaysInFirstWeek = 1

        let normalizedReference = calendar.startOfDay(for: referenceDate)
        let weekday = calendar.component(.weekday, from: normalizedReference)
        let distance = (weekday - calendar.firstWeekday + 7) % 7
        return calendar.date(byAdding: .day, value: -distance, to: normalizedReference) ?? normalizedReference
    }

    private func weeklyBreakdowns(last numberOfWeeks: Int, referenceDate: Date) -> [StatsDailyBreakdown] {
        guard numberOfWeeks > 0 else { return [] }

        let referenceWeekStart = weekStart(for: referenceDate)
        guard let earliestWeekStart = calendar.date(byAdding: .weekOfYear, value: -(numberOfWeeks - 1), to: referenceWeekStart) else {
            return []
        }

        var weekStarts: [Date] = []
        var countsByWeek: [Date: [Int: Int]] = [:]
                var includedWeekStarts: Set<Date> = []

                func ensureWeekStart(_ weekStart: Date) {
                    if includedWeekStarts.contains(weekStart) == false {
                        includedWeekStarts.insert(weekStart)
                        weekStarts.append(weekStart)
                    }

                    if countsByWeek[weekStart] == nil {
                        countsByWeek[weekStart] = [:]
                    }
                }

        for offset in 0 ..< numberOfWeeks {
                    if let start = calendar.date(byAdding: .weekOfYear, value: offset, to: earliestWeekStart) {
                        let normalizedWeekStart = weekStart(for: start)
                        ensureWeekStart(normalizedWeekStart)
                    }
                }

        let sequences = filteredSequences(startDate: earliestWeekStart, endDate: referenceDate)

        for sequence in sequences {
            for log in sequence.logs {
                let logDate = log.logStartDate
                guard logDate >= earliestWeekStart else { continue }
                let logWeekStart = weekStart(for: logDate)
                ensureWeekStart(logWeekStart)
                countsByWeek[logWeekStart, default: [:]][log.logActionTypeId, default: 0] += 1
            }
        }

        let sortedLogActionTypes = StatsLogActionTypeColorProvider.sortedLogActionTypes()

        weekStarts.sort()

        return weekStarts.map { start -> StatsDailyBreakdown in
            let counts = countsByWeek[start] ?? [:]
            let segments = makeSegments(from: counts, using: sortedLogActionTypes)
            let total = counts.values.reduce(0, +)
            return StatsDailyBreakdown(date: start, totalCount: total, segments: segments)
        }
    }

    private func filteredSequences(startDate: Date, endDate: Date) -> [DogManager.FilteredLogSequence] {
        return dogManager.filteredLogSequences(
            filter: filter,
            sort: sort,
            limitPerDog: nil,
            evaluator: evaluator,
            additionalFilter: { log in
                let logDate = log.logStartDate
                if logDate < startDate {
                                   return sort.sortDirection == .descending ? .excludeAndStop : .excludeAndContinue
                               }
                return .include
            }
        )
    }

    private func makeSegments(from counts: [Int: Int], using actionTypes: [LogActionType]) -> [StatsDailyBreakdown.Segment] {
        return actionTypes.compactMap { actionType in
            let count = counts[actionType.logActionTypeId] ?? 0
            guard count > 0 else { return nil }
            return StatsDailyBreakdown.Segment(logActionType: actionType, count: count)
        }
    }
}

// MARK: - StatsLogActionTypeColorProvider

private enum StatsLogActionTypeColorProvider {
    // TODO STATS me might want to add color as a property of the log action types in the future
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
