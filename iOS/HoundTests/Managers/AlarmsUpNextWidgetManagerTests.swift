//
//  AlarmsUpNextWidgetManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 10/5/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation
@testable import Hound
import XCTest

final class AlarmsUpNextWidgetManagerTests: XCTestCase {
    private enum TestConstant {
        static let referenceDate = TestHelper.Time.Date.iso8601("2024-06-01T12:00:00Z")
        static let trimmingReferenceDate = TestHelper.Time.Date.iso8601("2024-07-01T09:00:00Z")
        static let duplicateReferenceDate = TestHelper.Time.Date.iso8601("2024-08-01T08:30:00Z")
    }

    private var originalGlobalTypes: GlobalTypes?

    override func setUp() {
        super.setUp()
        originalGlobalTypes = GlobalTypes.shared
        GlobalTypes.shared = GlobalTypes.defaultGlobalTypes()
    }

    override func tearDown() {
        GlobalTypes.shared = originalGlobalTypes
        originalGlobalTypes = nil
        super.tearDown()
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

        let trimmedReminders = reminders
            .sorted { lhs, rhs in
                guard let lhsDate = lhs.reminderExecutionDate, let rhsDate = rhs.reminderExecutionDate else { return false }
                return lhsDate < rhsDate
            }
            .prefix(Hound.Constant.Widget.maximumPersistedAlarmCount)

        XCTAssertEqual(snapshot.reminders.map { $0.reminderUUID }, trimmedReminders.map { $0.reminderUUID })

        let expectedSnoozedUUIDs: Set<UUID> = Set(
            trimmedReminders
                .compactMap { reminder -> UUID? in
                    guard reminder.snoozeComponents.isSnoozing else { return nil }
                    return reminder.reminderUUID
                }
        )
        let snapshotSnoozedUUIDs: Set<UUID> = Set(snapshot.reminders.filter { $0.isSnoozing }.map { $0.reminderUUID })
        XCTAssertTrue(expectedSnoozedUUIDs.isSubset(of: snapshotSnoozedUUIDs))
    }

    func testBuildSnapshotDeduplicatesReminders() {
        let builder = AlarmsUpNextSnapshotBuilder()
        let duplicateUUID = UUID()

        let snoozedReminder = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.duplicateReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: TestConstant.duplicateReferenceDate.addingTimeInterval(60.0),
            uuid: UUID(),
            actionTypeId: Reminder.Default.pottyActionTypeId,
            snoozeInterval: 900.0
        )

        let firstDuplicate = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.duplicateReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: TestConstant.duplicateReferenceDate.addingTimeInterval(180.0),
            uuid: duplicateUUID,
            actionTypeId: Reminder.Default.pottyActionTypeId
        )

        let secondDuplicate = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.duplicateReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: TestConstant.duplicateReferenceDate.addingTimeInterval(240.0),
            uuid: duplicateUUID,
            actionTypeId: Reminder.Default.pottyActionTypeId
        )

        let dog = makeDog(name: "Zelda", reminders: [snoozedReminder, firstDuplicate, secondDuplicate])
        let dogManager = makeDogManager(with: [dog])

        let snapshot = builder.buildSnapshot(dogManager: dogManager, referenceDate: TestConstant.duplicateReferenceDate)

        XCTAssertEqual(snapshot.reminders.count, 2)
        XCTAssertFalse(snapshot.familyHasMultipleDogs)

        let duplicateOccurrences = snapshot.reminders.filter { $0.reminderUUID == duplicateUUID }
        XCTAssertEqual(duplicateOccurrences.count, 1)
        XCTAssertEqual(duplicateOccurrences.first?.executionDate, firstDuplicate.reminderExecutionDate)

        let snoozedSnapshot = snapshot.reminders.first { $0.reminderUUID == snoozedReminder.reminderUUID }
        XCTAssertEqual(snoozedSnapshot?.isSnoozing, true)
    }

    func testBuildSnapshotPrefersEarliestDuplicateEncounteredLater() {
        let builder = AlarmsUpNextSnapshotBuilder()
        let duplicateUUID = UUID()

        let later = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.duplicateReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: TestConstant.duplicateReferenceDate.addingTimeInterval(600.0),
            uuid: duplicateUUID,
            actionTypeId: Reminder.Default.pottyActionTypeId
        )

        let earlier = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.duplicateReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: TestConstant.duplicateReferenceDate.addingTimeInterval(60.0),
            uuid: duplicateUUID,
            actionTypeId: Reminder.Default.pottyActionTypeId
        )

        let snoozed = TestHelper.Reminder.makeOneTime(
            basis: TestConstant.duplicateReferenceDate,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: TestConstant.duplicateReferenceDate.addingTimeInterval(900.0),
            uuid: duplicateUUID,
            actionTypeId: Reminder.Default.pottyActionTypeId,
            snoozeInterval: 300.0
        )

        let dog = makeDog(name: "Indie", reminders: [later, earlier, snoozed])
        let dogManager = makeDogManager(with: [dog])

        let snapshot = builder.buildSnapshot(dogManager: dogManager, referenceDate: TestConstant.duplicateReferenceDate)

        XCTAssertEqual(snapshot.reminders.count, 1)
        let reminder = snapshot.reminders.first
        XCTAssertEqual(reminder?.reminderUUID, duplicateUUID)
        XCTAssertEqual(reminder?.executionDate, earlier.reminderExecutionDate)
        XCTAssertEqual(reminder?.isSnoozing, false)
    }

    func testBuildSnapshotPreservesSnoozingWhenExecutionMatches() {
        let builder = AlarmsUpNextSnapshotBuilder()
        let duplicateUUID = UUID()

        let executionDate = TestConstant.duplicateReferenceDate.addingTimeInterval(300.0)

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
            snoozeInterval: 300.0
        )

        let dog = makeDog(name: "Indie", reminders: [base, snoozed])
        let dogManager = makeDogManager(with: [dog])

        let snapshot = builder.buildSnapshot(dogManager: dogManager, referenceDate: TestConstant.duplicateReferenceDate)

        XCTAssertEqual(snapshot.reminders.count, 1)
        let reminder = snapshot.reminders.first
        XCTAssertEqual(reminder?.reminderUUID, duplicateUUID)
        XCTAssertEqual(reminder?.executionDate, executionDate)
        XCTAssertEqual(reminder?.isSnoozing, true)
    }
}

// MARK: - Helpers

private extension AlarmsUpNextWidgetManagerTests {
    func makeSequentialReminders(count: Int, referenceDate: Date) -> [Reminder] {
        return (0..<count).map { index in
            TestHelper.Reminder.makeOneTime(
                basis: referenceDate,
                timeZone: TestHelper.Time.Zone.utc,
                fireDate: referenceDate.addingTimeInterval(TimeInterval((index + 1) * 90)),
                uuid: UUID(),
                actionTypeId: Reminder.Default.pottyActionTypeId,
                snoozeInterval: index.isMultiple(of: 5) ? 600.0 : nil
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
}
