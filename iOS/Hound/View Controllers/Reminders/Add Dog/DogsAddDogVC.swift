//
//  DogsAddDogVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 1/19/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

protocol DogsAddDogVCDelegate: AnyObject {
    func didUpdateDogManager(sender: Sender, dogManager: DogManager)
}

final class DogsAddDogVC: HoundScrollViewController, UITextFieldDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate, DogsAddReminderVCDelegate, DogsAddTriggerVCDelegate, DogsAddDogRemindersViewDelegate, DogsAddDogTriggersViewDelegate, DogsAddDogContactViewDelegate, DogsAddDogContactTypeVCDelegate, DogsAddContactVCDelegate {
    // MARK: - UIImagePickerControllerDelegate
    
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        if let dogIcon = DogIconManager.processDogIcon(info: info) {
            dogIconButton.setTitle(nil, for: .normal)
            dogIconButton.setImage(dogIcon, for: .normal)
        }
        
        picker.dismiss(animated: true)
    }
    
    // MARK: - UITextFieldDelegate
    
    func textFieldShouldReturn(_: UITextField) -> Bool {
        if !(dogNameTextField.text ?? "").isEmpty {
            dogNameTextField.errorMessage = nil
        }
        dismissKeyboard()
        return false
    }
    
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        if !string.isEmpty {
            dogNameTextField.errorMessage = nil
        }
        // attempt to read the range they are trying to change
        guard let currentText = textField.text, let stringRange = Range(range, in: currentText) else {
            return true
        }
        
        // add their new text to the existing text
        let updatedText = currentText.replacingCharacters(in: stringRange, with: string)
        
        // make sure the result is under the defined character limit
        return updatedText.count <= Constant.Length.Dog.name
    }
    
    // MARK: - UIGestureRecognizerDelegate
    
    func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool {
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
        updateSegmentedControlTitles()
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
        updateSegmentedControlTitles()
    }
    
    // MARK: - DogsAddDogContactViewDelegate
    
    func shouldOpenContactType(contactType: DogContactType, contacts: [DogContact]) {
        if contacts.isEmpty {
            let vc = DogsAddContactVC()
            vc.setupWithoutServerPersistence(delegate: self, dogUUID: dogToUpdate?.dogUUID, contactType: contactType, contactToUpdate: nil)
            PresentationManager.enqueueViewController(vc)
        }
        else if contacts.count == 1, let contact = contacts.first {
            let vc = DogsAddContactVC()
            vc.setupWithoutServerPersistence(delegate: self, dogUUID: dogToUpdate?.dogUUID, contactType: contactType, contactToUpdate: contact)
            PresentationManager.enqueueViewController(vc)
        }
        else {
            let vc = DogsAddDogContactTypeVC()
            vc.setupWithoutServerPersistence(delegate: self, dogUUID: dogToUpdate?.dogUUID, contactType: contactType, contacts: contacts)
            PresentationManager.enqueueViewController(vc)
        }
    }
    
    func didUpdateContactCount() {
        updateSegmentedControlTitles()
    }
    
    // MARK: - DogsAddContactVCDelegate
    
    func didAddContact(sender _: Sender, dogUUID _: UUID?, contact: DogContact) {
        contactsView.didAddContact(contact: contact)
        updateSegmentedControlTitles()
    }
    
    func didUpdateContact(sender _: Sender, dogUUID _: UUID?, contact: DogContact) {
        contactsView.didUpdateContact(contact: contact)
        updateSegmentedControlTitles()
    }
    
    func didRemoveContact(sender _: Sender, dogUUID _: UUID?, contactUUID: UUID) {
        contactsView.didRemoveContact(contactUUID: contactUUID)
        updateSegmentedControlTitles()
    }
    
    // MARK: - Elements
    
    private lazy var editPageHeaderView: HoundEditPageHeaderView = {
        let view = HoundEditPageHeaderView(huggingPriority: 330, compressionResistancePriority: 330)
        
        view.trailingButton.setImage(UIImage(systemName: "trash.circle"), for: .normal)
        view.trailingButton.addTarget(self, action: #selector(didTouchUpInsideRemoveDog), for: .touchUpInside)
        
        return view
    }()
    
    private lazy var dogNameTextField: HoundTextField = {
        let textField = HoundTextField(huggingPriority: 290, compressionResistancePriority: 290)
        textField.delegate = self

        textField.placeholder = "Enter your dog's name..."
        textField.shouldInsetText = true
        textField.backgroundColor = UIColor.systemBackground

        textField.applyStyle(.borderThinGray)
        textField.autocapitalizationType = .words
        textField.textContentType = .name

        return textField
    }()
    
    private lazy var dogIconButton: HoundButton = {
        let button = HoundButton(huggingPriority: 290, compressionResistancePriority: 290)
        
        button.setTitle("Choose", for: .normal)
        button.setTitleColor(.placeholderText, for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.emphasizedPrimaryRegularLabel
        
        button.backgroundColor = UIColor.systemBackground
        
        button.applyStyle(.borderThinGray)
        
        button.addTarget(self, action: #selector(didTouchUpInsideDogIcon), for: .touchUpInside)
        
        return button
    }()
    
    private enum SegmentedControlSection: Int, CaseIterable {
        case info
        case reminders
        case triggers
        
        var title: String {
            switch self {
            case .info: return "Info"
            case .reminders: return "Reminders"
            case .triggers: return "Automations"
            }
        }
        
        static func index(of section: SegmentedControlSection) -> Int { section.rawValue }
    }
    
    private lazy var segmentedControl: HoundSegmentedControl = {
        let segmentedControl = HoundSegmentedControl()
        segmentedControl.apportionsSegmentWidthsByContent = true
        segmentedControl.selectedSegmentTintColor = UIColor.systemBlue
        for (index, section) in SegmentedControlSection.allCases.enumerated() {
            segmentedControl.insertSegment(withTitle: section.title, at: index, animated: false)
        }
        let attributes: [NSAttributedString.Key: Any] = [
            .font: Constant.Visual.Font.emphasizedPrimaryRegularLabel,
            .foregroundColor: UIColor.systemBackground
        ]
        segmentedControl.setTitleTextAttributes(attributes, for: .normal)
        segmentedControl.backgroundColor = UIColor.systemGray4
        
        segmentedControl.selectedSegmentIndex = SegmentedControlSection.info.rawValue
        segmentedControl.apportionsSegmentWidthsByContent = false
        
        segmentedControl.addTarget(self, action: #selector(didUpdateSegment), for: .valueChanged)
        return segmentedControl
    }()
    
    private lazy var contactsView: DogsAddDogContactView = {
        let view = DogsAddDogContactView()
        view.isHidden = segmentedControl.selectedSegmentIndex != SegmentedControlSection.info.rawValue
        return view
    }()
    
    private lazy var remindersView: DogsAddDogRemindersView = {
        let view = DogsAddDogRemindersView()
        view.isHidden = segmentedControl.selectedSegmentIndex != SegmentedControlSection.reminders.rawValue
        return view
    }()
    
    private lazy var triggersView: DogsAddDogTriggersView = {
        let view = DogsAddDogTriggersView()
        view.isHidden = segmentedControl.selectedSegmentIndex != SegmentedControlSection.triggers.rawValue
        return view
    }()
    
    private lazy var tableViewsStack: HoundStackView = {
        let stack = HoundStackView(arrangedSubviews: [contactsView, remindersView, triggersView])
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentIntraVert
        return stack
    }()
    
    private lazy var saveDogButton: HoundButton = {
        let button = HoundButton(huggingPriority: 280, compressionResistancePriority: 280)
        button.setImage(UIImage(systemName: "checkmark.circle.fill"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .systemBackground))
        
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
    
    @objc private func didTouchUpInsideDogIcon(_: Any) {
        PresentationManager.enqueueViewController(DogIconManager.pickDogIconAlertController)
    }
    
    @objc private func didTouchUpInsideRemoveDog(_: Any) {
        guard let dogToUpdate = dogToUpdate else { return }
        
        let removeDogConfirmation = HoundAlertController(
            title: "Delete \(dogNameTextField.text ?? dogToUpdate.dogName)",
            message: "Are you sure you want to delete \(dogNameTextField.text ?? dogToUpdate.dogName)? All logs, reminders, and automations for this dog will also be deleted."
        )
        
        let removeAlertAction = HoundAlertController.Action(title: "Delete", style: .destructive) { [weak self] _ in
            guard let self = self else { return }
            self.view.isUserInteractionEnabled = false
            
            DogsRequest.delete(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dogToUpdate.dogUUID) { [weak self] responseStatus, _ in
                guard let self = self else { return }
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
        
        let cancelAlertAction = HoundAlertController.Action(title: "Cancel", style: .cancel, handler: nil)
        
        removeDogConfirmation.addAction(removeAlertAction)
        removeDogConfirmation.addAction(cancelAlertAction)
        
        PresentationManager.enqueueViewController(removeDogConfirmation)
    }
    
    @objc private func didUpdateSegment(_ sender: HoundSegmentedControl) {
        contactsView.isHidden = sender.selectedSegmentIndex != SegmentedControlSection.info.rawValue
        remindersView.isHidden = sender.selectedSegmentIndex != SegmentedControlSection.reminders.rawValue
        triggersView.isHidden = sender.selectedSegmentIndex != SegmentedControlSection.triggers.rawValue
    }
    
    // When the add button is tapped, runs a series of checks. Makes sure the name and description of the dog is valid, and if so then passes information up chain of view controllers to DogsVC.
    @objc private func didTouchUpInsideSaveDog(_: Any) {
        let dogToCreateOrUpdate = dogToUpdate ?? Dog()
        guard dogToCreateOrUpdate.changeDogName(dogName: dogNameTextField.text) else {
            HapticsManager.notification(.error)
            dogNameTextField.errorMessage = Constant.Error.DogError.dogNameMissing
            return
        }
        
        dogToCreateOrUpdate.dogIcon = dogIconButton.imageView?.image
        
        contactsView.updateDogPropertiesFromFields()
        dogToCreateOrUpdate.dogBirthday = contactsView.dogBirthday
        dogToCreateOrUpdate.dogSex = contactsView.dogSex
        dogToCreateOrUpdate.dogMicrochip = contactsView.dogMicrochip
        
        saveDogButton.isLoading = true
        
        let initialReminders = remindersView.initialReminders.dogReminders
        let initialTriggers = triggersView.initialTriggers.dogTriggers
        let initialContacts = contactsView.initialContacts.dogContacts
        
        let currentReminders = remindersView.dogReminders.dogReminders
        let currentTriggers = triggersView.dogTriggers.dogTriggers
        let currentContacts = contactsView.dogContacts.dogContacts
        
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
            DogsRequest.create(errorAlert: .automaticallyAlertOnlyForFailure, dog: dogToCreateOrUpdate) { createdDog, responseStatusDogCreate, _ in
                guard responseStatusDogCreate != .failureResponse, let createdDog = createdDog else {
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
                    RemindersRequest.create(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: createdDog.dogUUID, dogReminders: remindersToCreate) { createdReminders, responseStatusReminderCreate, _ in
                        guard responseStatusReminderCreate != .failureResponse else {
                            return
                        }
                        createdDog.dogReminders.addReminders(reminders: createdReminders)
                        completionTracker.completedTask()
                    }
                }
                if triggersToCreate.count >= 1 {
                    TriggersRequest.create(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: createdDog.dogUUID, dogTriggers: triggersToCreate) { createdTriggers, responseStatusTriggerCreate, _ in
                        guard responseStatusTriggerCreate != .failureResponse else {
                            return
                        }
                        createdDog.dogTriggers.addTriggers(dogTriggers: createdTriggers)
                        completionTracker.completedTask()
                    }
                }
                if contactsToCreate.count >= 1 {
                    DogContactRequest.create(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: createdDog.dogUUID, dogContacts: contactsToCreate) { createdContacts, responseStatusContactCreate, _ in
                        guard responseStatusContactCreate != .failureResponse else {
                            return
                        }
                        createdDog.dogContacts.addContacts(contacts: createdContacts)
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
        
        DogsRequest.update(errorAlert: .automaticallyAlertOnlyForFailure, dog: dogToCreateOrUpdate) { updatedDog, responseStatusDogUpdate, _ in
            guard responseStatusDogUpdate != .failureResponse, let updatedDog = updatedDog else {
                completionTracker.failedTask()
                return
            }
            
            self.dogManager?.addDog(dog: updatedDog)
            
            completionTracker.completedTask()
            
            if remindersToCreate.count >= 1 {
                RemindersRequest.create(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: updatedDog.dogUUID, dogReminders: remindersToCreate) { createdReminders, responseStatusReminderCreate, _ in
                    guard responseStatusReminderCreate != .failureResponse else {
                        completionTracker.failedTask()
                        return
                    }
                    updatedDog.dogReminders.addReminders(reminders: createdReminders)
                    completionTracker.completedTask()
                }
            }
            if triggersToCreate.count >= 1 {
                TriggersRequest.create(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: updatedDog.dogUUID, dogTriggers: triggersToCreate) { createdTriggers, responseStatusTriggerCreate, _ in
                    guard responseStatusTriggerCreate != .failureResponse else {
                        completionTracker.failedTask()
                        return
                    }
                    updatedDog.dogTriggers.addTriggers(dogTriggers: createdTriggers)
                    completionTracker.completedTask()
                }
            }
            if contactsToCreate.count >= 1 {
                DogContactRequest.create(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: updatedDog.dogUUID, dogContacts: contactsToCreate) { createdContacts, responseStatusContactCreate, _ in
                    guard responseStatusContactCreate != .failureResponse else {
                        completionTracker.failedTask()
                        return
                    }
                    updatedDog.dogContacts.addContacts(contacts: createdContacts)
                    completionTracker.completedTask()
                }
            }
            
            if remindersToUpdate.count >= 1 {
                RemindersRequest.update(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: updatedDog.dogUUID, dogReminders: remindersToUpdate) { updatedReminders, responseStatusReminderUpdate, _ in
                    guard responseStatusReminderUpdate != .failureResponse else {
                        completionTracker.failedTask()
                        return
                    }
                    updatedDog.dogReminders.addReminders(reminders: updatedReminders)
                    completionTracker.completedTask()
                }
            }
            if triggersToUpdate.count >= 1 {
                TriggersRequest.update(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: updatedDog.dogUUID, dogTriggers: triggersToUpdate) { updatedTriggers, responseStatusTriggerUpdate, _ in
                    guard responseStatusTriggerUpdate != .failureResponse else {
                        completionTracker.failedTask()
                        return
                    }
                    updatedDog.dogTriggers.addTriggers(dogTriggers: updatedTriggers)
                    completionTracker.completedTask()
                }
            }
            if contactsToUpdate.count >= 1 {
                DogContactRequest.update(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: updatedDog.dogUUID, dogContacts: contactsToUpdate) { updatedContacts, responseStatusContactUpdate, _ in
                    guard responseStatusContactUpdate != .failureResponse else {
                        completionTracker.failedTask()
                        return
                    }
                    updatedDog.dogContacts.addContacts(contacts: updatedContacts)
                    completionTracker.completedTask()
                }
            }
            
            if remindersToDelete.count >= 1 {
                RemindersRequest.delete(
                    errorAlert: .automaticallyAlertOnlyForFailure,
                    dogUUID: updatedDog.dogUUID,
                    reminderUUIDs: remindersToDelete.map { reminder in
                        reminder.reminderUUID
                    }
                ) { responseStatusReminderDelete, _ in
                    guard responseStatusReminderDelete != .failureResponse else {
                        completionTracker.failedTask()
                        return
                    }
                    for reminderToDelete in remindersToDelete {
                        updatedDog.dogReminders.removeReminder(reminderUUID: reminderToDelete.reminderUUID)
                    }
                    completionTracker.completedTask()
                }
            }
            if triggersToDelete.count >= 1 {
                TriggersRequest.delete(
                    errorAlert: .automaticallyAlertOnlyForFailure,
                    dogUUID: updatedDog.dogUUID,
                    triggerUUIDs: triggersToDelete.map { trigger in
                        trigger.triggerUUID
                    }
                ) { responseStatusTriggerDelete, _ in
                    guard responseStatusTriggerDelete != .failureResponse else {
                        completionTracker.failedTask()
                        return
                    }
                    for triggerToDelete in triggersToDelete {
                        updatedDog.dogTriggers.removeTrigger(triggerUUID: triggerToDelete.triggerUUID)
                    }
                    completionTracker.completedTask()
                }
            }
            if contactsToDelete.count >= 1 {
                DogContactRequest.delete(
                    errorAlert: .automaticallyAlertOnlyForFailure,
                    dogUUID: updatedDog.dogUUID,
                    contactUUIDs: contactsToDelete.map { contact in
                        contact.contactUUID
                    }
                ) { responseStatusContactDelete, _ in
                    guard responseStatusContactDelete != .failureResponse else {
                        completionTracker.failedTask()
                        return
                    }
                    for contactToDelete in contactsToDelete {
                        updatedDog.dogContacts.removeContact(contactUUID: contactToDelete.contactUUID)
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
    
    private var initialDogName: String?
    private var initialDogIcon: UIImage?
    
    var didUpdateInitialValues: Bool {
        if dogNameTextField.text != initialDogName {
            return true
        }
        if let image = dogIconButton.imageView?.image, image != initialDogIcon {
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
    
    // MARK: - Main
    
    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
        modalPresentationStyle = .fullScreen
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        fatalError("NIB/Storyboard is not supported")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true
        
        view.dismissKeyboardOnTap(delegate: self)
        
        DogIconManager.didSelectDogIconController.delegate = self
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        
        let saveButtonTop = saveDogButton.convert(saveDogButton.bounds, to: view).minY
        let backButtonTop = backButton.convert(backButton.bounds, to: view).minY
        let buttonTop = min(saveButtonTop, backButtonTop)
        
        let distanceFromBottom = view.bounds.height - buttonTop
        
        let minInset = distanceFromBottom + Constant.Constraint.Spacing.absoluteVertInset
        
        let oldBottomInset = scrollView.contentInset.bottom
        let newBottomInset = max(oldBottomInset, minInset)
        
        if oldBottomInset != newBottomInset {
            scrollView.contentInset.bottom = newBottomInset
        }
    }
    
    // MARK: - Setup
    
    func setup(delegate: DogsAddDogVCDelegate, dogManager: DogManager?, dogToUpdate: Dog?) {
        self.delegate = delegate
        self.dogManager = dogManager
        self.dogToUpdate = dogToUpdate
        
        editPageHeaderView.setTitle(dogToUpdate == nil ? "Create Dog" : "Edit Dog")
        editPageHeaderView.isTrailingButtonEnabled = dogToUpdate != nil
        
        dogNameTextField.text = dogToUpdate?.dogName
        initialDogName = dogToUpdate?.dogName
        
        if let dogIcon = dogToUpdate?.dogIcon {
            dogIconButton.setTitle(nil, for: .normal)
            dogIconButton.setImage(dogIcon, for: .normal)
        }
        initialDogIcon = dogToUpdate?.dogIcon
        
        contactsView.setup(delegate: self, dog: dogToUpdate)
        remindersView.setup(delegate: self, dogReminders: dogToUpdate?.dogReminders)
        triggersView.setup(delegate: self, dogTriggers: dogToUpdate?.dogTriggers)
        
        updateSegmentedControlTitles()
    }
    
    // MARK: - Functions
    
    private func updateSegmentedControlTitles() {
        segmentedControl.setTitle("Info", forSegmentAt: SegmentedControlSection.info.rawValue)
        segmentedControl.setTitle(
            "Reminders (\(remindersView.dogReminders.dogReminders.count))",
            forSegmentAt: SegmentedControlSection.reminders.rawValue
        )
        segmentedControl.setTitle(
            "Automations (\(triggersView.dogTriggers.dogTriggers.count))",
            forSegmentAt: SegmentedControlSection.triggers.rawValue
        )
    }
    
    // MARK: - Setup Elements
    
    override func addSubViews() {
        super.addSubViews()
        view.addSubview(saveDogButton)
        view.addSubview(backButton)
        
        containerView.addSubview(editPageHeaderView)
        containerView.addSubview(dogIconButton)
        containerView.addSubview(dogNameTextField)
        containerView.addSubview(segmentedControl)
        containerView.addSubview(tableViewsStack)
    }
    
    override func setupConstraints() {
        super.setupConstraints()
        
        // editPageHeaderView
        NSLayoutConstraint.activate([
            editPageHeaderView.topAnchor.constraint(equalTo: containerView.topAnchor),
            editPageHeaderView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            editPageHeaderView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor)
        ])
        
        // dogIconButton
        NSLayoutConstraint.activate([
            dogIconButton.topAnchor.constraint(equalTo: editPageHeaderView.bottomAnchor),
            dogIconButton.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteCircleHoriInset),
            dogIconButton.createHeightMultiplier(Constant.Constraint.Button.largeHeightMultiplier, relativeToWidthOf: view),
            dogIconButton.createMaxHeight(Constant.Constraint.Button.largeMaxHeight),
            dogIconButton.createSquareAspectRatio()
        ])
        
        // dogNameTextField
        NSLayoutConstraint.activate([
            dogNameTextField.leadingAnchor.constraint(equalTo: dogIconButton.trailingAnchor, constant: Constant.Constraint.Spacing.absoluteCircleHoriInset),
            dogNameTextField.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset),
            dogNameTextField.centerYAnchor.constraint(equalTo: dogIconButton.centerYAnchor),
            dogNameTextField.createHeightMultiplier(Constant.Constraint.Input.textFieldHeightMultiplier, relativeToWidthOf: view),
            dogNameTextField.createMaxHeight(Constant.Constraint.Input.textFieldMaxHeight)
        ])
        
        // segmentedControl
        NSLayoutConstraint.activate([
            segmentedControl.topAnchor.constraint(equalTo: dogIconButton.bottomAnchor, constant: Constant.Constraint.Spacing.contentTallIntraVert),
            segmentedControl.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset / 2.0),
            segmentedControl.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset / 2.0),
            segmentedControl.createHeightMultiplier(Constant.Constraint.Input.segmentedHeightMultiplier, relativeToWidthOf: view),
            segmentedControl.createMaxHeight(Constant.Constraint.Input.segmentedMaxHeight)
        ])
        
        // tableViewsStack
        NSLayoutConstraint.activate([
            tableViewsStack.topAnchor.constraint(equalTo: segmentedControl.bottomAnchor, constant: Constant.Constraint.Spacing.contentTallIntraVert),
            tableViewsStack.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -Constant.Constraint.Spacing.absoluteVertInset),
            tableViewsStack.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            tableViewsStack.trailingAnchor.constraint(equalTo: containerView.trailingAnchor)
        ])
        
        // saveLogButton
        NSLayoutConstraint.activate([
            saveDogButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -Constant.Constraint.Spacing.absoluteVertInset),
            saveDogButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteCircleHoriInset),
            saveDogButton.createHeightMultiplier(Constant.Constraint.Button.largeHeightMultiplier, relativeToWidthOf: view),
            saveDogButton.createMaxHeight(Constant.Constraint.Button.largeMaxHeight),
            saveDogButton.createSquareAspectRatio()
        ])
        
        // backButton
        NSLayoutConstraint.activate([
            backButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -Constant.Constraint.Spacing.absoluteVertInset),
            backButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteCircleHoriInset),
            backButton.createHeightMultiplier(Constant.Constraint.Button.largeHeightMultiplier, relativeToWidthOf: view),
            backButton.createMaxHeight(Constant.Constraint.Button.largeMaxHeight),
            backButton.createSquareAspectRatio()
        ])
    }
}
