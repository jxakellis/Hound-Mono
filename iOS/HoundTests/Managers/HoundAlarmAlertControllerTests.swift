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
    func testAbsorbIncludesIncomingReminder() {
        let dogUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-01-01T12:00:00Z")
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

        let primary = HoundAlarmAlertController(title: "Potty", message: nil, dogUUID: dogUUID, reminder: reminderA)
        let secondary = HoundAlarmAlertController(title: "Potty", message: nil, dogUUID: dogUUID, reminder: reminderB)

        XCTAssertTrue(primary.absorb(secondary))
        XCTAssertTrue(secondary.absorbedInto === primary)
        XCTAssertEqual(primary.absorbedReminders.count, 1)
        XCTAssertEqual(primary.absorbedReminders.first?.reminderUUID, reminderB.reminderUUID)
        XCTAssertFalse(primary.absorbedReminders.contains(where: { $0.reminderUUID == reminderA.reminderUUID }))
    }

    func testAbsorbTransfersNestedReminders() {
        let dogUUID = UUID()
        let basis = TestHelper.Time.Date.iso8601("2024-01-02T09:00:00Z")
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

        let primary = HoundAlarmAlertController(title: "Potty", message: nil, dogUUID: dogUUID, reminder: reminderA)
        let firstMerge = HoundAlarmAlertController(title: "Potty", message: nil, dogUUID: dogUUID, reminder: reminderB)
        let nested = HoundAlarmAlertController(title: "Potty", message: nil, dogUUID: dogUUID, reminder: reminderC)

        XCTAssertTrue(firstMerge.absorb(nested))
        XCTAssertTrue(primary.absorb(firstMerge))

        let absorbedUUIDs = primary.absorbedReminders.map { $0.reminderUUID }
        XCTAssertTrue(absorbedUUIDs.contains(reminderB.reminderUUID))
        XCTAssertTrue(absorbedUUIDs.contains(reminderC.reminderUUID))
        XCTAssertEqual(primary.absorbedReminders.count, 2)
        XCTAssertTrue(firstMerge.absorbedInto === primary)
        XCTAssertTrue(nested.absorbedInto === firstMerge)
    }
}
