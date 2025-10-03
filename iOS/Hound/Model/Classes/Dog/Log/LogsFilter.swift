//
//  LogsFilter.swift
//  Hound
//
//  Created by Jonathan Xakellis on 11/28/23.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

// TODO TESTS write tests for this

final class LogsFilter: NSObject, NSCopying {
    // MARK: - NSCopying

    func copy(with _: NSZone? = nil) -> Any {
        let copy = LogsFilter(dogManagerForDogUUIDs: dogManagerForDogUUIDs)
        // IMPORTANT: The setter method for properties may modify values. We want to clone exactly what is stored, so access stored properties directly.
        copy.searchText = searchText
        copy.filteredDogsUUIDs = filteredDogsUUIDs
        copy.filteredLogActionActionTypeIds = filteredLogActionActionTypeIds
        copy.filteredFamilyMemberUserIds = filteredFamilyMemberUserIds
        copy.timeRangeField = timeRangeField
        copy.timeRangeFromDate = timeRangeFromDate
        copy.timeRangeToDate = timeRangeToDate
        copy.onlyShowMyLikes = onlyShowMyLikes
        return copy
    }

    // MARK: - Equatable

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? LogsFilter else {
            return false
        }

        // DONT check availableDogManager
        return filteredDogsUUIDs == other.filteredDogsUUIDs &&
            searchText == other.searchText &&
            filteredLogActionActionTypeIds == other.filteredLogActionActionTypeIds &&
            filteredFamilyMemberUserIds == other.filteredFamilyMemberUserIds &&
            timeRangeField == other.timeRangeField &&
            Date.areTolerantlyEqual(timeRangeFromDate, other.timeRangeFromDate) &&
            Date.areTolerantlyEqual(timeRangeToDate, other.timeRangeToDate) &&
            onlyShowMyLikes == other.onlyShowMyLikes
    }

    /// Text used to broadly search through logs. If empty, no search text is applied
    var searchText: String = ""

    var dogManagerForDogUUIDs: DogManager = .init()

    var filteredDogsUUIDs: Set<UUID> = []

    var filteredLogActionActionTypeIds: Set<Int> = []

    var filteredFamilyMemberUserIds: Set<String> = []

    var timeRangeField: LogsDateType?
    private static var defaultTimeRangeFromDate: Date = Calendar.user.date(byAdding: .day, value: -1, to: Date()) ?? Date()
    private static var defaultTimeRangeToDate: Date = Calendar.user.date(byAdding: .day, value: 1, to: Date()) ?? Date()
    private(set) var timeRangeFromDate: Date = LogsFilter.defaultTimeRangeFromDate
    func setTimeRangeFromDate(_ date: Date) {
        timeRangeFromDate = date
        if date > timeRangeToDate {
            timeRangeToDate = date
        }
    }

    private(set) var timeRangeToDate: Date = LogsFilter.defaultTimeRangeToDate
    func setTimeRangeToDate(_ date: Date) {
        timeRangeToDate = date
        if date < timeRangeFromDate {
            timeRangeFromDate = date
        }
    }

    var onlyShowMyLikes: Bool = false

    // MARK: - Main

    init(dogManagerForDogUUIDs: DogManager) {
        super.init()
        self.dogManagerForDogUUIDs = dogManagerForDogUUIDs
    }

    // MARK: - Computed Properties

    var availableTimeRangeFields: [LogsDateType] {
        return LogsDateType.allCases
    }

    var availableDogs: [Dog] {
        return dogManagerForDogUUIDs.dogs
    }

    var availableLogActions: [LogActionType] {
        return GlobalTypes.shared.logActionTypes
    }

    var availableFamilyMembers: [FamilyMember] {
        return FamilyInformation.familyMembers
    }

    var isTimeRangeEnabled: Bool {
        return timeRangeField != nil
    }

    var hasActiveFilter: Bool {
        return (numActiveFilters ?? 0) > 0
    }

    var numActiveFilters: Int? {
        let num = (searchText.isEmpty ? 0 : 1)
            + filteredDogsUUIDs.count
            + filteredLogActionActionTypeIds.count
            + filteredFamilyMemberUserIds.count
            + (onlyShowMyLikes ? 1 : 0)
            + (isTimeRangeEnabled ? 1 : 0)

        return num == 0 ? nil : num
    }

    // MARK: - Functions

    func disableTimeRange() {
        timeRangeField = nil
        timeRangeFromDate = LogsFilter.defaultTimeRangeFromDate
        timeRangeToDate = LogsFilter.defaultTimeRangeToDate
    }

    func reset() {
        filteredDogsUUIDs = Set()
        filteredLogActionActionTypeIds = Set()
        filteredFamilyMemberUserIds = Set()
        onlyShowMyLikes = false
        searchText = ""
        disableTimeRange()
    }
}

// MARK: - LogsFilterEvaluator

struct LogsFilterEvaluator {
    private let filteredActionIds: Set<Int>
    private let filteredFamilyMemberIds: Set<String>
    private let normalizedSearchText: String
    private let onlyShowMyLikes: Bool
    private let timeRangeField: LogsDateType?
    private let timeRangeFromDate: Date
    private let timeRangeToDate: Date
    private let userId: String?

    private let shouldFilterActions: Bool
    private let shouldFilterFamilyMembers: Bool
    private let shouldFilterSearchText: Bool
    private let shouldFilterLikes: Bool
    private let shouldFilterTimeRange: Bool

    init(filter: LogsFilter) {
        filteredActionIds = filter.filteredLogActionActionTypeIds
        filteredFamilyMemberIds = filter.filteredFamilyMemberUserIds
        let trimmedSearchText = filter.searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        normalizedSearchText = trimmedSearchText
        onlyShowMyLikes = filter.onlyShowMyLikes
        timeRangeField = filter.timeRangeField
        timeRangeFromDate = filter.timeRangeFromDate
        timeRangeToDate = filter.timeRangeToDate
        userId = UserInformation.userId

        shouldFilterActions = filteredActionIds.isEmpty == false
        shouldFilterFamilyMembers = filteredFamilyMemberIds.isEmpty == false
        shouldFilterSearchText = trimmedSearchText.isEmpty == false
        shouldFilterLikes = onlyShowMyLikes && userId != nil
        shouldFilterTimeRange = timeRangeField != nil
    }

    var requiresEvaluation: Bool {
        return shouldFilterActions || shouldFilterFamilyMembers || shouldFilterSearchText || shouldFilterLikes || shouldFilterTimeRange
    }

    func matches(_ log: Log) -> Bool {
        if shouldFilterActions && filteredActionIds.contains(log.logActionTypeId) == false {
            return false
        }

        if shouldFilterFamilyMembers && filteredFamilyMemberIds.contains(log.logCreatedBy) == false {
            return false
        }

        if shouldFilterTimeRange, let timeRangeField {
            let dateValue = timeRangeField.dateForDateType(log)
            if dateValue < timeRangeFromDate { return false }
            if dateValue > timeRangeToDate { return false }
        }

        if shouldFilterSearchText && log.matchesSearchText(normalizedSearchText) == false {
            return false
        }

        if shouldFilterLikes {
            guard let userId, log.likedByUserIds.contains(userId) else { return false }
        }

        return true
    }
}

extension LogsFilter {
    func makeEvaluator() -> LogsFilterEvaluator {
        return LogsFilterEvaluator(filter: self)
    }
}
