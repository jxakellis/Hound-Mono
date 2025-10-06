//
//  DogManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 10/3/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import XCTest

final class DogManagerTests: XCTestCase {
    private enum TestConstant {
        static let createdBy = "tester"
        static let primaryActionTypeId = 10
        static let secondaryActionTypeId = 20
        static let unmappedLogActionTypeId = 9_999

        static let dogNameAlpha = "Alpha"
        static let dogNameBravo = "Bravo"
        static let dogNameBuddy = "Buddy"
        static let dogNameCharlie = "Charlie"
        static let dogNameEcho = "Echo"

        static let january1Morning = TestHelper.Time.Date.iso8601("2024-01-01T09:00:00Z")
        static let january1Evening = TestHelper.Time.Date.iso8601("2024-01-01T18:00:00Z")
        static let january2Morning = TestHelper.Time.Date.iso8601("2024-01-02T09:30:00Z")
        static let january2Evening = TestHelper.Time.Date.iso8601("2024-01-02T20:00:00Z")
        static let january2Cutoff = TestHelper.Time.Date.iso8601("2024-01-02T00:00:00Z")
        static let january3Morning = TestHelper.Time.Date.iso8601("2024-01-03T09:30:00Z")
        static let january4Morning = TestHelper.Time.Date.iso8601("2024-01-04T09:30:00Z")

        static let logLimit = 4
        static let reducedLogLimit = 3

        static let dogUUIDAlpha = UUID(uuidString: "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA")!
        static let dogUUIDBravo = UUID(uuidString: "BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBBB")!
        static let dogUUIDCharlie = UUID(uuidString: "CCCCCCCC-CCCC-CCCC-CCCC-CCCCCCCCCCCC")!
        static let dogUUIDUnknown = UUID(uuidString: "DDDDDDDD-DDDD-DDDD-DDDD-DDDDDDDDDDDD")!

        static let logUUIDAlphaRecent = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
        static let logUUIDAlphaMid = UUID(uuidString: "88888888-8888-8888-8888-888888888888")!
        static let logUUIDAlphaOld = UUID(uuidString: "22222222-2222-2222-2222-222222222222")!
        static let logUUIDBravoRecent = UUID(uuidString: "33333333-3333-3333-3333-333333333333")!
        static let logUUIDBravoOld = UUID(uuidString: "44444444-4444-4444-4444-444444444444")!

        static let reminderUUIDOne = UUID(uuidString: "55555555-5555-5555-5555-555555555555")!
        static let reminderUUIDTwo = UUID(uuidString: "66666666-6666-6666-6666-666666666666")!
        static let reminderUUIDThree = UUID(uuidString: "77777777-7777-7777-7777-777777777777")!
        static let reminderUUIDFour = UUID(uuidString: "88888888-4444-4444-4444-444444444444")!
        static let reminderUUIDFive = UUID(uuidString: "99999999-5555-5555-5555-555555555555")!
        static let reminderUUIDSix = UUID(uuidString: "AAAAAAAA-6666-6666-6666-666666666666")!

        static let reminderBasis = TestHelper.Time.Date.iso8601("2024-06-01T00:00:00Z")
    }

    private var originalGlobalTypes: GlobalTypes?

    override func setUp() {
        super.setUp()
        originalGlobalTypes = GlobalTypes.shared
        GlobalTypes.shared = GlobalTypes.defaultGlobalTypes()
    }

    override func tearDown() {
        GlobalTypes.shared = originalGlobalTypes
        super.tearDown()
    }

    func testCopyProducesIndependentDogManager() {
        let environment = makeSampleEnvironment()
        guard let copiedManager = environment.manager.copy() as? DogManager else {
            return XCTFail("Expected DogManager copy")
        }

        let originalDog = environment.manager.findDog(dogUUID: TestConstant.dogUUIDAlpha)
        let copiedDog = copiedManager.findDog(dogUUID: TestConstant.dogUUIDAlpha)

        XCTAssertNotNil(originalDog)
        XCTAssertNotNil(copiedDog)
        guard let originalDog, let copiedDog else { return }

        XCTAssertTrue(copiedDog.isEqual(originalDog))
        XCTAssertFalse(copiedDog === originalDog)

        XCTAssertTrue(copiedDog.changeDogName(dogName: "Renamed"))
        XCTAssertEqual(originalDog.dogName, TestConstant.dogNameAlpha)
        XCTAssertEqual(copiedManager.dogs.count, environment.manager.dogs.count)
    }

    func testAddDogReplacesExistingAndSortsByNameThenId() {
        let manager = DogManager()
        let initial = makeDog(
            uuid: TestConstant.dogUUIDAlpha,
            name: TestConstant.dogNameCharlie,
            dogId: 3
        )
        let other = makeDog(
            uuid: TestConstant.dogUUIDBravo,
            name: TestConstant.dogNameBuddy,
            dogId: 2
        )
        let replacement = makeDog(
            uuid: TestConstant.dogUUIDAlpha,
            name: TestConstant.dogNameBuddy,
            dogId: 1
        )

        manager.addDog(dog: initial)
        manager.addDog(dog: other)
        manager.addDog(dog: replacement)

        XCTAssertEqual(manager.dogs.count, 2)
        XCTAssertTrue(manager.dogs.first === replacement)
        XCTAssertEqual(manager.dogs.map { $0.dogUUID }, [TestConstant.dogUUIDAlpha, TestConstant.dogUUIDBravo])
        XCTAssertEqual(manager.dogs.map { $0.dogId }, [1, 2])
    }

    func testAddDogsDeduplicatesAndSortsByName() {
        let manager = DogManager()
        let first = makeDog(uuid: TestConstant.dogUUIDAlpha, name: TestConstant.dogNameCharlie)
        let second = makeDog(uuid: TestConstant.dogUUIDBravo, name: TestConstant.dogNameAlpha)
        let duplicate = makeDog(uuid: TestConstant.dogUUIDAlpha, name: TestConstant.dogNameEcho)

        manager.addDogs(dogs: [first, second, duplicate])

        XCTAssertEqual(manager.dogs.count, 2)
        XCTAssertEqual(manager.dogs.map { $0.dogName }, [TestConstant.dogNameAlpha, TestConstant.dogNameEcho])
        XCTAssertTrue(manager.findDog(dogUUID: TestConstant.dogUUIDAlpha) === duplicate)
    }

    func testFindDogReturnsMatchingDog() {
        let environment = makeSampleEnvironment()

        XCTAssertTrue(environment.manager.findDog(dogUUID: TestConstant.dogUUIDAlpha) === environment.dogAlpha)
        XCTAssertNil(environment.manager.findDog(dogUUID: TestConstant.dogUUIDCharlie))
    }

    func testRemoveDogReturnsExpectedResult() {
        let environment = makeSampleEnvironment()

        XCTAssertTrue(environment.manager.removeDog(dogUUID: TestConstant.dogUUIDAlpha))
        XCTAssertNil(environment.manager.findDog(dogUUID: TestConstant.dogUUIDAlpha))
        XCTAssertFalse(environment.manager.removeDog(dogUUID: TestConstant.dogUUIDAlpha))
    }

    func testHasCreatedReminderReflectsReminderPresence() {
        let reminder = makeReminder(
            uuid: TestConstant.reminderUUIDOne,
            basis: TestConstant.reminderBasis,
            interval: 60,
            actionTypeId: 1
        )
        let dogWithoutReminders = makeDog(uuid: TestConstant.dogUUIDAlpha, name: TestConstant.dogNameAlpha)
        let dogWithReminder = makeDog(
            uuid: TestConstant.dogUUIDBravo,
            name: TestConstant.dogNameBravo,
            reminders: [reminder]
        )

        let manager = DogManager()
        manager.addDogs(dogs: [dogWithoutReminders, dogWithReminder])

        XCTAssertTrue(manager.hasCreatedReminder)
        XCTAssertTrue(manager.removeDog(dogUUID: dogWithReminder.dogUUID))
        XCTAssertFalse(manager.hasCreatedReminder)
    }

    func testAllLogsGroupedByDateRespectsLimitAndGroupsEntries() {
        let environment = makeSampleEnvironment()
        let filter = LogsFilter(dogManagerForDogUUIDs: environment.manager)
        let sort = LogsSort(dateType: .logStartDate, sortDirection: .descending)

        let grouped = environment.manager.allLogsGroupedByDate(
            filter: filter,
            sort: sort,
            limit: TestConstant.logLimit
        )
        let groupedUUIDs = grouped.map { dateGroup in
            return dateGroup.map { $0.1.logUUID }
        }

        XCTAssertEqual(
            groupedUUIDs,
            [
                [TestConstant.logUUIDAlphaRecent],
                [TestConstant.logUUIDBravoRecent],
                [TestConstant.logUUIDBravoOld, TestConstant.logUUIDAlphaOld],
            ]
        )

        let limited = environment.manager.allLogsGroupedByDate(
            filter: filter,
            sort: sort,
            limit: TestConstant.reducedLogLimit
        )
        let limitedUUIDs = limited.flatMap { dateGroup in
            return dateGroup.map { $0.1.logUUID }
        }

        XCTAssertEqual(
            limitedUUIDs,
            [
                TestConstant.logUUIDAlphaRecent,
                TestConstant.logUUIDBravoRecent,
                TestConstant.logUUIDBravoOld,
            ]
        )
    }

    func testAllLogsGroupedByDateAscendingSortGroupsChronologically() {
        let environment = makeSampleEnvironment()
        let filter = LogsFilter(dogManagerForDogUUIDs: environment.manager)
        let sort = LogsSort(dateType: .logStartDate, sortDirection: .ascending)

        let grouped = environment.manager.allLogsGroupedByDate(
            filter: filter,
            sort: sort,
            limit: TestConstant.logLimit
        )

        let groupedUUIDs = grouped.map { group in
            return group.map { $0.1.logUUID }
        }

        XCTAssertEqual(
            groupedUUIDs,
            [
                [TestConstant.logUUIDAlphaOld, TestConstant.logUUIDBravoOld],
                [TestConstant.logUUIDBravoRecent],
                [TestConstant.logUUIDAlphaRecent],
            ]
        )
    }

    func testAllLogsGroupedByDateRestrictToSpecificDayUsesCalendarBoundaries() {
        let environment = makeSampleEnvironment()
        let filter = LogsFilter(dogManagerForDogUUIDs: environment.manager)
        let sort = LogsSort(dateType: .logStartDate, sortDirection: .descending)

        let restricted = environment.manager.allLogsGroupedByDate(
            filter: filter,
            sort: sort,
            limit: TestConstant.logLimit,
            restrictToDay: TestConstant.january1Morning
        )

        XCTAssertEqual(restricted.count, 1)
        let restrictedUUIDs = restricted.first?.map { $0.1.logUUID }
        XCTAssertEqual(restrictedUUIDs, [TestConstant.logUUIDBravoOld, TestConstant.logUUIDAlphaOld])
    }

    func testAllLogsGroupedByDateFiltersOutUnselectedDogs() {
        let environment = makeSampleEnvironment()
        let filter = LogsFilter(dogManagerForDogUUIDs: environment.manager)
        filter.filteredDogsUUIDs = [environment.dogAlpha.dogUUID]
        let sort = LogsSort(dateType: .logStartDate, sortDirection: .descending)

        let grouped = environment.manager.allLogsGroupedByDate(
            filter: filter,
            sort: sort,
            limit: TestConstant.logLimit
        )

        let groupedUUIDs = grouped.map { group in
            return group.map { $0.1.logUUID }
        }

        XCTAssertEqual(groupedUUIDs, [[TestConstant.logUUIDAlphaRecent], [TestConstant.logUUIDAlphaOld]])
    }

    func testAllLogsGroupedByDateWithNonPositiveLimitReturnsEmpty() {
        let environment = makeSampleEnvironment()
        let filter = LogsFilter(dogManagerForDogUUIDs: environment.manager)
        let sort = LogsSort(dateType: .logStartDate, sortDirection: .descending)

        let grouped = environment.manager.allLogsGroupedByDate(filter: filter, sort: sort, limit: 0)
        XCTAssertTrue(grouped.isEmpty)
    }

    func testAllLogsGroupedByDateRestrictToSpecificDayWithoutLogsReturnsEmpty() {
        let environment = makeSampleEnvironment()
        let filter = LogsFilter(dogManagerForDogUUIDs: environment.manager)
        let sort = LogsSort(dateType: .logStartDate, sortDirection: .descending)

        let restricted = environment.manager.allLogsGroupedByDate(
            filter: filter,
            sort: sort,
            limit: TestConstant.logLimit,
            restrictToDay: TestConstant.january4Morning
        )

        XCTAssertTrue(restricted.isEmpty)
    }

    func testLogCountsByDayAggregatesNormalizedDays() {
        let environment = makeSampleEnvironment()
        let filter = LogsFilter(dogManagerForDogUUIDs: environment.manager)
        let sort = LogsSort(dateType: .logStartDate, sortDirection: .descending)

        let counts = environment.manager.logCountsByDay(
            filter: filter,
            sort: sort,
            days: [
                TestConstant.january3Morning,
                TestConstant.january1Evening,
                TestConstant.january1Morning,
            ]
        )

        let calendar = Calendar.user
        let january1 = calendar.startOfDay(for: TestConstant.january1Morning)
        let january3 = calendar.startOfDay(for: TestConstant.january3Morning)
        let january2 = calendar.startOfDay(for: TestConstant.january2Morning)

        XCTAssertEqual(counts[january1], 2)
        XCTAssertEqual(counts[january3], 1)
        XCTAssertNil(counts[january2])
        XCTAssertEqual(counts.count, 2)
    }

    func testLogCountsByDayRespectsFilteredDogs() {
        let environment = makeSampleEnvironment()
        let filter = LogsFilter(dogManagerForDogUUIDs: environment.manager)
        filter.filteredDogsUUIDs = [environment.dogAlpha.dogUUID]
        let sort = LogsSort(dateType: .logStartDate, sortDirection: .descending)

        let counts = environment.manager.logCountsByDay(
            filter: filter,
            sort: sort,
            days: [
                TestConstant.january1Morning,
                TestConstant.january3Morning,
            ]
        )

        let calendar = Calendar.user
        let january1 = calendar.startOfDay(for: TestConstant.january1Morning)
        let january3 = calendar.startOfDay(for: TestConstant.january3Morning)

        XCTAssertEqual(counts[january1], 1)
        XCTAssertEqual(counts[january3], 1)
        XCTAssertEqual(counts.count, 2)
    }

    func testLogCountsByDayWithEmptyDaysReturnsEmptyDictionary() {
        let environment = makeSampleEnvironment()
        let filter = LogsFilter(dogManagerForDogUUIDs: environment.manager)
        let sort = LogsSort(dateType: .logStartDate, sortDirection: .descending)

        let counts = environment.manager.logCountsByDay(filter: filter, sort: sort, days: [])
        XCTAssertTrue(counts.isEmpty)
    }

    func testFilteredLogSequencesRespectsUUIDFilterLimitAndEvaluator() {
        let environment = makeSampleEnvironment()
        let filter = LogsFilter(dogManagerForDogUUIDs: environment.manager)
        filter.filteredDogsUUIDs = [environment.dogAlpha.dogUUID]
        filter.filteredLogActionActionTypeIds = [TestConstant.primaryActionTypeId]
        let sort = LogsSort(dateType: .logStartDate, sortDirection: .descending)

        let sequences = environment.manager.filteredLogSequences(
            filter: filter,
            sort: sort,
            limitPerDog: 1,
            evaluator: filter.makeEvaluator()
        )

        XCTAssertEqual(sequences.count, 1)
        let sequence = sequences.first
        XCTAssertEqual(sequence?.dogUUID, environment.dogAlpha.dogUUID)
        XCTAssertEqual(sequence?.logs.map(\.logUUID), [TestConstant.logUUIDAlphaRecent])
    }

    func testFilteredLogSequencesStopsWhenAdditionalFilterRequestsTermination() {
        let environment = makeSampleEnvironment()
        let filter = LogsFilter(dogManagerForDogUUIDs: environment.manager)
        let sort = LogsSort(dateType: .logStartDate, sortDirection: .descending)

        let sequences = environment.manager.filteredLogSequences(
            filter: filter,
            sort: sort,
            limitPerDog: nil,
            evaluator: filter.makeEvaluator(),
            additionalFilter: { log in
                return log.logStartDate < TestConstant.january2Cutoff ? .excludeAndStop : .include
            }
        )

        let alphaSequence = sequences.first { $0.dogUUID == environment.dogAlpha.dogUUID }
        let bravoSequence = sequences.first { $0.dogUUID == environment.dogBravo.dogUUID }

        XCTAssertEqual(alphaSequence?.logs.map(\.logUUID), [TestConstant.logUUIDAlphaRecent])
        XCTAssertEqual(bravoSequence?.logs.map(\.logUUID), [TestConstant.logUUIDBravoRecent])
    }

    func testFilteredLogSequencesTreatsZeroLimitAsUnlimitedAndContinuesAfterSkippingLog() {
        let logRecent = makeLog(
            uuid: TestConstant.logUUIDAlphaRecent,
            startDate: TestConstant.january3Morning,
            actionTypeId: TestConstant.primaryActionTypeId
        )
        let logMid = makeLog(
            uuid: TestConstant.logUUIDAlphaMid,
            startDate: TestConstant.january2Evening,
            actionTypeId: TestConstant.primaryActionTypeId
        )
        let logOld = makeLog(
            uuid: TestConstant.logUUIDAlphaOld,
            startDate: TestConstant.january1Morning,
            actionTypeId: TestConstant.secondaryActionTypeId
        )
        let dog = makeDog(
            uuid: TestConstant.dogUUIDAlpha,
            name: TestConstant.dogNameAlpha,
            logs: [logRecent, logMid, logOld]
        )

        let manager = DogManager()
        manager.addDog(dog: dog)

        let filter = LogsFilter(dogManagerForDogUUIDs: manager)
        filter.filteredDogsUUIDs = [dog.dogUUID]
        let sort = LogsSort(dateType: .logStartDate, sortDirection: .descending)

        let sequences = manager.filteredLogSequences(
            filter: filter,
            sort: sort,
            limitPerDog: 0,
            evaluator: filter.makeEvaluator(),
            additionalFilter: { log in
                return log.logUUID == TestConstant.logUUIDAlphaMid ? .excludeAndContinue : .include
            }
        )

        XCTAssertEqual(sequences.count, 1)
        XCTAssertEqual(
            sequences.first?.logs.map(\.logUUID),
            [TestConstant.logUUIDAlphaRecent, TestConstant.logUUIDAlphaOld]
        )
    }

    func testFilteredLogSequencesWithoutEvaluatorReturnsAllLogsSorted() {
        let environment = makeSampleEnvironment()
        let filter = LogsFilter(dogManagerForDogUUIDs: environment.manager)
        let sort = LogsSort(dateType: .logStartDate, sortDirection: .ascending)

        let sequences = environment.manager.filteredLogSequences(
            filter: filter,
            sort: sort,
            limitPerDog: nil,
            evaluator: filter.makeEvaluator()
        )

        XCTAssertEqual(sequences.count, 2)

        let sequenceDictionary = Dictionary(uniqueKeysWithValues: sequences.map { sequence in
            return (sequence.dogUUID, sequence.logs.map(\.logUUID))
        })

        XCTAssertEqual(
            sequenceDictionary[environment.dogAlpha.dogUUID],
            [TestConstant.logUUIDAlphaOld, TestConstant.logUUIDAlphaRecent]
        )
        XCTAssertEqual(
            sequenceDictionary[environment.dogBravo.dogUUID],
            [TestConstant.logUUIDBravoOld, TestConstant.logUUIDBravoRecent]
        )
    }

    func testMatchingRemindersReturnsEarliestEnabledReminderAcrossDogs() {
        guard
            let globalTypes = GlobalTypes.shared,
            let mapping = globalTypes.mappingLogActionTypeReminderActionTypes.first,
            let logActionType = globalTypes.logActionTypes.first(where: { $0.logActionTypeId == mapping.logActionTypeId })
        else {
            return XCTFail("Missing global type mapping for reminders")
        }

        let reminderActionTypeId = mapping.reminderActionTypeId
        let earliest = makeReminder(
            uuid: TestConstant.reminderUUIDOne,
            basis: TestConstant.reminderBasis,
            interval: 60,
            actionTypeId: reminderActionTypeId
        )
        let later = makeReminder(
            uuid: TestConstant.reminderUUIDTwo,
            basis: TestConstant.reminderBasis,
            interval: 600,
            actionTypeId: reminderActionTypeId
        )
        let disabled = makeReminder(
            uuid: TestConstant.reminderUUIDThree,
            basis: TestConstant.reminderBasis,
            interval: 30,
            actionTypeId: reminderActionTypeId,
            isEnabled: false
        )

        let dogWithMatches = makeDog(
            uuid: TestConstant.dogUUIDAlpha,
            name: TestConstant.dogNameAlpha,
            reminders: [later, earliest, disabled]
        )
        let dogWithoutMatches = makeDog(uuid: TestConstant.dogUUIDBravo, name: TestConstant.dogNameBravo)

        let manager = DogManager()
        manager.addDogs(dogs: [dogWithMatches, dogWithoutMatches])

        let matches = manager.matchingReminders(
            dogUUIDs: [dogWithMatches.dogUUID, dogWithoutMatches.dogUUID],
            logActionType: logActionType,
            logCustomActionName: nil
        )

        XCTAssertEqual(matches.count, 1)
        XCTAssertEqual(matches.first?.0, dogWithMatches.dogUUID)
        XCTAssertEqual(matches.first?.1.reminderUUID, earliest.reminderUUID)
    }

    func testMatchingRemindersRequiresCustomActionNameWhenAllowed() {
        guard
            let globalTypes = GlobalTypes.shared,
            let mapping = globalTypes.mappingLogActionTypeReminderActionTypes.first(where: { mapping in
                return globalTypes.reminderActionTypes.first(where: { $0.reminderActionTypeId == mapping.reminderActionTypeId })?.allowsCustom == true
            }),
            let logActionType = globalTypes.logActionTypes.first(where: { $0.logActionTypeId == mapping.logActionTypeId })
        else {
            return XCTFail("Missing global type mapping with custom reminder support")
        }

        let reminderActionTypeId = mapping.reminderActionTypeId
        let matching = makeReminder(
            uuid: TestConstant.reminderUUIDOne,
            basis: TestConstant.reminderBasis,
            interval: 120,
            actionTypeId: reminderActionTypeId,
            customActionName: "Walk"
        )
        let nonMatching = makeReminder(
            uuid: TestConstant.reminderUUIDTwo,
            basis: TestConstant.reminderBasis,
            interval: 60,
            actionTypeId: reminderActionTypeId,
            customActionName: "Play"
        )

        let dog = makeDog(
            uuid: TestConstant.dogUUIDAlpha,
            name: TestConstant.dogNameAlpha,
            reminders: [matching, nonMatching]
        )

        let manager = DogManager()
        manager.addDog(dog: dog)

        let matches = manager.matchingReminders(
            dogUUIDs: [dog.dogUUID],
            logActionType: logActionType,
            logCustomActionName: "Walk"
        )
        XCTAssertEqual(matches.count, 1)
        XCTAssertEqual(matches.first?.1.reminderUUID, matching.reminderUUID)

        let missing = manager.matchingReminders(
            dogUUIDs: [dog.dogUUID],
            logActionType: logActionType,
            logCustomActionName: nil
        )
        XCTAssertTrue(missing.isEmpty)
    }

    func testMatchingRemindersTreatsNilAndBlankCustomNamesAsEquivalent() {
        guard
            let globalTypes = GlobalTypes.shared,
            let mapping = globalTypes.mappingLogActionTypeReminderActionTypes.first(where: { mapping in
                return globalTypes.reminderActionTypes.first(where: { $0.reminderActionTypeId == mapping.reminderActionTypeId })?.allowsCustom == true
            }),
            let logActionType = globalTypes.logActionTypes.first(where: { $0.logActionTypeId == mapping.logActionTypeId })
        else {
            return XCTFail("Missing global type mapping with custom reminder support")
        }

        let reminderActionTypeId = mapping.reminderActionTypeId
        let reminder = makeReminder(
            uuid: TestConstant.reminderUUIDThree,
            basis: TestConstant.reminderBasis,
            interval: 300,
            actionTypeId: reminderActionTypeId,
            customActionName: nil
        )

        let dog = makeDog(
            uuid: TestConstant.dogUUIDAlpha,
            name: TestConstant.dogNameAlpha,
            reminders: [reminder]
        )

        let manager = DogManager()
        manager.addDog(dog: dog)

        let matches = manager.matchingReminders(
            dogUUIDs: [dog.dogUUID],
            logActionType: logActionType,
            logCustomActionName: nil
        )

        XCTAssertEqual(matches.count, 1)
        XCTAssertEqual(matches.first?.1.reminderUUID, reminder.reminderUUID)
    }

    func testMatchingRemindersTrimsCustomActionNamesBeforeComparison() {
        guard
            let globalTypes = GlobalTypes.shared,
            let mapping = globalTypes.mappingLogActionTypeReminderActionTypes.first(where: { mapping in
                return globalTypes.reminderActionTypes.first(where: { $0.reminderActionTypeId == mapping.reminderActionTypeId })?.allowsCustom == true
            }),
            let logActionType = globalTypes.logActionTypes.first(where: { $0.logActionTypeId == mapping.logActionTypeId })
        else {
            return XCTFail("Missing global type mapping with custom reminder support")
        }

        let reminderActionTypeId = mapping.reminderActionTypeId
        let reminder = makeReminder(
            uuid: TestConstant.reminderUUIDFour,
            basis: TestConstant.reminderBasis,
            interval: 120,
            actionTypeId: reminderActionTypeId,
            customActionName: "Walk"
        )

        let dog = makeDog(
            uuid: TestConstant.dogUUIDAlpha,
            name: TestConstant.dogNameAlpha,
            reminders: [reminder]
        )

        let manager = DogManager()
        manager.addDog(dog: dog)

        let matches = manager.matchingReminders(
            dogUUIDs: [dog.dogUUID],
            logActionType: logActionType,
            logCustomActionName: "  Walk  "
        )

        XCTAssertEqual(matches.count, 1)
        XCTAssertEqual(matches.first?.1.reminderUUID, reminder.reminderUUID)
    }

    func testMatchingRemindersOnlyIncludesRequestedDogs() {
        guard
            let globalTypes = GlobalTypes.shared,
            let mapping = globalTypes.mappingLogActionTypeReminderActionTypes.first,
            let logActionType = globalTypes.logActionTypes.first(where: { $0.logActionTypeId == mapping.logActionTypeId })
        else {
            return XCTFail("Missing global type mapping for reminders")
        }

        let reminderActionTypeId = mapping.reminderActionTypeId
        let alphaReminder = makeReminder(
            uuid: TestConstant.reminderUUIDFour,
            basis: TestConstant.reminderBasis,
            interval: 120,
            actionTypeId: reminderActionTypeId
        )
        let bravoReminder = makeReminder(
            uuid: TestConstant.reminderUUIDFive,
            basis: TestConstant.reminderBasis,
            interval: 180,
            actionTypeId: reminderActionTypeId
        )

        let dogAlpha = makeDog(
            uuid: TestConstant.dogUUIDAlpha,
            name: TestConstant.dogNameAlpha,
            reminders: [alphaReminder]
        )
        let dogBravo = makeDog(
            uuid: TestConstant.dogUUIDBravo,
            name: TestConstant.dogNameBravo,
            reminders: [bravoReminder]
        )

        let manager = DogManager()
        manager.addDogs(dogs: [dogAlpha, dogBravo])

        let matches = manager.matchingReminders(
            dogUUIDs: [dogAlpha.dogUUID],
            logActionType: logActionType,
            logCustomActionName: nil
        )

        XCTAssertEqual(matches.count, 1)
        XCTAssertEqual(matches.first?.0, dogAlpha.dogUUID)
        XCTAssertEqual(matches.first?.1.reminderUUID, alphaReminder.reminderUUID)
    }

    func testMatchingRemindersIgnoresUnknownDogUUIDs() {
        guard
            let globalTypes = GlobalTypes.shared,
            let mapping = globalTypes.mappingLogActionTypeReminderActionTypes.first,
            let logActionType = globalTypes.logActionTypes.first(where: { $0.logActionTypeId == mapping.logActionTypeId })
        else {
            return XCTFail("Missing global type mapping for reminders")
        }

        let reminderActionTypeId = mapping.reminderActionTypeId
        let reminder = makeReminder(
            uuid: TestConstant.reminderUUIDOne,
            basis: TestConstant.reminderBasis,
            interval: 60,
            actionTypeId: reminderActionTypeId
        )

        let dog = makeDog(
            uuid: TestConstant.dogUUIDAlpha,
            name: TestConstant.dogNameAlpha,
            reminders: [reminder]
        )

        let manager = DogManager()
        manager.addDog(dog: dog)

        let matches = manager.matchingReminders(
            dogUUIDs: [dog.dogUUID, TestConstant.dogUUIDUnknown],
            logActionType: logActionType,
            logCustomActionName: nil
        )

        XCTAssertEqual(matches.count, 1)
        XCTAssertEqual(matches.first?.0, dog.dogUUID)
    }

    func testMatchingRemindersOmitsWeeklyRemindersMarkedAsSkipping() {
        guard
            let globalTypes = GlobalTypes.shared,
            let mapping = globalTypes.mappingLogActionTypeReminderActionTypes.first,
            let logActionType = globalTypes.logActionTypes.first(where: { $0.logActionTypeId == mapping.logActionTypeId })
        else {
            return XCTFail("Missing global type mapping for reminders")
        }

        let reminderActionTypeId = mapping.reminderActionTypeId
        let active = TestHelper.Reminder.Builder.weekly(
            basis: TestConstant.reminderBasis,
            days: [.monday],
            hour: 9,
            minute: 0,
            skipped: nil,
            uuid: TestConstant.reminderUUIDFive,
            actionTypeId: reminderActionTypeId
        )
        let skipping = TestHelper.Reminder.Builder.weekly(
            basis: TestConstant.reminderBasis,
            days: [.tuesday],
            hour: 9,
            minute: 0,
            skipped: TestConstant.january2Morning,
            uuid: TestConstant.reminderUUIDSix,
            actionTypeId: reminderActionTypeId
        )

        let dog = makeDog(
            uuid: TestConstant.dogUUIDAlpha,
            name: TestConstant.dogNameAlpha,
            reminders: [active, skipping]
        )

        let manager = DogManager()
        manager.addDog(dog: dog)

        let matches = manager.matchingReminders(
            dogUUIDs: [dog.dogUUID],
            logActionType: logActionType,
            logCustomActionName: nil
        )

        XCTAssertEqual(matches.count, 1)
        XCTAssertEqual(matches.first?.1.reminderUUID, active.reminderUUID)
    }

    func testMatchingRemindersReturnsEarliestReminderPerDog() {
        guard
            let globalTypes = GlobalTypes.shared,
            let mapping = globalTypes.mappingLogActionTypeReminderActionTypes.first,
            let logActionType = globalTypes.logActionTypes.first(where: { $0.logActionTypeId == mapping.logActionTypeId })
        else {
            return XCTFail("Missing global type mapping for reminders")
        }

        let reminderActionTypeId = mapping.reminderActionTypeId
        let alphaEarly = makeReminder(
            uuid: TestConstant.reminderUUIDFour,
            basis: TestConstant.reminderBasis,
            interval: 120,
            actionTypeId: reminderActionTypeId
        )
        let alphaLate = makeReminder(
            uuid: TestConstant.reminderUUIDFive,
            basis: TestConstant.reminderBasis,
            interval: 600,
            actionTypeId: reminderActionTypeId
        )
        let bravoEarly = makeReminder(
            uuid: TestConstant.reminderUUIDSix,
            basis: TestConstant.reminderBasis,
            interval: 90,
            actionTypeId: reminderActionTypeId
        )
        let bravoLate = makeReminder(
            uuid: TestConstant.reminderUUIDThree,
            basis: TestConstant.reminderBasis,
            interval: 300,
            actionTypeId: reminderActionTypeId
        )

        let dogAlpha = makeDog(
            uuid: TestConstant.dogUUIDAlpha,
            name: TestConstant.dogNameAlpha,
            reminders: [alphaLate, alphaEarly]
        )
        let dogBravo = makeDog(
            uuid: TestConstant.dogUUIDBravo,
            name: TestConstant.dogNameBravo,
            reminders: [bravoLate, bravoEarly]
        )

        let manager = DogManager()
        manager.addDogs(dogs: [dogAlpha, dogBravo])

        let matches = manager.matchingReminders(
            dogUUIDs: [dogAlpha.dogUUID, dogBravo.dogUUID],
            logActionType: logActionType,
            logCustomActionName: nil
        )

        XCTAssertEqual(matches.count, 2)

        let matchDictionary = Dictionary(uniqueKeysWithValues: matches.map { (uuid, reminder) in
            return (uuid, reminder.reminderUUID)
        })

        XCTAssertEqual(matchDictionary[dogAlpha.dogUUID], alphaEarly.reminderUUID)
        XCTAssertEqual(matchDictionary[dogBravo.dogUUID], bravoEarly.reminderUUID)
    }

    func testMatchingRemindersReturnsEmptyWhenNoAssociatedReminderTypeExists() {
        let logActionType = LogActionType(
            logActionTypeId: TestConstant.unmappedLogActionTypeId,
            internalValue: "unmapped",
            readableValue: "Unmapped",
            emoji: "🐶",
            sortOrder: 99,
            allowsCustom: false,
            supportsEndDate: false,
            lightModeColorHex: "#000000",
            darkModeColorHex: "#000000"
        )

        let reminder = makeReminder(
            uuid: TestConstant.reminderUUIDOne,
            basis: TestConstant.reminderBasis,
            interval: 120,
            actionTypeId: 1
        )
        let dog = makeDog(
            uuid: TestConstant.dogUUIDAlpha,
            name: TestConstant.dogNameAlpha,
            reminders: [reminder]
        )
        let manager = DogManager()
        manager.addDog(dog: dog)

        let matches = manager.matchingReminders(
            dogUUIDs: [dog.dogUUID],
            logActionType: logActionType,
            logCustomActionName: nil
        )
        XCTAssertTrue(matches.isEmpty)
    }

    // MARK: - Helpers

    private struct SampleEnvironment {
        let manager: DogManager
        let dogAlpha: Dog
        let dogBravo: Dog
        let logAlphaRecent: Log
        let logAlphaOld: Log
        let logBravoRecent: Log
        let logBravoOld: Log
    }

    private func makeSampleEnvironment() -> SampleEnvironment {
        let logAlphaRecent = makeLog(
            uuid: TestConstant.logUUIDAlphaRecent,
            startDate: TestConstant.january3Morning,
            actionTypeId: TestConstant.primaryActionTypeId
        )
        let logAlphaOld = makeLog(
            uuid: TestConstant.logUUIDAlphaOld,
            startDate: TestConstant.january1Morning,
            actionTypeId: TestConstant.secondaryActionTypeId
        )
        let logBravoRecent = makeLog(
            uuid: TestConstant.logUUIDBravoRecent,
            startDate: TestConstant.january2Morning,
            actionTypeId: TestConstant.primaryActionTypeId
        )
        let logBravoOld = makeLog(
            uuid: TestConstant.logUUIDBravoOld,
            startDate: TestConstant.january1Evening,
            actionTypeId: TestConstant.secondaryActionTypeId
        )

        let dogAlpha = makeDog(
            uuid: TestConstant.dogUUIDAlpha,
            name: TestConstant.dogNameAlpha,
            logs: [logAlphaRecent, logAlphaOld]
        )
        let dogBravo = makeDog(
            uuid: TestConstant.dogUUIDBravo,
            name: TestConstant.dogNameBravo,
            logs: [logBravoRecent, logBravoOld]
        )

        let manager = DogManager()
        manager.addDogs(dogs: [dogAlpha, dogBravo])

        return SampleEnvironment(
            manager: manager,
            dogAlpha: dogAlpha,
            dogBravo: dogBravo,
            logAlphaRecent: logAlphaRecent,
            logAlphaOld: logAlphaOld,
            logBravoRecent: logBravoRecent,
            logBravoOld: logBravoOld
        )
    }

    private func makeDog(
        uuid: UUID,
        name: String,
        dogId: Int? = nil,
        reminders: [Reminder] = [],
        logs: [Log] = []
    ) -> Dog {
        return Dog(
            dogId: dogId,
            dogUUID: uuid,
            dogName: name,
            reminderManager: DogReminderManager(reminders: reminders),
            logManager: DogLogManager(logs: logs, parentDog: nil)
        )
    }

    private func makeLog(
        uuid: UUID,
        startDate: Date,
        actionTypeId: Int,
        createdBy: String = TestConstant.createdBy,
        created: Date? = nil
    ) -> Log {
        return Log(
            logUUID: uuid,
            logCreated: created ?? startDate,
            logCreatedBy: createdBy,
            logActionTypeId: actionTypeId,
            logStartDate: startDate
        )
    }

    private func makeReminder(
        uuid: UUID,
        basis: Date,
        interval: TimeInterval,
        actionTypeId: Int,
        isEnabled: Bool = true,
        customActionName: String? = nil
    ) -> Reminder {
        return TestHelper.Reminder.Builder.countdown(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            interval: interval,
            uuid: uuid,
            isEnabled: isEnabled,
            actionTypeId: actionTypeId,
            customActionName: customActionName
        )
    }
}
