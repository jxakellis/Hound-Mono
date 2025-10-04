//
//  LogsFilterSortConfigurationTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 10/3/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import XCTest

final class LogsFilterConfigurationTests: XCTestCase {
    private enum TestConstant {
        static let searchText = "treats"
        static let dogUUID = UUID(uuidString: "00000000-0000-0000-0000-0000000000d4")!
        static let actionId = 201
        static let familyMemberId = "family"
        static let timeRangeFromDate = Date(timeIntervalSince1970: 1_000)
        static let timeRangeToDate = Date(timeIntervalSince1970: 2_000)
    }

    func testDefaultConfigurationEnablesAllFields() {
        let configuration = LogsFilterConfiguration()

        XCTAssertEqual(configuration.enabledFields, Set(LogsFilterField.allCases))
        XCTAssertTrue(LogsFilterConfiguration.chronological.isEnabled(.timeRange))
        XCTAssertTrue(LogsFilterConfiguration.chronological.isEnabled(.searchText))
    }

    func testWithoutTimeRangeConfigurationDisablesOnlyTimeRange() {
        let configuration = LogsFilterConfiguration.withoutTimeRange

        XCTAssertFalse(configuration.isEnabled(.timeRange))
        let remainingFields = LogsFilterField.allCases.filter { $0 != .timeRange }
        for field in remainingFields {
            XCTAssertTrue(configuration.isEnabled(field))
        }
    }

    func testRemovingFieldDisablesSpecifiedField() {
        let configuration = LogsFilterConfiguration().removing(.searchText)

        XCTAssertFalse(configuration.isEnabled(.searchText))
        XCTAssertTrue(configuration.isEnabled(.timeRange))
        XCTAssertTrue(configuration.isEnabled(.dogs))
    }

    func testApplyResetsDisabledFieldsToDefaults() {
        let defaultFilter = makeFilter()
        let filter = makePopulatedFilter()
        let configuration = LogsFilterConfiguration(
            enabledFields: [.searchText]
        )

        configuration.apply(to: filter)

        XCTAssertEqual(filter.searchText, TestConstant.searchText)
        XCTAssertTrue(filter.filteredDogsUUIDs.isEmpty)
        XCTAssertTrue(filter.filteredLogActionActionTypeIds.isEmpty)
        XCTAssertTrue(filter.filteredFamilyMemberUserIds.isEmpty)
        XCTAssertFalse(filter.onlyShowMyLikes)
        XCTAssertNil(filter.timeRangeField)
        XCTAssertEqual(filter.timeRangeFromDate, defaultFilter.timeRangeFromDate)
        XCTAssertEqual(filter.timeRangeToDate, defaultFilter.timeRangeToDate)
    }

    func testApplyDoesNotMutateEnabledFields() {
        let filter = makePopulatedFilter()
        let configuration = LogsFilterConfiguration(
            enabledFields: [.searchText, .dogs, .logActions, .familyMembers, .onlyShowMyLikes, .timeRange]
        )

        configuration.apply(to: filter)

        XCTAssertEqual(filter.searchText, TestConstant.searchText)
        XCTAssertEqual(filter.filteredDogsUUIDs, [TestConstant.dogUUID])
        XCTAssertEqual(filter.filteredLogActionActionTypeIds, [TestConstant.actionId])
        XCTAssertEqual(filter.filteredFamilyMemberUserIds, [TestConstant.familyMemberId])
        XCTAssertTrue(filter.onlyShowMyLikes)
        XCTAssertEqual(filter.timeRangeField, .createdDate)
        XCTAssertEqual(filter.timeRangeFromDate, TestConstant.timeRangeFromDate)
        XCTAssertEqual(filter.timeRangeToDate, TestConstant.timeRangeToDate)
    }

    func testSanitizedCopyReturnsNewSanitizedInstance() {
        let original = makePopulatedFilter()
        let configuration = LogsFilterConfiguration(enabledFields: [.searchText])

        let sanitized = configuration.sanitizedCopy(from: original)

        XCTAssertFalse(original === sanitized)
        XCTAssertEqual(sanitized.searchText, TestConstant.searchText)
        XCTAssertTrue(sanitized.filteredDogsUUIDs.isEmpty)
        XCTAssertTrue(sanitized.filteredLogActionActionTypeIds.isEmpty)
        XCTAssertTrue(sanitized.filteredFamilyMemberUserIds.isEmpty)
        XCTAssertFalse(sanitized.onlyShowMyLikes)
        XCTAssertNil(sanitized.timeRangeField)

        XCTAssertEqual(original.filteredDogsUUIDs, [TestConstant.dogUUID])
        XCTAssertEqual(original.filteredLogActionActionTypeIds, [TestConstant.actionId])
        XCTAssertEqual(original.filteredFamilyMemberUserIds, [TestConstant.familyMemberId])
        XCTAssertTrue(original.onlyShowMyLikes)
        XCTAssertEqual(original.timeRangeField, .createdDate)
    }

    func testSanitizedCopyResetsDisabledFieldsToDefaults() {
        let configuration = LogsFilterConfiguration(enabledFields: [.dogs])
        let original = makePopulatedFilter()
        let defaultFilter = makeFilter()

        let sanitized = configuration.sanitizedCopy(from: original)

        XCTAssertEqual(sanitized.filteredDogsUUIDs, [TestConstant.dogUUID])
        XCTAssertEqual(sanitized.searchText, defaultFilter.searchText)
        XCTAssertEqual(sanitized.filteredLogActionActionTypeIds, defaultFilter.filteredLogActionActionTypeIds)
        XCTAssertEqual(sanitized.filteredFamilyMemberUserIds, defaultFilter.filteredFamilyMemberUserIds)
        XCTAssertEqual(sanitized.onlyShowMyLikes, defaultFilter.onlyShowMyLikes)
        XCTAssertNil(sanitized.timeRangeField)
        XCTAssertEqual(sanitized.timeRangeFromDate, defaultFilter.timeRangeFromDate)
        XCTAssertEqual(sanitized.timeRangeToDate, defaultFilter.timeRangeToDate)
    }

    func testSanitizedCopyFallsBackWhenCopyReturnsUnexpectedType() {
        final class CopyFailingLogsFilter: LogsFilter {
            override func copy(with _: NSZone? = nil) -> Any {
                return NSObject()
            }
        }

        let configuration = LogsFilterConfiguration(enabledFields: [])
        let dogManager = DogManager()
        let original = CopyFailingLogsFilter(dogManagerForDogUUIDs: dogManager)
        original.searchText = TestConstant.searchText
        original.filteredDogsUUIDs = [TestConstant.dogUUID]
        original.filteredLogActionActionTypeIds = [TestConstant.actionId]
        original.filteredFamilyMemberUserIds = [TestConstant.familyMemberId]
        original.onlyShowMyLikes = true
        original.timeRangeField = .createdDate
        original.setTimeRangeFromDate(TestConstant.timeRangeFromDate)
        original.setTimeRangeToDate(TestConstant.timeRangeToDate)

        let baseline = LogsFilter(dogManagerForDogUUIDs: dogManager)

        let sanitized = configuration.sanitizedCopy(from: original)

        XCTAssertFalse(original === sanitized)
        XCTAssertEqual(sanitized.searchText, baseline.searchText)
        XCTAssertEqual(sanitized.filteredDogsUUIDs, baseline.filteredDogsUUIDs)
        XCTAssertEqual(sanitized.filteredLogActionActionTypeIds, baseline.filteredLogActionActionTypeIds)
        XCTAssertEqual(sanitized.filteredFamilyMemberUserIds, baseline.filteredFamilyMemberUserIds)
        XCTAssertEqual(sanitized.onlyShowMyLikes, baseline.onlyShowMyLikes)
        XCTAssertNil(sanitized.timeRangeField)
        XCTAssertEqual(sanitized.timeRangeFromDate, baseline.timeRangeFromDate)
        XCTAssertEqual(sanitized.timeRangeToDate, baseline.timeRangeToDate)
    }

    private func makeFilter() -> LogsFilter {
        return LogsFilter(dogManagerForDogUUIDs: DogManager())
    }

    private func makePopulatedFilter() -> LogsFilter {
        let filter = LogsFilter(dogManagerForDogUUIDs: DogManager())
        filter.searchText = TestConstant.searchText
        filter.filteredDogsUUIDs = [TestConstant.dogUUID]
        filter.filteredLogActionActionTypeIds = [TestConstant.actionId]
        filter.filteredFamilyMemberUserIds = [TestConstant.familyMemberId]
        filter.onlyShowMyLikes = true
        filter.timeRangeField = .createdDate
        filter.setTimeRangeFromDate(TestConstant.timeRangeFromDate)
        filter.setTimeRangeToDate(TestConstant.timeRangeToDate)
        return filter
    }
}

final class LogsSortConfigurationTests: XCTestCase {
    func testDefaultConfigurationUsesAllCases() {
        let configuration = LogsSortConfiguration()

        XCTAssertEqual(configuration.availableDateTypes, LogsDateType.allCases)
        XCTAssertEqual(configuration.availableDirections, LogsSortDirection.allCases)
    }

    func testInitializerNormalizesEmptyArraysToDefaults() {
        let configuration = LogsSortConfiguration(
            availableDateTypes: [],
            availableDirections: []
        )

        XCTAssertEqual(configuration.availableDateTypes, [LogsDateType.defaultDateType])
        XCTAssertEqual(configuration.availableDirections, [LogsSortDirection.defaultSortDirection])
    }

    func testInitializerRemovesDuplicatesPreservingOrder() {
        let configuration = LogsSortConfiguration(
            availableDateTypes: [.createdDate, .createdDate, .logStartDate],
            availableDirections: [.ascending, .ascending, .descending]
        )

        XCTAssertEqual(configuration.availableDateTypes, [.createdDate, .logStartDate])
        XCTAssertEqual(configuration.availableDirections, [.ascending, .descending])
    }

    func testApplyReplacesUnsupportedValuesWithFirstAvailableOption() {
        let configuration = LogsSortConfiguration(
            availableDateTypes: [.modifiedDate],
            availableDirections: [.ascending]
        )
        let sort = LogsSort(dateType: .logEndDate, sortDirection: .descending)

        configuration.apply(to: sort)

        XCTAssertEqual(sort.dateType, .modifiedDate)
        XCTAssertEqual(sort.sortDirection, .ascending)
    }

    func testApplyPreservesSupportedValues() {
        let configuration = LogsSortConfiguration(
            availableDateTypes: [.createdDate, .modifiedDate],
            availableDirections: [.ascending, .descending]
        )
        let sort = LogsSort(dateType: .createdDate, sortDirection: .descending)

        configuration.apply(to: sort)

        XCTAssertEqual(sort.dateType, .createdDate)
        XCTAssertEqual(sort.sortDirection, .descending)
    }

    func testSanitizedCopyReturnsIndependentInstance() {
        let configuration = LogsSortConfiguration(
            availableDateTypes: [.logEndDate],
            availableDirections: [.ascending]
        )
        let original = LogsSort(dateType: .modifiedDate, sortDirection: .descending)

        let sanitized = configuration.sanitizedCopy(from: original)

        XCTAssertFalse(original === sanitized)
        XCTAssertEqual(sanitized.dateType, .logEndDate)
        XCTAssertEqual(sanitized.sortDirection, .ascending)
        XCTAssertEqual(original.dateType, .modifiedDate)
        XCTAssertEqual(original.sortDirection, .descending)
    }

    func testDefaultSortConfigurationConstantMatchesInitializer() {
        let baseline = LogsSortConfiguration()

        XCTAssertEqual(LogsSortConfiguration.default, baseline)
    }

    func testSanitizedCopyFallsBackWhenCopyReturnsUnexpectedType() {
        final class CopyFailingLogsSort: LogsSort {
            override func copy(with _: NSZone? = nil) -> Any {
                return NSObject()
            }
        }

        let configuration = LogsSortConfiguration(
            availableDateTypes: [.createdDate],
            availableDirections: [.descending]
        )
        let original = CopyFailingLogsSort(dateType: .modifiedDate, sortDirection: .ascending)

        let sanitized = configuration.sanitizedCopy(from: original)

        XCTAssertFalse(original === sanitized)
        XCTAssertEqual(sanitized.dateType, .createdDate)
        XCTAssertEqual(sanitized.sortDirection, .descending)
    }
}
