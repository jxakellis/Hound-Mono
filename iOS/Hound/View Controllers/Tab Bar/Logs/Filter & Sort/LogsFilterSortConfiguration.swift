//
//  LogsFilterSortConfiguration.swift
//  Hound
//
//  Created by Jonathan Xakellis on 10/2/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

// TODO TESTS write tests for this

enum LogsFilterField: CaseIterable {
    case timeRange
    case searchText
    case dogs
    case logActions
    case familyMembers
    case onlyShowMyLikes
}

struct LogsFilterConfiguration: Equatable {
    let enabledFields: Set<LogsFilterField>

    init(enabledFields: Set<LogsFilterField> = Set(LogsFilterField.allCases)) {
        self.enabledFields = enabledFields
    }

    func isEnabled(_ field: LogsFilterField) -> Bool {
        return enabledFields.contains(field)
    }

    func apply(to filter: LogsFilter) {
        if isEnabled(.timeRange) == false {
            filter.disableTimeRange()
        }

        if isEnabled(.searchText) == false {
            filter.searchText = ""
        }

        if isEnabled(.dogs) == false {
            filter.filteredDogsUUIDs = []
        }

        if isEnabled(.logActions) == false {
            filter.filteredLogActionActionTypeIds = []
        }

        if isEnabled(.familyMembers) == false {
            filter.filteredFamilyMemberUserIds = []
        }

        if isEnabled(.onlyShowMyLikes) == false {
            filter.onlyShowMyLikes = false
        }
    }

    func sanitizedCopy(from filter: LogsFilter) -> LogsFilter {
        let copy = (filter.copy() as? LogsFilter) ?? LogsFilter(dogManagerForDogUUIDs: filter.dogManagerForDogUUIDs)
        apply(to: copy)
        return copy
    }

    func removing(_ field: LogsFilterField) -> LogsFilterConfiguration {
        var fields = enabledFields
        fields.remove(field)
        return LogsFilterConfiguration(enabledFields: fields)
    }
}

extension LogsFilterConfiguration {
    static let chronological: LogsFilterConfiguration = .init()

    static let withoutTimeRange: LogsFilterConfiguration = .init(
        enabledFields: Set(LogsFilterField.allCases.filter { $0 != .timeRange })
    )
}

extension LogsSortConfiguration {
    static let `default`: LogsSortConfiguration = .init()
}

struct LogsSortConfiguration: Equatable {
    let availableDateTypes: [LogsDateType]
    let availableDirections: [LogsSortDirection]

    init(
        availableDateTypes: [LogsDateType] = LogsDateType.allCases,
        availableDirections: [LogsSortDirection] = LogsSortDirection.allCases
    ) {
        let normalizedDateTypes = availableDateTypes.isEmpty ? [LogsDateType.defaultDateType] : availableDateTypes
        let normalizedDirections = availableDirections.isEmpty ? [LogsSortDirection.defaultSortDirection] : availableDirections

        self.availableDateTypes = normalizedDateTypes.reduce(into: []) { result, element in
            if result.contains(element) == false {
                result.append(element)
            }
        }
        self.availableDirections = normalizedDirections.reduce(into: []) { result, element in
            if result.contains(element) == false {
                result.append(element)
            }
        }
    }

    func apply(to sort: LogsSort) {
        if availableDateTypes.contains(sort.dateType) == false {
            sort.dateType = availableDateTypes.first ?? LogsDateType.defaultDateType
        }

        if availableDirections.contains(sort.sortDirection) == false {
            sort.sortDirection = availableDirections.first ?? LogsSortDirection.defaultSortDirection
        }
    }

    func sanitizedCopy(from sort: LogsSort) -> LogsSort {
        let copy = (sort.copy() as? LogsSort) ?? LogsSort()
        apply(to: copy)
        return copy
    }
}
