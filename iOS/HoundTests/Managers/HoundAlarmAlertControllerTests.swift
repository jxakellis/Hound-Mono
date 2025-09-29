//
//  HoundAlarmAlertControllerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/28/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation
@testable import Hound
import UIKit
import XCTest

final class HoundAlarmAlertControllerTests: XCTestCase {
    private enum Constant {
        static let absorbBasis = TestHelper.Time.Date.iso8601("2024-01-01T12:00:00Z")
        static let nestedBasis = TestHelper.Time.Date.iso8601("2024-01-02T09:00:00Z")
        static let mismatchBasis = TestHelper.Time.Date.iso8601("2024-03-01T08:30:00Z")
        static let duplicateBasis = TestHelper.Time.Date.iso8601("2024-04-05T10:15:00Z")
        static let pottyTitle = "Potty"
        static let customAlertTitle = "Medicine"
        static let customActionTypeId = 11
        static let primaryCustomActionName = "Morning Medicine"
        static let secondaryCustomActionName = "Evening Medicine"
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

    func testAbsorbIncludesIncomingReminder() {
        let dogUUID = UUID()
        let basis = Constant.absorbBasis
        let reminderA = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID(),
            actionTypeId: Reminder.Default.pottyActionTypeId
        )
        let reminderB = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID(),
            actionTypeId: Reminder.Default.pottyActionTypeId
        )

        let primary = HoundAlarmAlertController(title: Constant.pottyTitle, message: nil, dogUUID: dogUUID, reminder: reminderA)
        let secondary = HoundAlarmAlertController(title: Constant.pottyTitle, message: nil, dogUUID: dogUUID, reminder: reminderB)

        XCTAssertTrue(primary.absorb(secondary))
        XCTAssertTrue(secondary.absorbedInto === primary)
        XCTAssertEqual(primary.absorbedReminders.count, 1)
        XCTAssertEqual(primary.absorbedReminders.first?.reminderUUID, reminderB.reminderUUID)
        XCTAssertFalse(primary.absorbedReminders.contains(where: { $0.reminderUUID == reminderA.reminderUUID }))
    }

    func testAbsorbTransfersNestedReminders() {
        let dogUUID = UUID()
        let basis = Constant.nestedBasis
        let reminderA = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID(),
            actionTypeId: Reminder.Default.pottyActionTypeId
        )
        let reminderB = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID(),
            actionTypeId: Reminder.Default.pottyActionTypeId
        )
        let reminderC = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID(),
            actionTypeId: Reminder.Default.pottyActionTypeId
        )

        let primary = HoundAlarmAlertController(title: Constant.pottyTitle, message: nil, dogUUID: dogUUID, reminder: reminderA)
        let firstMerge = HoundAlarmAlertController(title: Constant.pottyTitle, message: nil, dogUUID: dogUUID, reminder: reminderB)
        let nested = HoundAlarmAlertController(title: Constant.pottyTitle, message: nil, dogUUID: dogUUID, reminder: reminderC)

        XCTAssertTrue(firstMerge.absorb(nested))
        XCTAssertTrue(primary.absorb(firstMerge))

        let absorbedUUIDs = primary.absorbedReminders.map { $0.reminderUUID }
        XCTAssertTrue(absorbedUUIDs.contains(reminderB.reminderUUID))
        XCTAssertTrue(absorbedUUIDs.contains(reminderC.reminderUUID))
        XCTAssertEqual(primary.absorbedReminders.count, 2)
        XCTAssertTrue(firstMerge.absorbedInto === primary)
        XCTAssertTrue(nested.absorbedInto === firstMerge)
    }

    func testAbsorbRejectsMismatchedDog() {
        let primaryDogUUID = UUID()
        let otherDogUUID = UUID()
        let basis = Constant.absorbBasis
        let reminderA = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID(),
            actionTypeId: Reminder.Default.pottyActionTypeId
        )
        let reminderB = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID(),
            actionTypeId: Reminder.Default.pottyActionTypeId
        )

        let primary = HoundAlarmAlertController(title: Constant.pottyTitle, message: nil, dogUUID: primaryDogUUID, reminder: reminderA)
        let secondary = HoundAlarmAlertController(title: Constant.pottyTitle, message: nil, dogUUID: otherDogUUID, reminder: reminderB)

        XCTAssertFalse(primary.absorb(secondary))
        XCTAssertTrue(primary.absorbedReminders.isEmpty)
        XCTAssertNil(secondary.absorbedInto)
        XCTAssertTrue(secondary.absorbedReminders.isEmpty)
    }

    func testAbsorbRejectsMismatchedActionType() {
        let dogUUID = UUID()
        let basis = Constant.mismatchBasis
        let reminderA = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID(),
            actionTypeId: Reminder.Default.pottyActionTypeId
        )
        let reminderB = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID(),
            actionTypeId: Reminder.Default.reminderActionTypeId
        )

        let primary = HoundAlarmAlertController(title: Constant.pottyTitle, message: nil, dogUUID: dogUUID, reminder: reminderA)
        let secondary = HoundAlarmAlertController(title: Constant.pottyTitle, message: nil, dogUUID: dogUUID, reminder: reminderB)

        XCTAssertFalse(primary.absorb(secondary))
        XCTAssertTrue(primary.absorbedReminders.isEmpty)
        XCTAssertNil(secondary.absorbedInto)
    }

    func testAbsorbRejectsCustomActionNameMismatch() {
        let dogUUID = UUID()
        let basis = Constant.mismatchBasis
        let reminderA = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID(),
            actionTypeId: Constant.customActionTypeId,
            customActionName: Constant.primaryCustomActionName
        )
        let reminderB = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID(),
            actionTypeId: Constant.customActionTypeId,
            customActionName: Constant.secondaryCustomActionName
        )

        let primary = HoundAlarmAlertController(title: Constant.customAlertTitle, message: nil, dogUUID: dogUUID, reminder: reminderA)
        let secondary = HoundAlarmAlertController(title: Constant.customAlertTitle, message: nil, dogUUID: dogUUID, reminder: reminderB)

        XCTAssertFalse(primary.absorb(secondary))
        XCTAssertTrue(primary.absorbedReminders.isEmpty)
        XCTAssertNil(secondary.absorbedInto)
    }

    func testAbsorbRejectsPreviouslyMergedController() {
        let dogUUID = UUID()
        let basis = Constant.duplicateBasis
        let reminderA = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID(),
            actionTypeId: Reminder.Default.pottyActionTypeId
        )
        let reminderB = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID(),
            actionTypeId: Reminder.Default.pottyActionTypeId
        )

        let primary = HoundAlarmAlertController(title: Constant.pottyTitle, message: nil, dogUUID: dogUUID, reminder: reminderA)
        let secondary = HoundAlarmAlertController(title: Constant.pottyTitle, message: nil, dogUUID: dogUUID, reminder: reminderB)

        XCTAssertTrue(primary.absorb(secondary))
        let initialAbsorbedCount = primary.absorbedReminders.count
        XCTAssertEqual(initialAbsorbedCount, 1)

        XCTAssertFalse(primary.absorb(secondary))
        XCTAssertEqual(primary.absorbedReminders.count, initialAbsorbedCount)
        XCTAssertTrue(secondary.absorbedInto === primary)
    }

    func testAbsorbSkipsDuplicateReminderUUIDs() {
        let dogUUID = UUID()
        let basis = Constant.absorbBasis
        let reminderA = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID(),
            actionTypeId: Reminder.Default.pottyActionTypeId
        )
        let reminderB = TestHelper.Reminder.makeOneTime(
            basis: basis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: basis,
            uuid: UUID(),
            actionTypeId: Reminder.Default.pottyActionTypeId
        )

        let primary = HoundAlarmAlertController(title: Constant.pottyTitle, message: nil, dogUUID: dogUUID, reminder: reminderA)
        let secondary = HoundAlarmAlertController(title: Constant.pottyTitle, message: nil, dogUUID: dogUUID, reminder: reminderB)

        XCTAssertTrue(primary.absorb(secondary))
        XCTAssertEqual(primary.absorbedReminders.count, 1)

        let duplicateReminder = TestHelper.Reminder.makeOneTime(
            basis: Constant.duplicateBasis,
            timeZone: TestHelper.Time.Zone.utc,
            fireDate: Constant.duplicateBasis,
            uuid: reminderB.reminderUUID,
            actionTypeId: Reminder.Default.pottyActionTypeId
        )
        let duplicate = HoundAlarmAlertController(title: Constant.pottyTitle, message: nil, dogUUID: dogUUID, reminder: duplicateReminder)

        XCTAssertTrue(primary.absorb(duplicate))
        XCTAssertEqual(primary.absorbedReminders.count, 1)
        XCTAssertEqual(primary.absorbedReminders.filter { $0.reminderUUID == reminderB.reminderUUID }.count, 1)
        XCTAssertTrue(duplicate.absorbedInto === primary)
    }
}
