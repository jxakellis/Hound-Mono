//
//  HoundAlarmAlertController.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/23/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation
import UIKit

final class HoundAlarmAlertController: HoundAlertController {
    // MARK: - Properties

    private(set) var absorbedInto: HoundAlarmAlertController?

    let dogUUID: UUID
    let originalReminder: Reminder
    private(set) var absorbedReminders: [Reminder]

    // MARK: - Main

    init(title: String?, message: String?, dogUUID: UUID, reminder: Reminder) {
        self.dogUUID = dogUUID
        originalReminder = reminder
        absorbedReminders = []
        super.init(title: title, message: message)
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    // MARK: - Functions

    /// If the provided HoundAlarmAlertController contains matching data, incorporates that data into self and removes the data from the provided HoundAlarmAlertController. Returns true if successfully absorbed other view controller.
    func absorb(_ toAbsorb: HoundAlarmAlertController) -> Bool {
        // We don't want to absorb a HoundAlarmAlertController that has already been HoundAlarmAlertController
        guard toAbsorb.absorbedInto == nil else {
            return false
        }

        // we can only absorb if the dog/reminder match
        guard dogUUID == toAbsorb.dogUUID else {
            return false
        }
        guard originalReminder.reminderActionTypeId == toAbsorb.originalReminder.reminderActionTypeId else {
            return false
        }
        guard !originalReminder.reminderActionType.allowsCustom || (originalReminder.reminderCustomActionName == toAbsorb.originalReminder.reminderCustomActionName) else {
            return false
        }

        let remindersToAbsorb = [toAbsorb.originalReminder] + toAbsorb.absorbedReminders

        for reminder in remindersToAbsorb {
            let reminderAlreadyAbsorbed = absorbedReminders.contains { absorbedReminder in
                return absorbedReminder.reminderUUID == reminder.reminderUUID
            }

            if reminderAlreadyAbsorbed == false {
                absorbedReminders.append(reminder)
            }
        }
        toAbsorb.absorbedInto = self

        return true
    }
}
