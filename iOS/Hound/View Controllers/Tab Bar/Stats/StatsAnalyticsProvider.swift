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
            return "By Hour"
        case .daily:
            return "By Day"
        case .weekly:
            return "By Week"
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
    case pastYear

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
        case .pastYear:
            return "Past Year"
        }
    }

    func description(totalLogs: Int) -> String {
        let safeTotal = max(totalLogs, 0)
        let formattedTotal = StatsTimeRange.numberFormatter.string(from: NSNumber(value: safeTotal)) ?? "\(safeTotal)"

        switch self {
        case .pastDay:
            return "Includes \(formattedTotal) logs from the past 24 hours"
        case .pastWeek:
            return "Includes \(formattedTotal) logs from the past 7 days"
        case .pastTwoWeeks:
            return "Includes \(formattedTotal) logs from the past 14 days"
        case .pastMonth:
            return "Includes \(formattedTotal) logs from the past month"
        case .pastThreeMonths:
            return "Includes \(formattedTotal) logs from the past 3 months"
        case .pastYear:
            return "Includes \(formattedTotal) logs from the past year"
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
        case .pastYear:
            return calendar.date(byAdding: .year, value: -1, to: referenceDate) ?? referenceDate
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

        // Filters/sorts are copied because they will be mutated (dog manager injection, evaluator reuse)
        // and callers frequently reuse the same instances elsewhere in the app.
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

        return sequences
            .flatMap { $0.logs }
            .map { $0.logStartDate }
            .min()
    }

    // MARK: - Daily Analytics

    func dailyBreakdowns(
        last numberOfDays: Int,
        referenceDate: Date = Date(),
        futureCount: Int = 0
    ) -> [StatsDailyBreakdown] {
        guard numberOfDays > 0 else { return [] }

        let normalizedFutureCount = max(futureCount, 0)
        let referenceDayStart = calendar.startOfDay(for: referenceDate)
        let earliestDayStart = calendar.date(byAdding: .day, value: -(numberOfDays - 1), to: referenceDayStart) ?? referenceDayStart
        let finalDayStart = calendar.date(byAdding: .day, value: normalizedFutureCount, to: referenceDayStart) ?? referenceDayStart
        let inclusiveEndDate: Date
        if normalizedFutureCount > 0 {
            // Include the entire trailing day so placeholder bins can render even when futureCount > 0.
            inclusiveEndDate = calendar.date(byAdding: .day, value: 1, to: finalDayStart) ?? finalDayStart
        }
        else {
            inclusiveEndDate = referenceDate
        }

        let totalDays = numberOfDays + normalizedFutureCount
        let orderedDayStarts = (0 ..< totalDays)
            .compactMap { offset -> Date? in
                calendar.date(byAdding: .day, value: offset, to: earliestDayStart)
            }
            .map { calendar.startOfDay(for: $0) }

        // Seed every day with an entry so we can safely accumulate into sparse dictionaries while keeping placeholder bins in
        // chronological order.
        var countsByDay = Dictionary(uniqueKeysWithValues: orderedDayStarts.map { ($0, [Int: Int]()) })
        let sequences = filteredSequences(startDate: earliestDayStart, endDate: inclusiveEndDate)

        for sequence in sequences {
            for log in sequence.logs {
                let logDate = log.logStartDate
                guard logDate >= earliestDayStart else { continue }

                let dayStart = calendar.startOfDay(for: logDate)
                countsByDay[dayStart, default: [:]][log.logActionTypeId, default: 0] += 1
            }
        }

        let sortedLogActionTypes = StatsLogActionTypeColorProvider.sortedLogActionTypes()

        return orderedDayStarts.map { dayStart -> StatsDailyBreakdown in
            let dayCounts = countsByDay[dayStart] ?? [:]
            let segments = makeSegments(from: dayCounts, using: sortedLogActionTypes)
            let total = dayCounts.values.reduce(0, +)
            return StatsDailyBreakdown(date: dayStart, totalCount: total, segments: segments)
        }
    }

    func aggregatedBreakdowns(
        binSize: StatsBinSize,
        count: Int,
        referenceDate: Date = Date(),
        futureBinCount: Int = 0
    ) -> [StatsDailyBreakdown] {
        guard count > 0 else { return [] }

        switch binSize {
        case .hourly:
            return []
        case .daily:
            return dailyBreakdowns(last: count, referenceDate: referenceDate, futureCount: futureBinCount)
        case .weekly:
            return weeklyBreakdowns(last: count, referenceDate: referenceDate, futureCount: futureBinCount)
        }
    }

    // MARK: - Hourly Analytics

    func hourlyBreakdowns(range: StatsTimeRange, referenceDate: Date = Date()) -> [StatsDailyBreakdown] {
        let startOfReferenceDay = calendar.startOfDay(for: referenceDate)
        // Prime each hour slot to simplify accumulation and ensure the view always renders a complete 24-hour cycle.
        var countsByHour = Dictionary(uniqueKeysWithValues: (0 ..< 24).map { ($0, [Int: Int]()) })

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

        // Always anchor weeks to the same locale-independent start day so charts remain consistent across devices.
        let normalizedReference = calendar.startOfDay(for: referenceDate)
        let weekday = calendar.component(.weekday, from: normalizedReference)
        let distance = (weekday - calendar.firstWeekday + 7) % 7
        return calendar.date(byAdding: .day, value: -distance, to: normalizedReference) ?? normalizedReference
    }

    private func weeklyBreakdowns(
        last numberOfWeeks: Int,
        referenceDate: Date,
        futureCount: Int = 0
    ) -> [StatsDailyBreakdown] {
        guard numberOfWeeks > 0 else { return [] }

        let normalizedFutureCount = max(futureCount, 0)
        let referenceWeekStart = weekStart(for: referenceDate)
        guard let earliestWeekStart = calendar.date(byAdding: .weekOfYear, value: -(numberOfWeeks - 1), to: referenceWeekStart) else {
            return []
        }

        let lastWeekStart = calendar.date(byAdding: .weekOfYear, value: normalizedFutureCount, to: referenceWeekStart) ?? referenceWeekStart
        let inclusiveEndDate: Date
        if normalizedFutureCount > 0 {
            // Extend through the entire next week so placeholder bins have a full span to represent.
            inclusiveEndDate = calendar.date(byAdding: .weekOfYear, value: 1, to: lastWeekStart) ?? lastWeekStart
        }
        else {
            inclusiveEndDate = referenceDate
        }

        let totalWeeks = numberOfWeeks + normalizedFutureCount
        let weekAnchors = (0 ..< totalWeeks)
            .compactMap { offset -> Date? in
                calendar.date(byAdding: .weekOfYear, value: offset, to: earliestWeekStart)
            }
            .map { weekStart(for: $0) }

        var countsByWeek = Dictionary(uniqueKeysWithValues: weekAnchors.map { ($0, [Int: Int]()) })
        let sequences = filteredSequences(startDate: earliestWeekStart, endDate: inclusiveEndDate)

        for sequence in sequences {
            for log in sequence.logs {
                let logDate = log.logStartDate
                guard logDate >= earliestWeekStart else { continue }

                let logWeekStart = weekStart(for: logDate)
                countsByWeek[logWeekStart, default: [:]][log.logActionTypeId, default: 0] += 1
            }
        }

        let sortedLogActionTypes = StatsLogActionTypeColorProvider.sortedLogActionTypes()

        return weekAnchors.map { start -> StatsDailyBreakdown in
            let counts = countsByWeek[start] ?? [:]
            let segments = makeSegments(from: counts, using: sortedLogActionTypes)
            let total = counts.values.reduce(0, +)
            return StatsDailyBreakdown(date: start, totalCount: total, segments: segments)
        }
    }

    private func filteredSequences(startDate: Date, endDate: Date) -> [DogManager.FilteredLogSequence] {
        // Apply a secondary date window so we can short-circuit iteration depending on the caller's sort direction without
        // needing to materialize the entire log set in memory.
        dogManager.filteredLogSequences(
            filter: filter,
            sort: sort,
            limitPerDog: nil,
            evaluator: evaluator,
            additionalFilter: { log in
                let logDate = log.logStartDate
                if logDate < startDate {
                    // Respect the requested sort order: if logs are ordered newest-first we can
                    // terminate once we fall before the window, otherwise continue scanning.
                    return sort.sortDirection == .descending ? .excludeAndStop : .excludeAndContinue
                }
                if logDate > endDate {
                    // Mirror the same idea for ascending order: as soon as we pass the window we can stop.
                    return sort.sortDirection == .ascending ? .excludeAndStop : .excludeAndContinue
                }
                return .include
            }
        )
    }

    private func makeSegments(from counts: [Int: Int], using actionTypes: [LogActionType]) -> [StatsDailyBreakdown.Segment] {
        actionTypes.compactMap { actionType in
            let count = counts[actionType.logActionTypeId] ?? 0
            guard count > 0 else { return nil }
            return StatsDailyBreakdown.Segment(logActionType: actionType, count: count)
        }
    }
}

// MARK: - StatsLogActionTypeColorProvider

private enum StatsLogActionTypeColorProvider {
    static func sortedLogActionTypes() -> [LogActionType] {
        GlobalTypes.shared.logActionTypes.sorted { lhs, rhs in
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
        displayColor
    }
}
