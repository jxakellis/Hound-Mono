//
//  DogsAddDogVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 1/19/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol DogsAddDogVCDelegate: AnyObject {
    func didUpdateDogManager(sender: Sender, dogManager: DogManager)
}

final class DogsAddDogVC: HoundScrollViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate, DogsAddReminderVCDelegate, DogsAddTriggerVCDelegate, DogsAddDogRemindersViewDelegate, DogsAddDogTriggersViewDelegate, DogsAddDogContactViewDelegate, DogsAddDogContactTypeVCDelegate, DogsAddContactVCDelegate, DogsAddDogManagerViewDelegate {
    // MARK: - UIImagePickerControllerDelegate
    
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        if let dogIcon = DogIconManager.shared.processDogIcon(info: info) {
            managerView.setDogIcon(dogIcon)
        }
        
        picker.dismiss(animated: true)
    }
    
    // MARK: - UIGestureRecognizerDelegate
    
    override func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool {
        return true
    }
    
    // MARK: - DogsAddDogRemindersViewDelegate
    
    func shouldOpenAddReminderVC(reminder: Reminder?) {
        let vc = DogsAddReminderVC()
        /// DogsAddDogVC takes care of all server communication when, and if, the user decides to save their changes to the dog. Therefore, we don't provide a reminderToUpdateDogUUID to dogsAddReminderViewController, as otherwise it would contact and update the server.
        vc.setup(delegate: self, reminderToUpdateDogUUID: nil, reminderToUpdate: reminder)
        PresentationManager.enqueueViewController(vc)
    }
    
    // MARK: - DogsAddDogTriggersViewDelegate
    
    func shouldOpenAddTriggerVC(trigger: Trigger?) {
        let vc = DogsAddTriggerVC()
        /// DogsAddDogVC takes care of all server communication when, and if, the user decides to save their changes to the dog. Therefore, we don't provide a reminderToUpdateDogUUID to dogsAddReminderViewController, as otherwise it would contact and update the server.
        vc.setupWithoutServerPersistence(delegate: self, dog: dogToUpdate, triggerToUpdate: trigger)
        PresentationManager.enqueueViewController(vc)
    }
    
    // MARK: - DogsAddReminderVCDelegate
    
    func didAddReminder(sender _: Sender, dogUUID _: UUID?, reminder: Reminder) {
        remindersView.didAddReminder(reminder: reminder)
    }
    
    func didUpdateReminder(sender _: Sender, dogUUID _: UUID?, reminder: Reminder) {
        remindersView.didUpdateReminder(reminder: reminder)
    }
    
    func didRemoveReminder(sender _: Sender, dogUUID _: UUID?, reminderUUID: UUID) {
        remindersView.didRemoveReminder(reminderUUID: reminderUUID)
    }
    
    func didUpdateReminderCount() {
        updateManagerViewSectionSummary()
    }
    
    // MARK: - DogsAddTriggerVCDelegate
    
    func didAddTrigger(sender _: Sender, dogUUID _: UUID?, trigger: Trigger) {
        triggersView.didAddTrigger(trigger: trigger)
    }
    
    func didUpdateTrigger(sender _: Sender, dogUUID _: UUID?, trigger: Trigger) {
        triggersView.didUpdateTrigger(trigger: trigger)
    }
    
    func didRemoveTrigger(sender _: Sender, dogUUID _: UUID?, triggerUUID: UUID) {
        triggersView.didRemoveTrigger(triggerUUID: triggerUUID)
    }
    
    func didUpdateTriggerCount() {
        updateManagerViewSectionSummary()
    }
    
    // MARK: - DogsAddDogContactViewDelegate
    
    func shouldOpenContactType(contactType: DogContactType, contacts: [DogContact]) {
        if contacts.isEmpty {
            let vc = DogsAddContactVC()
            vc.setupWithoutServerPersistence(delegate: self, dogUUID: dogToUpdate?.dogUUID, contactType: contactType, contactToUpdate: nil)
            PresentationManager.enqueueViewController(vc)
        }
        else {
            let vc = DogsAddDogContactTypeVC()
            vc.setupWithoutServerPersistence(delegate: self, dogUUID: dogToUpdate?.dogUUID, contactType: contactType, contacts: contacts)
            PresentationManager.enqueueViewController(vc)
        }
    }
    
    func didUpdateContactCount() {
        updateManagerViewSectionSummary()
    }
    
    // MARK: - DogsAddContactVCDelegate
    
    func didAddContact(sender _: Sender, dogUUID _: UUID?, contact: DogContact) {
        contactsView.didAddContact(contact: contact)
        updateManagerViewSectionSummary()
    }

    func didUpdateContact(sender _: Sender, dogUUID _: UUID?, contact: DogContact) {
        contactsView.didUpdateContact(contact: contact)
        updateManagerViewSectionSummary()
    }

    func didRemoveContact(sender _: Sender, dogUUID _: UUID?, contactUUID: UUID) {
        contactsView.didRemoveContact(contactUUID: contactUUID)
        updateManagerViewSectionSummary()
    }
    
    // MARK: - DogsAddDogManagerViewDelegate
    
    func didTapDogIcon() {
        PresentationManager.enqueueViewController(DogIconManager.shared.pickDogIconAlertController)
    }
    
    private enum Section {
        case contacts, reminders, automations
        
        var title: String {
            switch self {
            case .contacts: return "Contacts"
            case .reminders: return "Reminders"
            case .automations: return "Automations"
            }
        }
    }
    
    func didSelectContacts() {
        presentSection(.contacts, view: contactsView)
    }
    
    func didSelectReminders() {
        presentSection(.reminders, view: remindersView)
    }
    
    func didSelectAutomations() {
        presentSection(.automations, view: triggersView)
    }

    private func presentSection(_ section: Section, view: HoundView) {
        let vc = DogsAddDogSectionVC()
        vc.setup(title: section.title, managerView: view)
        PresentationManager.enqueueViewController(vc)
    }

    private func currentSectionSummary() -> (
        reminderCount: Int,
        automationCount: Int,
        contactCount: Int,
        remindersNeedSync: Bool,
        automationsNeedSync: Bool,
        contactsNeedSync: Bool
    ) {
        let reminderCount = remindersView.reminderManager.dogReminders.count
        let automationCount = triggersView.triggerManager.dogTriggers.count
        let contactCount = contactsView.contactManager.dogContacts.count

        let remindersNeedSync = remindersView.reminderManager.dogReminders.contains {
            $0.offlineModeComponents.needsSyncedWithHoundServer
        }
        let automationsNeedSync = triggersView.triggerManager.dogTriggers.contains {
            $0.offlineModeComponents.needsSyncedWithHoundServer
        }
        let contactsNeedSync = contactsView.contactManager.dogContacts.contains {
            $0.offlineModeComponents.needsSyncedWithHoundServer
        }

        return (
            reminderCount,
            automationCount,
            contactCount,
            remindersNeedSync,
            automationsNeedSync,
            contactsNeedSync
        )
    }

    private func updateManagerViewSectionSummary() {
        let summary = currentSectionSummary()
        managerView.updateSectionSummary(
            reminderCount: summary.reminderCount,
            automationCount: summary.automationCount,
            contactCount: summary.contactCount,
            remindersNeedSync: summary.remindersNeedSync,
            automationsNeedSync: summary.automationsNeedSync,
            contactsNeedSync: summary.contactsNeedSync
        )
    }

    // MARK: - Elements
    
    private lazy var editPageHeaderView: HoundEditPageHeaderView = {
        let view = HoundEditPageHeaderView(huggingPriority: 330, compressionResistancePriority: 330)
        
        view.trailingButton.setImage(UIImage(systemName: "trash.circle"), for: .normal)
        view.trailingButton.addTarget(self, action: #selector(didTouchUpInsideRemoveDog), for: .touchUpInside)
        
        return view
    }()
    
    private let managerView: DogsAddDogManagerView = {
        let view = DogsAddDogManagerView()
        return view
    }()
    
    private let contactsView: DogsAddDogContactView = DogsAddDogContactView()
    
    private let remindersView: DogsAddDogRemindersView = DogsAddDogRemindersView()
    
    private let triggersView: DogsAddDogTriggersView = DogsAddDogTriggersView()
    
    private lazy var saveDogButton: HoundButton = {
        let button = HoundButton(huggingPriority: 280, compressionResistancePriority: 280)
        button.setImage(UIImage(systemName: "checkmark.circle.fill"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .systemBackground))
        button.applyFloatingActionShadow()

        button.addTarget(self, action: #selector(didTouchUpInsideSaveDog), for: .touchUpInside)

        return button
    }()
    
    private lazy var backButton: HoundButton = {
        let button = HoundButton(huggingPriority: 260, compressionResistancePriority: 260)
        button.setImage(UIImage(systemName: "arrow.backward.circle.fill"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemGray2, backgroundCircleTintColor: .systemBackground))
        
        button.addTarget(self, action: #selector(didTouchUpInsideDismissPage), for: .touchUpInside)
        
        return button
    }()
    
    @objc private func didTouchUpInsideRemoveDog(_: Any) {
        guard let dogToUpdate else { return }
        
        let removeDogConfirmation = HoundConfirmationAlertController(
            style: .delete,
            title: "Delete \(managerView.dogName ?? dogToUpdate.dogName)",
            message: "Are you sure you want to delete \(managerView.dogName ?? dogToUpdate.dogName)? All of their logs, reminders, and automations will also be deleted",
            confirmHandler: { [weak self] in
                guard let self else { return }
                self.view.isUserInteractionEnabled = false
                
                DogsRequest.delete(dogUUID: dogToUpdate.dogUUID, errorAlert: .automaticallyAlertOnlyForFailure) { [weak self] responseStatus, _ in
                    guard let self else { return }
                    self.view.isUserInteractionEnabled = true
                    guard responseStatus != .failureResponse else {
                        return
                    }
                    
                    self.dogManager?.removeDog(dogUUID: dogToUpdate.dogUUID)
                    
                    if let dogManager = self.dogManager {
                        self.delegate?.didUpdateDogManager(sender: Sender(source: self, lastLocation: self), dogManager: dogManager)
                    }
                    
                    HapticsManager.notification(.warning)
                    DispatchQueue.main.async { [weak self] in
                        // Dismiss may execute after VC is deallocated
                        self?.dismiss(animated: true)
                    }
                }
            }
        )
        
        PresentationManager.enqueueViewController(removeDogConfirmation)
    }
    
    // When the add button is tapped, runs a series of checks. Makes sure the name and description of the dog is valid, and if so then passes information up chain of view controllers to DogsVC.
    @objc private func didTouchUpInsideSaveDog(_: Any) {
        let dogToCreateOrUpdate = dogToUpdate ?? Dog()
        guard dogToCreateOrUpdate.changeDogName(dogName: managerView.dogName) else {
            HapticsManager.notification(.error)
            managerView.setDogNameError(Constant.Error.DogError.dogNameMissing)
            return
        }
        
        dogToCreateOrUpdate.dogIcon = managerView.dogIcon
        
        managerView.updateDogPropertiesFromFields()
        dogToCreateOrUpdate.dogBirthday = managerView.dogBirthday
        dogToCreateOrUpdate.dogSex = managerView.dogSex
        dogToCreateOrUpdate.dogMicrochip = managerView.dogMicrochip
        dogToCreateOrUpdate.dogLicenseNumber = managerView.dogLicenseNumber
        dogToCreateOrUpdate.dogNotes = managerView.dogNotes
        
        saveDogButton.isLoading = true
        
        let initialReminders = remindersView.initialReminderManager.dogReminders
        let initialTriggers = triggersView.initialTriggerManager.dogTriggers
        let initialContacts = contactsView.initialContactManager.dogContacts
        
        let currentReminders = remindersView.reminderManager.dogReminders
        let currentTriggers = triggersView.triggerManager.dogTriggers
        let currentContacts = contactsView.contactManager.dogContacts
        
        let remindersToCreate = currentReminders.filter { $0.reminderId == nil }
        let triggersToCreate = currentTriggers.filter { $0.triggerId == nil }
        let contactsToCreate = currentContacts.filter { $0.contactId == nil }
        
        for reminder in remindersToCreate {
            reminder.resetForNextAlarm()
        }
        
        let remindersToUpdate = currentReminders.filter { currentReminder in
            // The reminder needs to have already been created on the Hound server
            guard currentReminder.reminderId != nil else {
                return false
            }
            
            // Reminders that were updated were in the initialReminders array (maybe or maybe not have reminderId, depends if were in offline mode)
            guard let initialReminder = initialReminders.first(where: { $0.reminderUUID == currentReminder.reminderUUID }) else {
                return false
            }
            
            // If current reminder is different that its corresponding initial reminder, then its been updated
            return currentReminder != initialReminder
        }
        let triggersToUpdate = currentTriggers.filter { currentTrigger in
            guard currentTrigger.triggerId != nil else {
                return false
            }
            guard let initialTrigger = initialTriggers.first(where: { $0.triggerUUID == currentTrigger.triggerUUID }) else {
                return false
            }
            return currentTrigger != initialTrigger
        }
        let contactsToUpdate = currentContacts.filter { contact in
            guard contact.contactId != nil else { return false }
            guard let initialContact = initialContacts.first(where: { $0.contactUUID == contact.contactUUID }) else { return false }
            return contact != initialContact
        }
        for reminderToUpdate in remindersToUpdate {
            // updated reminder could have had its timing updating, so resetForNextAlarm to clear skippedDate, snoozing, etc.
            reminderToUpdate.resetForNextAlarm()
        }
        
        let remindersToDelete = initialReminders.filter { initialReminder in
            // The reminder needs to have already been created on the Hound server
            guard initialReminder.reminderId != nil else {
                return false
            }
            
            return currentReminders.contains(where: { $0.reminderUUID == initialReminder.reminderUUID }) == false
        }
        let triggersToDelete = initialTriggers.filter { initialTrigger in
            guard initialTrigger.triggerId != nil else {
                return false
            }
            return currentTriggers.contains(where: { $0.triggerUUID == initialTrigger.triggerUUID }) == false
        }
        let contactsToDelete = initialContacts.filter { initialContact in
            guard initialContact.contactId != nil else { return false }
            return currentContacts.contains(where: { $0.contactUUID == initialContact.contactUUID }) == false
        }
        
        guard dogToUpdate != nil else {
            DogsRequest.create(dog: dogToCreateOrUpdate, errorAlert: .automaticallyAlertOnlyForFailure) { createdDog, responseStatusDogCreate, _ in
                guard responseStatusDogCreate != .failureResponse, let createdDog else {
                    self.saveDogButton.isLoading = false
                    return
                }
                
                self.dogManager?.addDog(dog: createdDog)
                
                var numTasks = 0
                if remindersToCreate.count >= 1 {
                    numTasks += 1
                }
                if triggersToCreate.count >= 1 {
                    numTasks += 1
                }
                if contactsToCreate.count >= 1 {
                    numTasks += 1
                }
                
                guard numTasks > 0 else {
                    self.saveDogButton.isLoading = false
                    if let dogManager = self.dogManager {
                        self.delegate?.didUpdateDogManager(sender: Sender(source: self, lastLocation: self), dogManager: dogManager)
                    }
                    HapticsManager.notification(.success)
                    self.dismiss(animated: true)
                    return
                }
                
                let completionTracker = CompletionTracker(numberOfTasks: numTasks) {
                    // do nothing when an individual task completes
                } completedAllTasksCompletionHandler: {
                    self.saveDogButton.isLoading = false
                    if let dogManager = self.dogManager {
                        self.delegate?.didUpdateDogManager(sender: Sender(source: self, lastLocation: self), dogManager: dogManager)
                    }
                    HapticsManager.notification(.success)
                    self.dismiss(animated: true)
                } failedTaskCompletionHandler: {
                    self.saveDogButton.isLoading = false
                    if let dogManager = self.dogManager {
                        self.delegate?.didUpdateDogManager(sender: Sender(source: self, lastLocation: self), dogManager: dogManager)
                    }
                }
                
                if remindersToCreate.count >= 1 {
                    RemindersRequest.create(
                        dogUUID: createdDog.dogUUID,
                        dogReminders: remindersToCreate,
                        errorAlert: .automaticallyAlertOnlyForFailure
                    ) { createdReminders, responseStatusReminderCreate, _ in
                        guard responseStatusReminderCreate != .failureResponse else {
                            return
                        }
                        createdDog.reminderManager.addReminders(reminders: createdReminders)
                        completionTracker.completedTask()
                    }
                }
                if triggersToCreate.count >= 1 {
                    TriggersRequest.create(
                        dogUUID: createdDog.dogUUID,
                        dogTriggers: triggersToCreate,
                        errorAlert: .automaticallyAlertOnlyForFailure
                    ) { createdTriggers, responseStatusTriggerCreate, _ in
                        guard responseStatusTriggerCreate != .failureResponse else {
                            return
                        }
                        createdDog.triggerManager.addTriggers(dogTriggers: createdTriggers)
                        completionTracker.completedTask()
                    }
                }
                if contactsToCreate.count >= 1 {
                    DogContactRequest.create(
                        dogUUID: createdDog.dogUUID,
                        dogContacts: contactsToCreate,
                        errorAlert: .automaticallyAlertOnlyForFailure
                    ) { createdContacts, responseStatusContactCreate, _ in
                        guard responseStatusContactCreate != .failureResponse else {
                            return
                        }
                        createdDog.contactManager.addContacts(contacts: createdContacts)
                        completionTracker.completedTask()
                    }
                }
            }
            return
        }
        
        let numberOfTasks = {
            var numberOfTasks = 1
            if remindersToCreate.count >= 1 {
                numberOfTasks += 1
            }
            if remindersToUpdate.count >= 1 {
                numberOfTasks += 1
            }
            if remindersToDelete.count >= 1 {
                numberOfTasks += 1
            }
            if triggersToCreate.count >= 1 {
                numberOfTasks += 1
            }
            if triggersToUpdate.count >= 1 {
                numberOfTasks += 1
            }
            if triggersToDelete.count >= 1 {
                numberOfTasks += 1
            }
            if contactsToCreate.count >= 1 {
                numberOfTasks += 1
            }
            if contactsToUpdate.count >= 1 {
                numberOfTasks += 1
            }
            if contactsToDelete.count >= 1 {
                numberOfTasks += 1
            }
            return numberOfTasks
        }()
        
        let completionTracker = CompletionTracker(numberOfTasks: numberOfTasks) {
            // do nothing when an individual task completes
        } completedAllTasksCompletionHandler: {
            self.saveDogButton.isLoading = false
            if let dogManager = self.dogManager {
                self.delegate?.didUpdateDogManager(sender: Sender(source: self, lastLocation: self), dogManager: dogManager)
            }
            HapticsManager.notification(.success)
            self.dismiss(animated: true)
        } failedTaskCompletionHandler: {
            self.saveDogButton.isLoading = false
            if let dogManager = self.dogManager {
                self.delegate?.didUpdateDogManager(sender: Sender(source: self, lastLocation: self), dogManager: dogManager)
            }
        }
        
        DogsRequest.update(dog: dogToCreateOrUpdate, errorAlert: .automaticallyAlertOnlyForFailure) { updatedDog, responseStatusDogUpdate, _ in
            guard responseStatusDogUpdate != .failureResponse, let updatedDog else {
                completionTracker.failedTask()
                return
            }
            
            self.dogManager?.addDog(dog: updatedDog)
            
            completionTracker.completedTask()
            
            if remindersToCreate.count >= 1 {
                RemindersRequest.create(
                    dogUUID: updatedDog.dogUUID,
                    dogReminders: remindersToCreate,
                    errorAlert: .automaticallyAlertOnlyForFailure
                ) { createdReminders, responseStatusReminderCreate, _ in
                    guard responseStatusReminderCreate != .failureResponse else {
                        completionTracker.failedTask()
                        return
                    }
                    updatedDog.reminderManager.addReminders(reminders: createdReminders)
                    completionTracker.completedTask()
                }
            }
            if triggersToCreate.count >= 1 {
                TriggersRequest.create(
                    dogUUID: updatedDog.dogUUID,
                    dogTriggers: triggersToCreate,
                    errorAlert: .automaticallyAlertOnlyForFailure
                ) { createdTriggers, responseStatusTriggerCreate, _ in
                    guard responseStatusTriggerCreate != .failureResponse else {
                        completionTracker.failedTask()
                        return
                    }
                    updatedDog.triggerManager.addTriggers(dogTriggers: createdTriggers)
                    completionTracker.completedTask()
                }
            }
            if contactsToCreate.count >= 1 {
                DogContactRequest.create(
                    dogUUID: updatedDog.dogUUID,
                    dogContacts: contactsToCreate,
                    errorAlert: .automaticallyAlertOnlyForFailure
                ) { createdContacts, responseStatusContactCreate, _ in
                    guard responseStatusContactCreate != .failureResponse else {
                        completionTracker.failedTask()
                        return
                    }
                    updatedDog.contactManager.addContacts(contacts: createdContacts)
                    completionTracker.completedTask()
                }
            }
            
            if remindersToUpdate.count >= 1 {
                RemindersRequest.update(dogUUID: updatedDog.dogUUID, dogReminders: remindersToUpdate, errorAlert: .automaticallyAlertOnlyForFailure) { updatedReminders, responseStatusReminderUpdate, _ in
                    guard responseStatusReminderUpdate != .failureResponse else {
                        completionTracker.failedTask()
                        return
                    }
                    updatedDog.reminderManager.addReminders(reminders: updatedReminders)
                    completionTracker.completedTask()
                }
            }
            if triggersToUpdate.count >= 1 {
                TriggersRequest.update(dogUUID: updatedDog.dogUUID, dogTriggers: triggersToUpdate, errorAlert: .automaticallyAlertOnlyForFailure) { updatedTriggers, responseStatusTriggerUpdate, _ in
                    guard responseStatusTriggerUpdate != .failureResponse else {
                        completionTracker.failedTask()
                        return
                    }
                    updatedDog.triggerManager.addTriggers(dogTriggers: updatedTriggers)
                    completionTracker.completedTask()
                }
            }
            if contactsToUpdate.count >= 1 {
                DogContactRequest.update(dogUUID: updatedDog.dogUUID, dogContacts: contactsToUpdate, errorAlert: .automaticallyAlertOnlyForFailure) { updatedContacts, responseStatusContactUpdate, _ in
                    guard responseStatusContactUpdate != .failureResponse else {
                        completionTracker.failedTask()
                        return
                    }
                    updatedDog.contactManager.addContacts(contacts: updatedContacts)
                    completionTracker.completedTask()
                }
            }
            
            if remindersToDelete.count >= 1 {
                RemindersRequest.delete(
                    dogUUID: updatedDog.dogUUID,
                    reminderUUIDs: remindersToDelete.map { reminder in
                        reminder.reminderUUID
                    },
                    errorAlert: .automaticallyAlertOnlyForFailure
                ) { responseStatusReminderDelete, _ in
                    guard responseStatusReminderDelete != .failureResponse else {
                        completionTracker.failedTask()
                        return
                    }
                    for reminderToDelete in remindersToDelete {
                        updatedDog.reminderManager.removeReminder(reminderUUID: reminderToDelete.reminderUUID)
                    }
                    completionTracker.completedTask()
                }
            }
            if triggersToDelete.count >= 1 {
                TriggersRequest.delete(
                    dogUUID: updatedDog.dogUUID,
                    triggerUUIDs: triggersToDelete.map { trigger in
                        trigger.triggerUUID
                    },
                    errorAlert: .automaticallyAlertOnlyForFailure
                ) { responseStatusTriggerDelete, _ in
                    guard responseStatusTriggerDelete != .failureResponse else {
                        completionTracker.failedTask()
                        return
                    }
                    for triggerToDelete in triggersToDelete {
                        updatedDog.triggerManager.removeTrigger(triggerUUID: triggerToDelete.triggerUUID)
                    }
                    completionTracker.completedTask()
                }
            }
            if contactsToDelete.count >= 1 {
                DogContactRequest.delete(
                    dogUUID: updatedDog.dogUUID,
                    contactUUIDs: contactsToDelete.map { contact in
                        contact.contactUUID
                    },
                    errorAlert: .automaticallyAlertOnlyForFailure
                ) { responseStatusContactDelete, _ in
                    guard responseStatusContactDelete != .failureResponse else {
                        completionTracker.failedTask()
                        return
                    }
                    for contactToDelete in contactsToDelete {
                        updatedDog.contactManager.removeContact(contactUUID: contactToDelete.contactUUID)
                    }
                    completionTracker.completedTask()
                }
            }
        }
    }
    
    @objc private func didTouchUpInsideDismissPage(_: Any) {
        // If the user changed any values on the page, then ask them to confirm to discarding those changes
        guard didUpdateInitialValues == true else {
            dismiss(animated: true)
            return
        }
        
        presentUnsavedChangesAlert()
    }
    
    // MARK: - Properties

    private var didSetupCustomSubviews: Bool = false

    private weak var delegate: DogsAddDogVCDelegate?

    private var dogManager: DogManager?
    private var dogToUpdate: Dog?

    private var isSaveDogButtonVisible: Bool = true
    
    private var initialDogName: String?
    private var initialDogIcon: UIImage?
    private var initialDogBirthday: Date?
    private var initialDogSex: String?
    private var initialDogMicrochip: String?
    private var initialDogLicenseNumber: String?
    private var initialDogNotes: String?
    
    var didUpdateInitialValues: Bool {
        if managerView.dogName != initialDogName {
            return true
        }
        if managerView.dogIcon != initialDogIcon {
            return true
        }
        if managerView.dogBirthday != initialDogBirthday {
            return true
        }
        if managerView.dogSex != initialDogSex {
            return true
        }
        if managerView.dogMicrochip != initialDogMicrochip {
            return true
        }
        if managerView.dogLicenseNumber != initialDogLicenseNumber {
            return true
        }
        if managerView.dogNotes != initialDogNotes {
            return true
        }
        
        if remindersView.didUpdateInitialValues {
            return true
        }
        if triggersView.didUpdateInitialValues {
            return true
        }
        if contactsView.didUpdateInitialValues {
            return true
        }

        return false
    }

    private var shouldAlwaysShowSaveDogButton: Bool { dogToUpdate == nil }
    
    // MARK: - Main
    
    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
        modalPresentationStyle = .fullScreen
    }
    
    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true
        DogIconManager.shared.didSelectDogIconController.delegate = self
    }

    private func updateSaveDogButtonVisibility(animated: Bool = true) {
        guard shouldAlwaysShowSaveDogButton == false else {
            setSaveDogButtonVisible(true, animated: animated)
            return
        }

        setSaveDogButtonVisible(didUpdateInitialValues, animated: animated)
    }

    private func setSaveDogButtonVisible(_ isVisible: Bool, animated: Bool) {
        guard isVisible != isSaveDogButtonVisible else { return }
        isSaveDogButtonVisible = isVisible

        let animations = {
            self.saveDogButton.alpha = isVisible ? 1 : 0
        }

        let completion: (Bool) -> Void = { _ in
            self.saveDogButton.isUserInteractionEnabled = isVisible
            self.saveDogButton.isAccessibilityElement = isVisible
        }

        if animated {
            UIView.animate(
                withDuration: Constant.Visual.Animation.showOrHideSingleElement,
                delay: 0,
                options: [.curveEaseInOut, .beginFromCurrentState],
                animations: animations,
                completion: completion
            )
        }
        else {
            animations()
            completion(true)
        }
    }
    
    override func calculateBaseBottomContentInset() -> CGFloat {
        let saveButtonTop = saveDogButton.convert(saveDogButton.bounds, to: view).minY
        let backButtonTop = backButton.convert(backButton.bounds, to: view).minY
        let buttonTop = min(saveButtonTop, backButtonTop)
        
        let distanceFromBottom = view.bounds.height - buttonTop
        
        return distanceFromBottom + Constant.Constraint.Spacing.absoluteVertInset
    }
    
    // MARK: - Setup
    
    func setup(delegate: DogsAddDogVCDelegate, dogManager: DogManager?, dogToUpdate: Dog?) {
        self.delegate = delegate
        self.dogManager = dogManager
        self.dogToUpdate = dogToUpdate

        managerView.didUpdateInitialValuesHandler = { [weak self] in
            self?.updateSaveDogButtonVisibility()
        }
        remindersView.didUpdateInitialValuesHandler = { [weak self] in
            self?.updateSaveDogButtonVisibility()
        }
        triggersView.didUpdateInitialValuesHandler = { [weak self] in
            self?.updateSaveDogButtonVisibility()
        }
        contactsView.didUpdateInitialValuesHandler = { [weak self] in
            self?.updateSaveDogButtonVisibility()
        }

        //        editPageHeaderView.setTitle(dogToUpdate == nil ? "Create Dog" : "Edit Dog")
        editPageHeaderView.setTitle("Pet Info")
        editPageHeaderView.isTrailingButtonEnabled = dogToUpdate != nil
        
        contactsView.setup(delegate: self, contactManager: dogToUpdate?.contactManager)
        remindersView.setup(delegate: self, reminderManager: dogToUpdate?.reminderManager)
        triggersView.setup(delegate: self, triggerManager: dogToUpdate?.triggerManager)
        
        let summary = currentSectionSummary()

        managerView.setup(
            delegate: self,
            dogName: dogToUpdate?.dogName,
            dogIcon: dogToUpdate?.dogIcon,
            dogBirthday: dogToUpdate?.dogBirthday,
            dogSex: dogToUpdate?.dogSex,
            dogMicrochip: dogToUpdate?.dogMicrochip,
            dogLicenseNumber: dogToUpdate?.dogLicenseNumber,
            dogNotes: dogToUpdate?.dogNotes,
            reminderCount: summary.reminderCount,
            automationCount: summary.automationCount,
            contactCount: summary.contactCount,
            remindersNeedSync: summary.remindersNeedSync,
            automationsNeedSync: summary.automationsNeedSync,
            contactsNeedSync: summary.contactsNeedSync
        )
        
        initialDogName = dogToUpdate?.dogName
        initialDogIcon = dogToUpdate?.dogIcon
        initialDogBirthday = dogToUpdate?.dogBirthday
        initialDogSex = dogToUpdate?.dogSex
        initialDogMicrochip = dogToUpdate?.dogMicrochip
        initialDogLicenseNumber = dogToUpdate?.dogLicenseNumber
        initialDogNotes = dogToUpdate?.dogNotes

        updateSaveDogButtonVisibility(animated: false)
    }
    
    // MARK: - Functions
    
    // MARK: - Setup Elements
    
    override func addSubViews() {
        super.addSubViews()
        view.addSubview(saveDogButton)
        view.addSubview(backButton)
        
        containerView.addSubview(editPageHeaderView)
        containerView.addSubview(managerView)
    }
    
    override func setupConstraints() {
        super.setupConstraints()

        editPageHeaderView.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.top)
            make.leading.equalTo(containerView.snp.leading)
            make.trailing.equalTo(containerView.snp.trailing)
        }
        
        managerView.snp.makeConstraints { make in
            make.top.equalTo(editPageHeaderView.snp.bottom)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges)
            make.bottom.equalTo(containerView.snp.bottom)
        }
        
        saveDogButton.snp.makeConstraints { make in
            make.trailing.equalTo(view.safeAreaLayoutGuide.snp.trailing).inset(Constant.Constraint.Spacing.absoluteCircleHoriInset)
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.largeHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.largeMaxHeight)
            make.width.equalTo(saveDogButton.snp.height)
        }
        
        backButton.snp.makeConstraints { make in
            make.leading.equalTo(view.safeAreaLayoutGuide.snp.leading).offset(Constant.Constraint.Spacing.absoluteCircleHoriInset)
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.largeHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.largeMaxHeight)
            make.width.equalTo(backButton.snp.height)
        }
    }
}

// MARK: - PresentationQueueExclusive

extension DogsAddDogVC: PresentationQueueExclusive {}
