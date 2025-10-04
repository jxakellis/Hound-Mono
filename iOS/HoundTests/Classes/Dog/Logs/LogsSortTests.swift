//
//  LogsSortTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 10/3/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import XCTest

final class LogsSortTests: XCTestCase {
    private enum TestConstant {
        static let logIdAlpha = 101
        static let logIdBeta = 102
        static let logIdGamma = 103
        static let logIdDelta = 104

        static let logUUIDAlpha = UUID(uuidString: "00000000-0000-0000-0000-0000000000a1")!
        static let logUUIDBeta = UUID(uuidString: "00000000-0000-0000-0000-0000000000b2")!
        static let logUUIDGamma = UUID(uuidString: "00000000-0000-0000-0000-0000000000c3")!
        static let logUUIDDelta = UUID(uuidString: "00000000-0000-0000-0000-0000000000d4")!

        static let createdEarly = Date(timeIntervalSince1970: 1_000)
        static let createdMiddle = Date(timeIntervalSince1970: 2_000)
        static let createdLate = Date(timeIntervalSince1970: 3_000)
        static let createdShared = Date(timeIntervalSince1970: 4_500)

        static let modifiedEarly = Date(timeIntervalSince1970: 1_500)
        static let modifiedLate = Date(timeIntervalSince1970: 3_500)

        static let startEarly = Date(timeIntervalSince1970: 4_000)
        static let startMiddle = Date(timeIntervalSince1970: 5_000)
        static let startLate = Date(timeIntervalSince1970: 6_000)
        static let startShared = Date(timeIntervalSince1970: 9_000)

        static let endEarly = Date(timeIntervalSince1970: 7_000)
        static let endLate = Date(timeIntervalSince1970: 8_000)
        static let endShared = Date(timeIntervalSince1970: 9_500)

        static let logActionTypeId = 1

        static let expectedDateTypes: [LogsDateType] = [
            .logStartDate,
            .logEndDate,
            .createdDate,
            .modifiedDate,
        ]

        static let expectedSortDirections: [LogsSortDirection] = [
            .descending,
            .ascending,
        ]

        static let creatorId = "creator"
    }

    func testDefaultConfiguration() {
        let sort = LogsSort()

        XCTAssertEqual(sort.dateType, .defaultDateType)
        XCTAssertEqual(sort.sortDirection, .defaultSortDirection)
        XCTAssertFalse(sort.hasActiveSort)
    }

    func testInitializerAppliesCustomConfiguration() {
        let sort = LogsSort(dateType: .createdDate, sortDirection: .ascending)

        XCTAssertEqual(sort.dateType, .createdDate)
        XCTAssertEqual(sort.sortDirection, .ascending)
        XCTAssertTrue(sort.hasActiveSort)
    }

    func testHasActiveSortWhenDirectionDiffersFromDefault() {
        let sort = LogsSort(sortDirection: .ascending)

        XCTAssertEqual(sort.dateType, .defaultDateType)
        XCTAssertEqual(sort.sortDirection, .ascending)
        XCTAssertTrue(sort.hasActiveSort)
    }

    func testHasActiveSortWhenDateTypeDiffersFromDefault() {
        let sort = LogsSort(dateType: .createdDate)

        XCTAssertEqual(sort.dateType, .createdDate)
        XCTAssertEqual(sort.sortDirection, .defaultSortDirection)
        XCTAssertTrue(sort.hasActiveSort)
    }

    func testCopyProducesEquivalentValue() {
        let original = LogsSort(dateType: .logEndDate, sortDirection: .ascending)

        guard let clone = original.copy() as? LogsSort else {
            XCTFail("Copy should return LogsSort")
            return
        }

        XCTAssertFalse(original === clone)
        XCTAssertEqual(clone.dateType, .logEndDate)
        XCTAssertEqual(clone.sortDirection, .ascending)
        XCTAssertTrue(clone.isEqual(original))
    }

    func testCopyProducesIndependentInstance() {
        let original = LogsSort(dateType: .logEndDate, sortDirection: .ascending)

        guard let clone = original.copy() as? LogsSort else {
            XCTFail("Copy should return LogsSort")
            return
        }

        clone.dateType = .createdDate
        clone.sortDirection = .descending

        XCTAssertEqual(original.dateType, .logEndDate)
        XCTAssertEqual(original.sortDirection, .ascending)
        XCTAssertEqual(clone.dateType, .createdDate)
        XCTAssertEqual(clone.sortDirection, .descending)
    }

    func testIsEqualMatchesStoredProperties() {
        let baseline = LogsSort(dateType: .logEndDate, sortDirection: .ascending)
        let matching = LogsSort(dateType: .logEndDate, sortDirection: .ascending)
        let differentType = LogsSort(dateType: .createdDate, sortDirection: .ascending)
        let differentDirection = LogsSort(dateType: .logEndDate, sortDirection: .descending)

        XCTAssertTrue(baseline.isEqual(matching))
        XCTAssertFalse(baseline.isEqual(differentType))
        XCTAssertFalse(baseline.isEqual(differentDirection))
    }

    func testResetRestoresDefaults() {
        let sort = LogsSort(dateType: .modifiedDate, sortDirection: .ascending)

        sort.reset()

        XCTAssertEqual(sort.dateType, .defaultDateType)
        XCTAssertEqual(sort.sortDirection, .defaultSortDirection)
        XCTAssertFalse(sort.hasActiveSort)
    }

    func testAvailableFieldsMatchesDateTypes() {
        let sort = LogsSort()

        XCTAssertEqual(sort.availableFields, TestConstant.expectedDateTypes)
    }

    func testAvailableDirectionsMatchesSortDirections() {
        let sort = LogsSort()

        XCTAssertEqual(sort.availableDirections, TestConstant.expectedSortDirections)
    }

    func testSortDescendingByStartDate() {
        let logs = makeLogs()
        let sort = LogsSort(dateType: .logStartDate, sortDirection: .descending)

        let sortedIdentifiers = sort.sort(logs).compactMap(\.logId)

        XCTAssertEqual(sortedIdentifiers, [TestConstant.logIdBeta, TestConstant.logIdGamma, TestConstant.logIdAlpha])
    }

    func testSortAscendingByEndDateUsesFallbackForMissingDate() {
        let logs = makeLogs()
        let sortedIdentifiers = LogsSort.sort(logs, dateType: .logEndDate, sortDirection: .ascending).compactMap(\.logId)

        XCTAssertEqual(sortedIdentifiers, [TestConstant.logIdAlpha, TestConstant.logIdGamma, TestConstant.logIdBeta])
    }

    func testSortByModifiedDateFallsBackToCreatedDate() {
        let logs = makeLogs()
        let sortedIdentifiers = LogsSort.sort(logs, dateType: .modifiedDate, sortDirection: .descending).compactMap(\.logId)

        XCTAssertEqual(sortedIdentifiers, [TestConstant.logIdBeta, TestConstant.logIdAlpha, TestConstant.logIdGamma])
    }

    func testSortMaintainsInputOrderWhenDatesMatch() {
        let logs = makeLogsWithIdenticalStartDates()
        let sort = LogsSort(dateType: .logStartDate, sortDirection: .descending)

        let sortedIdentifiers = sort.sort(logs).compactMap(\.logId)

        XCTAssertEqual(sortedIdentifiers, [TestConstant.logIdGamma, TestConstant.logIdDelta])
    }

    func testInstanceSortMatchesStaticSort() {
        let logs = makeLogs()
        let sort = LogsSort(dateType: .logStartDate, sortDirection: .ascending)

        let instanceSortedIdentifiers = sort.sort(logs).compactMap(\.logId)
        let staticSortedIdentifiers = LogsSort
            .sort(logs, dateType: .logStartDate, sortDirection: .ascending)
            .compactMap(\.logId)

        XCTAssertEqual(instanceSortedIdentifiers, staticSortedIdentifiers)
    }

    private func makeLogs() -> [Log] {
        let alpha = Log(
            logId: TestConstant.logIdAlpha,
            logUUID: TestConstant.logUUIDAlpha,
            logCreated: TestConstant.createdMiddle,
            logCreatedBy: TestConstant.creatorId,
            logLastModified: nil,
            logActionTypeId: TestConstant.logActionTypeId,
            logStartDate: TestConstant.startEarly,
            logEndDate: nil
        )

        let beta = Log(
            logId: TestConstant.logIdBeta,
            logUUID: TestConstant.logUUIDBeta,
            logCreated: TestConstant.createdLate,
            logCreatedBy: TestConstant.creatorId,
            logLastModified: TestConstant.modifiedLate,
            logActionTypeId: TestConstant.logActionTypeId,
            logStartDate: TestConstant.startLate,
            logEndDate: TestConstant.endLate
        )

        let gamma = Log(
            logId: TestConstant.logIdGamma,
            logUUID: TestConstant.logUUIDGamma,
            logCreated: TestConstant.createdEarly,
            logCreatedBy: TestConstant.creatorId,
            logLastModified: TestConstant.modifiedEarly,
            logActionTypeId: TestConstant.logActionTypeId,
            logStartDate: TestConstant.startMiddle,
            logEndDate: TestConstant.endEarly
        )

        return [alpha, beta, gamma]
    }

    private func makeLogsWithIdenticalStartDates() -> [Log] {
        let gamma = Log(
            logId: TestConstant.logIdGamma,
            logUUID: TestConstant.logUUIDGamma,
            logCreated: TestConstant.createdShared,
            logCreatedBy: TestConstant.creatorId,
            logLastModified: TestConstant.modifiedEarly,
            logActionTypeId: TestConstant.logActionTypeId,
            logStartDate: TestConstant.startShared,
            logEndDate: TestConstant.endShared
        )

        let delta = Log(
            logId: TestConstant.logIdDelta,
            logUUID: TestConstant.logUUIDDelta,
            logCreated: TestConstant.createdShared,
            logCreatedBy: TestConstant.creatorId,
            logLastModified: TestConstant.modifiedLate,
            logActionTypeId: TestConstant.logActionTypeId,
            logStartDate: TestConstant.startShared,
            logEndDate: TestConstant.endShared
        )

        return [gamma, delta]
    }
}
