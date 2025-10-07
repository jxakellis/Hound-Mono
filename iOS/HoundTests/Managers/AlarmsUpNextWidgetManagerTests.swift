//
//  AlarmsUpNextWidgetManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 10/5/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation
import ObjectiveC
import WidgetKit
@testable import Hound
import XCTest

final class AlarmsUpNextWidgetManagerTests: XCTestCase {
    private enum TestConstant {
        static let referenceDate = TestHelper.Time.Date.iso8601("2024-06-01T12:00:00Z")
        static let trimmingReferenceDate = TestHelper.Time.Date.iso8601("2024-07-01T09:00:00Z")
        static let duplicateReferenceDate = TestHelper.Time.Date.iso8601("2024-08-01T08:30:00Z")
        static let tieReferenceDate = TestHelper.Time.Date.iso8601("2024-09-01T10:00:00Z")
        static let filteringReferenceDate = TestHelper.Time.Date.iso8601("2024-10-15T14:00:00Z")
        static let sequentialReminderSpacing: TimeInterval = 90.0
        static let oneMinute: TimeInterval = 60.0
        static let threeMinutes: TimeInterval = 180.0
        static let fourMinutes: TimeInterval = 240.0
        static let fiveMinutes: TimeInterval = 300.0
        static let tenMinutes: TimeInterval = 600.0
        static let fifteenMinutes: TimeInterval = 900.0
        static let oneHour: TimeInterval = 3_600.0
        static let feedActionTypeId = 1
        static let walkActionTypeId = 4
        static let storageKey = Constant.Widget.Storage.alarmsUpNextSnapshotKey
        static let queueProcessingTimeout: TimeInterval = 1.0
    }

    private var originalGlobalTypes: GlobalTypes?
    private var originalGlobalDogManager: DogManager?

    override func setUp() {
        super.setUp()
        originalGlobalTypes = GlobalTypes.shared
        GlobalTypes.shared = GlobalTypes.defaultGlobalTypes()
        originalGlobalDogManager = LocalConfiguration.globalDogManager
    }

    override func tearDown() {
        GlobalTypes.shared = originalGlobalTypes
        originalGlobalTypes = nil
        LocalConfiguration.globalDogManager = originalGlobalDogManager
        originalGlobalDogManager = nil
        WidgetCenterReloadSpy.reset()
        WidgetCenterReloadSpy.uninstall()
        super.tearDown()
    }

    func testInitializeBuildsSnapshotWhenNoCacheExists() throws {
        let referenceDate = TestConstant.referenceDate
        let expectedSnapshot = makeSnapshot(generatedAt: referenceDate, familyHasMultipleDogs: true)
        let dogManager = makeDogManager(with: [makeDog(name: "Fiona", reminders: [])])
        LocalConfiguration.globalDogManager = dogManager

        let userDefaults = UserDefaultsSpy()
        let snapshotStore = SnapshotStore<AlarmsUpNextWidgetSnapshot>(
            userDefaults: userDefaults,
            storageKey: TestConstant.storageKey
        )
        let builder = SnapshotBuilderSpy(snapshotToReturn: expectedSnapshot)
        let buildExpectation = expectation(description: "Build invoked")
        builder.onBuild = { buildExpectation.fulfill() }

        let persistExpectation = expectation(description: "Snapshot persisted")
        userDefaults.onSet = { persistExpectation.fulfill() }

        let manager = AlarmsUpNextWidgetManager(
            snapshotStore: snapshotStore,
            dateProvider: { referenceDate },
            snapshotBuilder: builder
        )

        manager.initialize()
        wait(for: [buildExpectation, persistExpectation], timeout: TestConstant.queueProcessingTimeout)

        XCTAssertEqual(builder.buildSnapshotCallCount, 1)
        let capturedDogManager = try XCTUnwrap(builder.capturedDogManagers.first ?? nil)
        XCTAssertTrue(capturedDogManager === dogManager)
        XCTAssertEqual(builder.capturedReferenceDates, [referenceDate])

        XCTAssertEqual(userDefaults.setCallCount, 1)
        let storedSnapshot = try decodeSnapshot(from: userDefaults)
        XCTAssertEqual(storedSnapshot, expectedSnapshot)
    }

    func testInitializeDoesNotBuildSnapshotWhenCacheExists() throws {
        let cachedSnapshot = makeSnapshot(generatedAt: TestConstant.referenceDate, reminders: [])
        let encodedSnapshot = try SnapshotStore<AlarmsUpNextWidgetSnapshot>.defaultEncoder().encode(cachedSnapshot)
        let userDefaults = UserDefaultsSpy(initialData: [TestConstant.storageKey: encodedSnapshot])
        let snapshotStore = SnapshotStore<AlarmsUpNextWidgetSnapshot>(
            userDefaults: userDefaults,
            storageKey: TestConstant.storageKey
        )
        let builder = SnapshotBuilderSpy(snapshotToReturn: cachedSnapshot)
        let invertedExpectation = expectation(description: "Build should not occur")
        invertedExpectation.isInverted = true
        builder.onBuild = { invertedExpectation.fulfill() }

        let manager = AlarmsUpNextWidgetManager(
            snapshotStore: snapshotStore,
            dateProvider: { TestConstant.referenceDate },
            snapshotBuilder: builder
        )

        manager.initialize()
        wait(for: [invertedExpectation], timeout: TestConstant.queueProcessingTimeout)

        XCTAssertEqual(builder.buildSnapshotCallCount, 0)
        XCTAssertEqual(userDefaults.setCallCount, 0)
    }

    func testSynchronizePersistsSnapshotWhenChangesDetected() throws {
        let cachedSnapshot = makeSnapshot(generatedAt: TestConstant.referenceDate, reminders: [])
        let updatedSnapshot = makeSnapshot(generatedAt: TestConstant.referenceDate, familyHasMultipleDogs: true)
        let encodedSnapshot = try SnapshotStore<AlarmsUpNextWidgetSnapshot>.defaultEncoder().encode(cachedSnapshot)
        let userDefaults = UserDefaultsSpy(initialData: [TestConstant.storageKey: encodedSnapshot])
        let snapshotStore = SnapshotStore<AlarmsUpNextWidgetSnapshot>(
            userDefaults: userDefaults,
            storageKey: TestConstant.storageKey
        )
        let builder = SnapshotBuilderSpy(snapshotToReturn: updatedSnapshot)
        let buildExpectation = expectation(description: "Build invoked")
        builder.onBuild = { buildExpectation.fulfill() }

        let manager = AlarmsUpNextWidgetManager(
            snapshotStore: snapshotStore,
            dateProvider: { TestConstant.referenceDate },
            snapshotBuilder: builder
        )

        let persistExpectation = expectation(description: "Snapshot persisted")
        userDefaults.onSet = { persistExpectation.fulfill() }

        var reloadExpectation: XCTestExpectation?
        WidgetCenterReloadSpy.reset()
        if WidgetCenterReloadSpy.install() {
            let expectation = expectation(description: "Reload invoked")
            WidgetCenterReloadSpy.reset {
                expectation.fulfill()
            }
            reloadExpectation = expectation
        }

        let dogManager = makeDogManager(with: [makeDog(name: "Otis", reminders: [])])
        manager.synchronize(dogManager: dogManager)

        if let reloadExpectation {
            wait(for: [buildExpectation, persistExpectation, reloadExpectation], timeout: TestConstant.queueProcessingTimeout)
            XCTAssertEqual(WidgetCenterReloadSpy.reloadCallCount, 1)
            XCTAssertEqual(WidgetCenterReloadSpy.recordedKinds, [Constant.Widget.Kind.alarmsUpNext])
        }
        else {
            wait(for: [buildExpectation, persistExpectation], timeout: TestConstant.queueProcessingTimeout)
            waitForQueueProcessingFallback()
        }

        XCTAssertEqual(builder.buildSnapshotCallCount, 1)
        let capturedDogManager = try XCTUnwrap(builder.capturedDogManagers.first ?? nil)
        XCTAssertTrue(capturedDogManager === dogManager)
        XCTAssertEqual(builder.capturedReferenceDates, [TestConstant.referenceDate])

        XCTAssertEqual(userDefaults.setCallCount, 1)
        let storedSnapshot = try decodeSnapshot(from: userDefaults)
        XCTAssertEqual(storedSnapshot, updatedSnapshot)
    }

    func testSynchronizeDoesNotPersistWhenSnapshotMatchesCache() throws {
        let cachedSnapshot = makeSnapshot(generatedAt: TestConstant.referenceDate, reminders: [])
        let encodedSnapshot = try SnapshotStore<AlarmsUpNextWidgetSnapshot>.defaultEncoder().encode(cachedSnapshot)
        let userDefaults = UserDefaultsSpy(initialData: [TestConstant.storageKey: encodedSnapshot])
        let snapshotStore = SnapshotStore<AlarmsUpNextWidgetSnapshot>(
            userDefaults: userDefaults,
            storageKey: TestConstant.storageKey
        )
        let builder = SnapshotBuilderSpy(snapshotToReturn: cachedSnapshot)
        let buildExpectation = expectation(description: "Build invoked")
        builder.onBuild = { buildExpectation.fulfill() }

        var reloadExpectation: XCTestExpectation?
        WidgetCenterReloadSpy.reset()
        if WidgetCenterReloadSpy.install() {
            let expectation = expectation(description: "Reload should not occur")
            expectation.isInverted = true
            WidgetCenterReloadSpy.reset {
                expectation.fulfill()
            }
            reloadExpectation = expectation
        }

        let manager = AlarmsUpNextWidgetManager(
            snapshotStore: snapshotStore,
            dateProvider: { TestConstant.referenceDate },
            snapshotBuilder: builder
        )

        manager.synchronize(dogManager: nil)

        if let reloadExpectation {
            wait(for: [buildExpectation, reloadExpectation], timeout: TestConstant.queueProcessingTimeout)
            XCTAssertEqual(WidgetCenterReloadSpy.reloadCallCount, 0)
        }
        else {
            wait(for: [buildExpectation], timeout: TestConstant.queueProcessingTimeout)
            waitForQueueProcessingFallback()
        }

        XCTAssertEqual(builder.buildSnapshotCallCount, 1)
        XCTAssertEqual(userDefaults.setCallCount, 0)
    }

    func testSynchronizeDoesNotReloadWidgetWhenSnapshotUnchanged() {
        let cachedSnapshot = makeSnapshot(generatedAt: TestConstant.referenceDate, reminders: [])
        let encodedSnapshot = try! SnapshotStore<AlarmsUpNextWidgetSnapshot>.defaultEncoder().encode(cachedSnapshot)
        let userDefaults = UserDefaultsSpy(initialData: [TestConstant.storageKey: encodedSnapshot])
        let snapshotStore = SnapshotStore<AlarmsUpNextWidgetSnapshot>(
            userDefaults: userDefaults,
            storageKey: TestConstant.storageKey
        )
        let builder = SnapshotBuilderSpy(snapshotToReturn: cachedSnapshot)
        let buildExpectation = expectation(description: "Build invoked")
        builder.onBuild = { buildExpectation.fulfill() }

        var reloadExpectation: XCTestExpectation?
        WidgetCenterReloadSpy.reset()
        if WidgetCenterReloadSpy.install() {
            let expectation = expectation(description: "Reload should not fire")
            expectation.isInverted = true
            WidgetCenterReloadSpy.reset {
                expectation.fulfill()
            }
            reloadExpectation = expectation
        }

        let manager = AlarmsUpNextWidgetManager(
            snapshotStore: snapshotStore,
            dateProvider: { TestConstant.referenceDate },
            snapshotBuilder: builder
        )

        manager.synchronize(dogManager: nil)

        if let reloadExpectation {
            wait(for: [buildExpectation, reloadExpectation], timeout: TestConstant.queueProcessingTimeout)
            XCTAssertEqual(WidgetCenterReloadSpy.reloadCallCount, 0)
        }
        else {
            wait(for: [buildExpectation], timeout: TestConstant.queueProcessingTimeout)
            waitForQueueProcessingFallback()
        }

        XCTAssertEqual(userDefaults.setCallCount, 0)
    }

    func testSynchronizeCachesSnapshotWhenPersistenceUnavailable() {
        let referenceDate = TestConstant.referenceDate
        let expectedSnapshot = makeSnapshot(generatedAt: referenceDate, familyHasMultipleDogs: true)
        let builder = SnapshotBuilderSpy(snapshotToReturn: expectedSnapshot)
        let snapshotStore = SnapshotStore<AlarmsUpNextWidgetSnapshot>(
            userDefaults: nil,
            storageKey: TestConstant.storageKey
        )
        let manager = AlarmsUpNextWidgetManager(
            snapshotStore: snapshotStore,
            dateProvider: { referenceDate },
            snapshotBuilder: builder
        )

        var reloadExpectation: XCTestExpectation?
        WidgetCenterReloadSpy.reset()
        if WidgetCenterReloadSpy.install() {
            let expectation = expectation(description: "Reload invoked")
            WidgetCenterReloadSpy.reset {
                expectation.fulfill()
            }
            reloadExpectation = expectation
        }


        manager.synchronize(dogManager: nil)

        if let reloadExpectation {
            wait(for: [reloadExpectation], timeout: TestConstant.queueProcessingTimeout)
            XCTAssertEqual(WidgetCenterReloadSpy.reloadCallCount, 1)
            XCTAssertEqual(WidgetCenterReloadSpy.recordedKinds, [Constant.Widget.Kind.alarmsUpNext])
        }
        else {
            waitForQueueProcessingFallback()
        }

        XCTAssertEqual(builder.buildSnapshotCallCount, 1)
        XCTAssertEqual(cachedSnapshot(from: manager), expectedSnapshot)
    }

    func testSynchronizeRetriesAfterEncodingFailure() {
        let referenceDate = TestConstant.referenceDate
        let expectedSnapshot = makeSnapshot(generatedAt: referenceDate, reminders: [])
        let userDefaults = UserDefaultsSpy()
        let encoder = FailingThenSucceedingEncoder(failures: 1)
        let snapshotStore = SnapshotStore<AlarmsUpNextWidgetSnapshot>(
            userDefaults: userDefaults,
            storageKey: TestConstant.storageKey,
            encoder: encoder
        )
        let builder = SnapshotBuilderSpy(snapshotToReturn: expectedSnapshot)
        let persistExpectation = expectation(description: "Snapshot persisted after retry")
        userDefaults.onSet = { persistExpectation.fulfill() }
        let manager = AlarmsUpNextWidgetManager(
            snapshotStore: snapshotStore,
            dateProvider: { referenceDate },
            snapshotBuilder: builder
        )

        var firstReloadExpectation: XCTestExpectation?
        var secondReloadExpectation: XCTestExpectation?
        WidgetCenterReloadSpy.reset()
        if WidgetCenterReloadSpy.install() {
            let first = expectation(description: "First reload invoked")
            let second = expectation(description: "Second reload invoked")
            var reloadInvocation = 0
            WidgetCenterReloadSpy.reset {
                reloadInvocation += 1
                if reloadInvocation == 1 {
                    first.fulfill()
                }
                else if reloadInvocation == 2 {
                    second.fulfill()
                }
            }
            firstReloadExpectation = first
            secondReloadExpectation = second
        }

        manager.synchronize(dogManager: nil)

        if let firstReloadExpectation {
            wait(for: [firstReloadExpectation], timeout: TestConstant.queueProcessingTimeout)
        }
        else {
            waitForQueueProcessingFallback()
        }

        XCTAssertEqual(builder.buildSnapshotCallCount, 1)
        XCTAssertNil(cachedSnapshot(from: manager))
        XCTAssertEqual(userDefaults.setCallCount, 0)

        manager.synchronize(dogManager: nil)

        if let secondReloadExpectation {
            wait(for: [secondReloadExpectation, persistExpectation], timeout: TestConstant.queueProcessingTimeout)
            XCTAssertEqual(WidgetCenterReloadSpy.reloadCallCount, 2)
            XCTAssertEqual(
                WidgetCenterReloadSpy.recordedKinds,
                [Constant.Widget.Kind.alarmsUpNext, Constant.Widget.Kind.alarmsUpNext]
            )
        }
        else {
            wait(for: [persistExpectation], timeout: TestConstant.queueProcessingTimeout)
            waitForQueueProcessingFallback()
        }

        XCTAssertEqual(builder.buildSnapshotCallCount, 2)
        XCTAssertEqual(userDefaults.setCallCount, 1)
        XCTAssertEqual(cachedSnapshot(from: manager), expectedSnapshot)
    }

    func testBuildSnapshotWithoutDogManagerProducesEmptySnapshot() {
        let builder = AlarmsUpNextSnapshotBuilder()
        let snapshot = builder.buildSnapshot(dogManager: nil, referenceDate: TestConstant.referenceDate)

        XCTAssertEqual(snapshot.generatedAt, TestConstant.referenceDate)
        XCTAssertFalse(snapshot.familyHasMultipleDogs)
        XCTAssertTrue(snapshot.reminders.isEmpty)
    }

    func testBuildSnapshotSortsTrimsAndFlagsFamilies() {
        let builder = AlarmsUpNextSnapshotBuilder()
        let reminders = makeSequentialReminders(
            count: Hound.Constant.Widget.maximumPersistedAlarmCount + 2,
            referenceDate: TestConstant.trimmingReferenceDate
        )

        let dogOne = makeDog(name: "Ginger", reminders: Array(reminders.prefix(9)))
        let dogTwo = makeDog(name: "Bailey", reminders: Array(reminders.dropFirst(9)))

        let dogManager = makeDogManager(with: [dogOne, dogTwo])
        let snapshot = builder.buildSnapshot(dogManager: dogManager, referenceDate: TestConstant.trimmingReferenceDate)

        XCTAssertEqual(snapshot.generatedAt, TestConstant.trimmingReferenceDate)
        XCTAssertTrue(snapshot.familyHasMultipleDogs)
        XCTAssertEqual(snapshot.reminders.count, Hound.Constant.Widget.maximumPersistedAlarmCount)

        let executionDates = snapshot.reminders.map { $0.executionDate }
        XCTAssertEqual(
            executionDates,
            allExecutionDates(from: dogManager, referenceDate: TestConstant.trimmingReferenceDate)
        )

        let reminderLookup = dogManager.dogs.reduce(into: [UUID: Reminder]()) { storage, dog in
            for reminder in dog.reminderManager.dogReminders {
                storage[reminder.reminderUUID] = reminder
            }
        }
        let expectedSnoozedUUIDs: Set<UUID> = Set(
            snapshot.reminders.compactMap { reminder -> UUID? in
                guard reminderLookup[reminder.reminderUUID]?.snoozeComponents.isSnoozing == true else { return nil }
                return reminder.reminderUUID
            }
        )
        let snapshotSnoozedUUIDs: Set<UUID> = Set(snapshot.reminders.filter { $0.isSnoozing }.map { $0.reminderUUID })
        XCTAssertEqual(snapshotSnoozedUUIDs, expectedSnoozedUUIDs)
    }

    func testBuildSnapshotDeduplicatesReminders() {
        let builder = AlarmsUpNextSnapshotBuilder()
        let duplicateUUID = UUID()

        let snoozedReminder = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.duplicateReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: TestConstant.duplicateReferenceDate.addingTimeInterval(TestConstant.oneMinute),
            uuid: UUID(),
            actionTypeId: Reminder.Default.pottyActionTypeId,
            snoozeInterval: TestConstant.fifteenMinutes
        )

        let firstDuplicate = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.duplicateReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: TestConstant.duplicateReferenceDate.addingTimeInterval(TestConstant.threeMinutes),
            uuid: duplicateUUID,
            actionTypeId: Reminder.Default.pottyActionTypeId
        )

        let secondDuplicate = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.duplicateReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: TestConstant.duplicateReferenceDate.addingTimeInterval(TestConstant.fourMinutes),
            uuid: duplicateUUID,
            actionTypeId: Reminder.Default.pottyActionTypeId
        )

        let snoozedDog = makeDog(name: "Bravo", reminders: [snoozedReminder])
        let laterDog = makeDog(name: "Atlas", reminders: [secondDuplicate])
        let earlierDog = makeDog(name: "Zelda", reminders: [firstDuplicate])
        let dogManager = makeDogManager(with: [snoozedDog, laterDog, earlierDog])

        let snapshot = builder.buildSnapshot(dogManager: dogManager, referenceDate: TestConstant.duplicateReferenceDate)

        XCTAssertEqual(snapshot.reminders.count, 2)
        XCTAssertTrue(snapshot.familyHasMultipleDogs)

        let duplicateOccurrences = snapshot.reminders.filter { $0.reminderUUID == duplicateUUID }
        XCTAssertEqual(duplicateOccurrences.count, 1)
        XCTAssertNoThrow(try {
            let duplicateSnapshot = try XCTUnwrap(duplicateOccurrences.first)
            XCTAssertEqual(duplicateSnapshot.executionDate, firstDuplicate.reminderExecutionDate)
            XCTAssertEqual(duplicateSnapshot.dogName, earlierDog.dogName)
        }())

        let snoozedSnapshot = snapshot.reminders.first { $0.reminderUUID == snoozedReminder.reminderUUID }
        XCTAssertEqual(snoozedSnapshot?.isSnoozing, true)
    }

    func testBuildSnapshotPrefersEarliestDuplicateEncounteredLater() {
        let builder = AlarmsUpNextSnapshotBuilder()
        let duplicateUUID = UUID()

        let later = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.duplicateReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: TestConstant.duplicateReferenceDate.addingTimeInterval(TestConstant.tenMinutes),
            uuid: duplicateUUID,
            actionTypeId: Reminder.Default.pottyActionTypeId
        )

        let earlier = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.duplicateReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: TestConstant.duplicateReferenceDate.addingTimeInterval(TestConstant.oneMinute),
            uuid: duplicateUUID,
            actionTypeId: Reminder.Default.pottyActionTypeId
        )

        let snoozed = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.duplicateReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: TestConstant.duplicateReferenceDate.addingTimeInterval(TestConstant.fifteenMinutes),
            uuid: duplicateUUID,
            actionTypeId: Reminder.Default.pottyActionTypeId,
            snoozeInterval: TestConstant.fiveMinutes
        )

        let laterDog = makeDog(name: "Alpha", reminders: [later])
        let snoozedDog = makeDog(name: "Bravo", reminders: [snoozed])
        let earlierDog = makeDog(name: "Zulu", reminders: [earlier])
        let dogManager = makeDogManager(with: [laterDog, snoozedDog, earlierDog])

        let snapshot = builder.buildSnapshot(dogManager: dogManager, referenceDate: TestConstant.duplicateReferenceDate)

        XCTAssertEqual(snapshot.reminders.count, 1)
        XCTAssertNoThrow(try {
            let reminder = try XCTUnwrap(snapshot.reminders.first)
            XCTAssertEqual(reminder.reminderUUID, duplicateUUID)
            XCTAssertEqual(reminder.executionDate, earlier.reminderExecutionDate)
            XCTAssertFalse(reminder.isSnoozing)
            XCTAssertEqual(reminder.dogName, earlierDog.dogName)
        }())
    }

    func testBuildSnapshotPreservesSnoozingWhenExecutionMatches() {
        let builder = AlarmsUpNextSnapshotBuilder()
        let duplicateUUID = UUID()

        let executionDate = TestConstant.duplicateReferenceDate.addingTimeInterval(TestConstant.fiveMinutes)

        let base = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.duplicateReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: executionDate,
            uuid: duplicateUUID,
            actionTypeId: Reminder.Default.pottyActionTypeId
        )

        let snoozed = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.duplicateReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: executionDate,
            uuid: duplicateUUID,
            actionTypeId: Reminder.Default.pottyActionTypeId,
            snoozeInterval: TestConstant.fiveMinutes
        )

        let baseDog = makeDog(name: "Alpha", reminders: [base])
        let snoozedDog = makeDog(name: "Zulu", reminders: [snoozed])
        let dogManager = makeDogManager(with: [baseDog, snoozedDog])

        let snapshot = builder.buildSnapshot(dogManager: dogManager, referenceDate: TestConstant.duplicateReferenceDate)

        XCTAssertEqual(snapshot.reminders.count, 1)
        XCTAssertNoThrow({
            let reminder = try XCTUnwrap(snapshot.reminders.first)
            XCTAssertEqual(reminder.reminderUUID, duplicateUUID)
            XCTAssertEqual(reminder.executionDate, executionDate)
            XCTAssertEqual(reminder.isSnoozing, true)
        })
    }

    func testBuildSnapshotFiltersDisabledAndPastReminders() throws {
        let builder = AlarmsUpNextSnapshotBuilder()
        let enabledUUID = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        let disabledReminder = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.filteringReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: TestConstant.filteringReferenceDate.addingTimeInterval(TestConstant.oneHour),
            uuid: UUID(uuidString: "11111111-2222-3333-4444-555555555555"),
            isEnabled: false,
            actionTypeId: Reminder.Default.pottyActionTypeId
        )
        let pastReminder = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.filteringReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: TestConstant.filteringReferenceDate.addingTimeInterval(-TestConstant.oneMinute),
            uuid: UUID(uuidString: "66666666-7777-8888-9999-AAAAAAAAAAAA"),
            actionTypeId: Reminder.Default.pottyActionTypeId
        )
        let enabledReminder = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.filteringReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: TestConstant.filteringReferenceDate.addingTimeInterval(TestConstant.oneHour),
            uuid: enabledUUID,
            actionTypeId: Reminder.Default.pottyActionTypeId
        )

        let dog = makeDog(name: "Harper", reminders: [disabledReminder, pastReminder, enabledReminder])
        let dogManager = makeDogManager(with: [dog])

        let snapshot = builder.buildSnapshot(dogManager: dogManager, referenceDate: TestConstant.filteringReferenceDate)

        XCTAssertEqual(snapshot.reminders.count, 1)
        let reminder = try XCTUnwrap(snapshot.reminders.first)
        XCTAssertEqual(reminder.reminderUUID, enabledUUID)
        XCTAssertEqual(reminder.executionDate, TestConstant.filteringReferenceDate.addingTimeInterval(TestConstant.oneHour))
    }

    func testBuildSnapshotOrdersRemindersByDogNameWhenExecutionMatches() {
        let builder = AlarmsUpNextSnapshotBuilder()
        let executionDate = TestConstant.tieReferenceDate.addingTimeInterval(TestConstant.oneHour)

        let bravoReminder = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.tieReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: executionDate,
            uuid: UUID(uuidString: "22222222-3333-4444-5555-666666666666"),
            actionTypeId: Reminder.Default.pottyActionTypeId
        )
        let alphaReminder = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.tieReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: executionDate,
            uuid: UUID(uuidString: "77777777-8888-9999-AAAA-BBBBBBBBBBBB"),
            actionTypeId: Reminder.Default.pottyActionTypeId
        )

        let bravo = makeDog(name: "Bravo", reminders: [bravoReminder])
        let alpha = makeDog(name: "Alpha", reminders: [alphaReminder])
        let dogManager = makeDogManager(with: [bravo, alpha])

        let snapshot = builder.buildSnapshot(dogManager: dogManager, referenceDate: TestConstant.tieReferenceDate)

        XCTAssertEqual(snapshot.reminders.map { $0.dogName }, ["Alpha", "Bravo"])
    }

    func testBuildSnapshotOrdersRemindersByActionNameWhenExecutionAndDogMatch() {
        let builder = AlarmsUpNextSnapshotBuilder()
        let executionDate = TestConstant.tieReferenceDate.addingTimeInterval(TestConstant.oneHour)
        let dogName = "Indie"

        let walkReminder = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.tieReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: executionDate,
            uuid: UUID(uuidString: "BBBBBBBB-CCCC-DDDD-EEEE-FFFFFFFFFFFF"),
            actionTypeId: TestConstant.walkActionTypeId
        )
        let feedReminder = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.tieReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: executionDate,
            uuid: UUID(uuidString: "CCCCCCCC-DDDD-EEEE-FFFF-000000000000"),
            actionTypeId: TestConstant.feedActionTypeId
        )

        let dog = makeDog(name: dogName, reminders: [walkReminder, feedReminder])
        let dogManager = makeDogManager(with: [dog])

        let snapshot = builder.buildSnapshot(dogManager: dogManager, referenceDate: TestConstant.tieReferenceDate)

        XCTAssertEqual(snapshot.reminders.map { $0.actionName }, ["Feed", "Walk"])
    }

    func testBuildSnapshotOrdersRemindersByUUIDWhenExecutionDogAndActionMatch() {
        let builder = AlarmsUpNextSnapshotBuilder()
        let executionDate = TestConstant.tieReferenceDate.addingTimeInterval(TestConstant.oneHour)
        let firstUUID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        let secondUUID = UUID(uuidString: "FFFFFFFF-FFFF-FFFF-FFFF-FFFFFFFFFFFF")!

        let laterUUIDReminder = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.tieReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: executionDate,
            uuid: secondUUID,
            actionTypeId: Reminder.Default.pottyActionTypeId
        )
        let earlierUUIDReminder = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.tieReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: executionDate,
            uuid: firstUUID,
            actionTypeId: Reminder.Default.pottyActionTypeId
        )

        let dog = makeDog(name: "Zelda", reminders: [laterUUIDReminder, earlierUUIDReminder])
        let dogManager = makeDogManager(with: [dog])

        let snapshot = builder.buildSnapshot(dogManager: dogManager, referenceDate: TestConstant.tieReferenceDate)

        XCTAssertEqual(snapshot.reminders.map { $0.reminderUUID }, [firstUUID, secondUUID])
    }
}

// MARK: - Helpers

private extension AlarmsUpNextWidgetManagerTests {
    func allExecutionDates(from dogManager: DogManager, referenceDate: Date) -> [Date] {
        let executionDates = dogManager.dogs
            .flatMap { $0.reminderManager.dogReminders }
            .compactMap { reminder -> Date? in
                guard let executionDate = reminder.reminderExecutionDate else { return nil }
                guard executionDate >= referenceDate else { return nil }
                return executionDate
            }
            .sorted()
        return Array(executionDates.prefix(Hound.Constant.Widget.maximumPersistedAlarmCount))
    }

    func makeSequentialReminders(count: Int, referenceDate: Date) -> [Reminder] {
        return (0..<count).map { index in
            TestHelper.Reminder.makeOneTime(
                basis: referenceDate,
                timeZone: TestHelper.Time.Zone.utc,
                fireDate: referenceDate.addingTimeInterval(TimeInterval(index + 1) * TestConstant.sequentialReminderSpacing),
                uuid: UUID(),
                actionTypeId: Reminder.Default.pottyActionTypeId,
                snoozeInterval: index.isMultiple(of: 5) ? TestConstant.tenMinutes : nil
            )
        }
    }

    func makeDog(name: String, reminders: [Reminder]) -> Dog {
        let manager = DogReminderManager(reminders: reminders)
        let dog = Dog(reminderManager: manager)
        _ = dog.changeDogName(dogName: name)
        return dog
    }

    func makeDogManager(with dogs: [Dog]) -> DogManager {
        let manager = DogManager()
        dogs.forEach { manager.addDog(dog: $0) }
        return manager
    }

    func makeSnapshot(
        generatedAt: Date = TestConstant.referenceDate,
        familyHasMultipleDogs: Bool = false,
        reminders: [AlarmsUpNextWidgetSnapshot.Reminder] = []
    ) -> AlarmsUpNextWidgetSnapshot {
        return AlarmsUpNextWidgetSnapshot(
            generatedAt: generatedAt,
            familyHasMultipleDogs: familyHasMultipleDogs,
            reminders: reminders
        )
    }

    func decodeSnapshot(from userDefaults: UserDefaultsSpy) throws -> AlarmsUpNextWidgetSnapshot {
        let data = try XCTUnwrap(userDefaults.data(forKey: TestConstant.storageKey))
        return try SnapshotStore<AlarmsUpNextWidgetSnapshot>.defaultDecoder().decode(
            AlarmsUpNextWidgetSnapshot.self,
            from: data
        )
    }

    func cachedSnapshot(from manager: AlarmsUpNextWidgetManager) -> AlarmsUpNextWidgetSnapshot? {
        let mirror = Mirror(reflecting: manager)
        guard let child = mirror.children.first(where: { $0.label == "cachedSnapshot" }) else {
            XCTFail("cachedSnapshot mirror lookup failed")
            return nil
        }
        guard let snapshot = child.value as? AlarmsUpNextWidgetSnapshot? else {
            XCTFail("cachedSnapshot mirror cast failed")
            return nil
        }
        return snapshot
    }

    func waitForQueueProcessingFallback() {
        let expectation = expectation(description: "Queue processed fallback")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: TestConstant.queueProcessingTimeout)
    }
}

// MARK: - Test Doubles

private final class SnapshotBuilderSpy: AlarmsUpNextSnapshotBuilding {
    var onBuild: (() -> Void)?
    private(set) var buildSnapshotCallCount = 0
    private(set) var capturedDogManagers: [DogManager?] = []
    private(set) var capturedReferenceDates: [Date] = []
    var snapshotToReturn: AlarmsUpNextWidgetSnapshot

    init(snapshotToReturn: AlarmsUpNextWidgetSnapshot) {
        self.snapshotToReturn = snapshotToReturn
    }

    func buildSnapshot(dogManager: DogManager?, referenceDate: Date) -> AlarmsUpNextWidgetSnapshot {
        buildSnapshotCallCount += 1
        capturedDogManagers.append(dogManager)
        capturedReferenceDates.append(referenceDate)
        onBuild?()
        return snapshotToReturn
    }
}

private final class UserDefaultsSpy: UserDefaults {
    private var storage: [String: Data]
    private(set) var setCallCount = 0
    var onSet: (() -> Void)?

    init(initialData: [String: Data] = [:]) {
        storage = initialData
        super.init(suiteName: "com.hound.tests.userdefaults-spy-\(UUID().uuidString)")!
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func data(forKey defaultName: String) -> Data? {
        return storage[defaultName]
    }

    override func set(_ value: Any?, forKey defaultName: String) {
        setCallCount += 1
        if let data = value as? Data {
            storage[defaultName] = data
        }
        else {
            storage.removeValue(forKey: defaultName)
        }
        onSet?()
    }
}

private final class FailingThenSucceedingEncoder: JSONEncoder {
    private var remainingFailures: Int

    init(failures: Int) {
        remainingFailures = failures
        super.init()
        dateEncodingStrategy = .iso8601
    }

    override func encode<T>(_ value: T) throws -> Data where T: Encodable {
        if remainingFailures > 0 {
            remainingFailures -= 1
            throw NSError(domain: "com.hound.tests.encoder", code: 1)
        }
        return try super.encode(value)
    }
}

extension FailingThenSucceedingEncoder: @unchecked Sendable {}

private enum WidgetCenterReloadSpy {
    private static var isInstalled = false
    private static let originalSelector = NSSelectorFromString("reloadTimelinesOfKind:")
    private static let swizzledSelector = #selector(WidgetCenter.hound_swizzled_reloadTimelines(ofKind:))

    static var reloadCallCount = 0
    static var recordedKinds: [String] = []
    static var onReload: (() -> Void)?

    @discardableResult
    static func install() -> Bool {
        if isInstalled { return true }
        guard swapImplementations() else { return false }
        isInstalled = true
        return true
    }

    static func uninstall() {
        guard isInstalled else { return }
        _ = swapImplementations()
        isInstalled = false
    }

    static func reset(onReload: (() -> Void)? = nil) {
        reloadCallCount = 0
        recordedKinds = []
        self.onReload = onReload
    }

    @discardableResult
    private static func swapImplementations() -> Bool {
        guard let originalMethod = class_getInstanceMethod(WidgetCenter.self, originalSelector),
              let swizzledMethod = class_getInstanceMethod(WidgetCenter.self, swizzledSelector) else {
            return false
        }
        method_exchangeImplementations(originalMethod, swizzledMethod)
        return true
    }
}

private extension WidgetCenter {
    @objc func hound_swizzled_reloadTimelines(ofKind kind: String) {
        WidgetCenterReloadSpy.reloadCallCount += 1
        WidgetCenterReloadSpy.recordedKinds.append(kind)
        WidgetCenterReloadSpy.onReload?()
        hound_swizzled_reloadTimelines(ofKind: kind)
    }
}
