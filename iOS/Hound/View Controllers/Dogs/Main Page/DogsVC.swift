//
//  DogsVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 11/4/20.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

protocol DogsVCDelegate: AnyObject {
    func didUpdateDogManager(sender: Sender, dogManager: DogManager)
}

final class DogsVC: HoundViewController, DogsAddDogVCDelegate, DogsTableVCDelegate, DogsAddReminderVCDelegate, DogsAddTriggerVCDelegate, DogsAddContactVCDelegate {
    
    private enum LocalConstant {
        static let animationDurationMultiplier = 1.75
    }
    // MARK: - UIGestureRecognizerDelegate
    
    override func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool {
        true
    }
    
    // MARK: - Dual Delegate Implementation
    
    func didUpdateDogManager(sender: Sender, dogManager: DogManager) {
        setDogManager(sender: sender, dogManager: dogManager)
    }
    
    // MARK: - DogsAddReminderVCDelegate
    
    func didAddReminder(sender: Sender, dogUUID: UUID?, reminder: Reminder) {
        // dogUUID must be defined, as we are either adding a reminder to some existing dog or creating a reminder for an existing dog. Only DogsAddDogVC can use dogsAddReminderViewController without a dogUUID
        guard let dogUUID else { return }
        
        // Since our reminder was already created by the server, we don't need to worry about placeholderIds. Simply add the reminder and DogReminderManager handles it
        dogManager.findDog(dogUUID: dogUUID)?.reminderManager.addReminder(reminder: reminder)
        setDogManager(sender: sender, dogManager: dogManager)
    }
    
    func didUpdateReminder(sender: Sender, dogUUID: UUID?, reminder: Reminder) {
        // dogUUID must be defined, as we are either adding a reminder to some existing dog or creating a reminder for an existing dog. Only DogsAddDogVC can use dogsAddReminderViewController without a dogUUID
        guard let dogUUID else { return }
        
        // Since our reminder was already created by the server, we don't need to worry about placeholderIds. Simply add the reminder and DogReminderManager handles it
        dogManager.findDog(dogUUID: dogUUID)?.reminderManager.addReminder(reminder: reminder)
        setDogManager(sender: sender, dogManager: dogManager)
    }
    
    func didRemoveReminder(sender: Sender, dogUUID: UUID?, reminderUUID: UUID) {
        // dogUUID must be defined, as we are either adding a reminder to some existing dog or creating a reminder for an existing dog. Only DogsAddDogVC can use dogsAddReminderViewController without a dogUUID
        guard let dogUUID else { return }
        
        dogManager.findDog(dogUUID: dogUUID)?.reminderManager.removeReminder(reminderUUID: reminderUUID)
        setDogManager(sender: sender, dogManager: dogManager)
    }
    
    // MARK: - DogsAddTriggerVCDelegate
    
    func didAddTrigger(sender: Sender, dogUUID: UUID?, trigger: Trigger) {
        // dogUUID must be defined, as we are either adding a trigger to some existing dog or creating a trigger for an existing dog. Only DogsAddDogVC can use dogsAddTriggerViewController without a dogUUID
        guard let dogUUID else { return }
        
        // Since our reminder was already created by the server, we don't need to worry about placeholderIds. Simply add the reminder and DogReminderManager handles it
        dogManager.findDog(dogUUID: dogUUID)?.triggerManager.addTrigger(trigger: trigger)
        setDogManager(sender: sender, dogManager: dogManager)
    }
    
    func didUpdateTrigger(sender: Sender, dogUUID: UUID?, trigger: Trigger) {
        // dogUUID must be defined, as we are either adding a trigger to some existing dog or creating a trigger for an existing dog. Only DogsAddDogVC can use dogsAddTriggerViewController without a dogUUID
        guard let dogUUID else { return }
        
        // Since our reminder was already created by the server, we don't need to worry about placeholderIds. Simply add the reminder and DogReminderManager handles it
        dogManager.findDog(dogUUID: dogUUID)?.triggerManager.addTrigger(trigger: trigger)
        setDogManager(sender: sender, dogManager: dogManager)
    }
    
    func didRemoveTrigger(sender: Sender, dogUUID: UUID?, triggerUUID: UUID) {
        // dogUUID must be defined, as we are either adding a trigger to some existing dog or creating a trigger for an existing dog. Only DogsAddDogVC can use dogsAddTriggerViewController without a dogUUID
        guard let dogUUID else { return }

        dogManager.findDog(dogUUID: dogUUID)?.triggerManager.removeTrigger(triggerUUID: triggerUUID)
        setDogManager(sender: sender, dogManager: dogManager)
    }

    // MARK: - DogsAddContactVCDelegate

    func didAddContact(sender: Sender, dogUUID: UUID?, contact: DogContact) {
        guard let dogUUID else { return }

        dogManager.findDog(dogUUID: dogUUID)?.contactManager.addContact(contact: contact)
        setDogManager(sender: sender, dogManager: dogManager)
    }

    func didUpdateContact(sender: Sender, dogUUID: UUID?, contact: DogContact) {
        guard let dogUUID else { return }

        dogManager.findDog(dogUUID: dogUUID)?.contactManager.addContact(contact: contact)
        setDogManager(sender: sender, dogManager: dogManager)
    }

    func didRemoveContact(sender: Sender, dogUUID: UUID?, contactUUID: UUID) {
        guard let dogUUID else { return }

        dogManager.findDog(dogUUID: dogUUID)?.contactManager.removeContact(contactUUID: contactUUID)
        setDogManager(sender: sender, dogManager: dogManager)
    }

    // MARK: - DogsTableVCDelegate
    
    /// If a dog in DogsTableVC or Add Dog were tapped, invokes this function. Opens up the same page but changes between creating new and editing existing mode.
    func shouldOpenDogMenu(dogUUID: UUID?) {
        guard let dogUUID, let dog = dogManager.findDog(dogUUID: dogUUID) else {
            let vc = DogsAddDogVC()
            vc.setup(delegate: self, dogManager: dogManager, dogToUpdate: nil)
            dogsAddDogViewController = vc
            PresentationManager.enqueueViewController(vc)
            return
        }
        
        PresentationManager.beginFetchingInformationIndicator()
        
        DogsRequest.get(
            dog: dog,
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { fetchedDog, responseStatus, _ in
            PresentationManager.endFetchingInformationIndicator {
                guard responseStatus != .failureResponse else {
                    return
                }
                
                guard let fetchedDog else {
                    // If the response was successful but no dog was returned, that means the dog was deleted. Therefore, update the dogManager to indicate as such.
                    self.dogManager.removeDog(dogUUID: dogUUID)
                    self.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                    return
                }
                
                let vc = DogsAddDogVC()
                vc.setup(delegate: self, dogManager: self.dogManager, dogToUpdate: fetchedDog)
                self.dogsAddDogViewController = vc
                PresentationManager.enqueueViewController(vc)
            }
        }
    }
    
    /// If a reminder in DogsTableVC or Add Reminder were tapped, invokes this function. Opens up the same page but changes between creating new and editing existing mode.
    func shouldOpenReminderMenu(dogUUID: UUID, reminder reminderToGet: Reminder?) {
        guard let reminderToGet else {
            let vc = DogsAddReminderVC()
            vc.setup(delegate: self, reminderToUpdateDogUUID: dogUUID, reminderToUpdate: nil)
            dogsAddReminderViewController = vc
            PresentationManager.enqueueViewController(vc)
            return
        }
        
        PresentationManager.beginFetchingInformationIndicator()
        
        RemindersRequest.get(
            dogUUID: dogUUID,
            reminder: reminderToGet,
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { fetchedReminder, responseStatus, _ in
            PresentationManager.endFetchingInformationIndicator {
                guard responseStatus != .failureResponse else {
                    return
                }
                guard let fetchedReminder else {
                    // If the response was successful but no reminder was returned, that means the reminder was deleted. Therefore, update the dogManager to indicate as such.
                    let dogReminders = self.dogManager.findDog(dogUUID: dogUUID)?.reminderManager
                    dogReminders?.removeReminder(reminderUUID: reminderToGet.reminderUUID)
                    
                    self.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                    return
                }
                
                // Update local state with server's reminder before presenting UI
                self.dogManager.findDog(dogUUID: dogUUID)?.reminderManager.addReminder(reminder: fetchedReminder)
                self.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                
                let vc = DogsAddReminderVC()
                vc.setup(delegate: self, reminderToUpdateDogUUID: dogUUID, reminderToUpdate: fetchedReminder)
                self.dogsAddReminderViewController = vc
                PresentationManager.enqueueViewController(vc)
            }
        }
    }
    
    /// If a trigger in DogsTableVC or Add Trigger were tapped, invokes this function. Opens up the same page but changes between creating new and editing existing mode.
    func shouldOpenTriggerMenu(dog: Dog, trigger triggerToGet: Trigger?) {
        guard let triggerToGet else {
            // creating new
            // no need to query as nothing in server since creating
            let vc = DogsAddTriggerVC()
            vc.setupWithServerPersistence(delegate: self, dog: dog, triggerToUpdate: nil)
            dogsAddTriggerViewController = vc
            PresentationManager.enqueueViewController(vc)
            return
        }
        
        // updating
        PresentationManager.beginFetchingInformationIndicator()
        // query for existing
        TriggersRequest.get(
            dogUUID: dog.dogUUID,
            trigger: triggerToGet,
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { fetchedTrigger, responseStatus, _ in
            PresentationManager.endFetchingInformationIndicator {
                guard responseStatus != .failureResponse else {
                    return
                }
                
                guard let fetchedTrigger else {
                    // If the response was successful but no reminder was returned, that means the trigger was deleted. Therefore, update the dogManager to indicate as such.
                    let dogTriggers = self.dogManager.findDog(dogUUID: dog.dogUUID)?.triggerManager
                    dogTriggers?.removeTrigger(triggerUUID: triggerToGet.triggerUUID)
                    
                    self.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                    return
                }
                
                // Update local state with server's trigger before presenting UI
                self.dogManager.findDog(dogUUID: dog.dogUUID)?.triggerManager.addTrigger(trigger: fetchedTrigger)
                self.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                
                let vc = DogsAddTriggerVC()
                vc.setupWithServerPersistence(delegate: self, dog: dog, triggerToUpdate: fetchedTrigger)
                self.dogsAddTriggerViewController = vc
                PresentationManager.enqueueViewController(vc)
            }
        }
    }

    func shouldOpenContactMenu(dog: Dog, contactType: DogContactType, contact contactToGet: DogContact?) {
        guard let contactToGet else {
            let vc = DogsAddContactVC()
            vc.setupWithServerPersistence(delegate: self, dogUUID: dog.dogUUID, contactType: contactType, contactToUpdate: nil)
            dogsAddContactViewController = vc
            PresentationManager.enqueueViewController(vc)
            return
        }

        PresentationManager.beginFetchingInformationIndicator()

        DogContactRequest.get(
            dogUUID: dog.dogUUID,
            contact: contactToGet,
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { fetchedContact, responseStatus, _ in
            PresentationManager.endFetchingInformationIndicator {
                guard responseStatus != .failureResponse else {
                    return
                }

                guard let fetchedContact else {
                    self.dogManager.findDog(dogUUID: dog.dogUUID)?.contactManager.removeContact(contactUUID: contactToGet.contactUUID)
                    self.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                    return
                }

                self.dogManager.findDog(dogUUID: dog.dogUUID)?.contactManager.addContact(contact: fetchedContact)
                self.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)

                let vc = DogsAddContactVC()
                vc.setupWithServerPersistence(delegate: self, dogUUID: dog.dogUUID, contactType: contactType, contactToUpdate: fetchedContact)
                self.dogsAddContactViewController = vc
                PresentationManager.enqueueViewController(vc)
            }
        }
    }

    func shouldUpdateAlphaForButtons(alpha: Double) {
        createNewMenuButton.alpha = alpha
        createNewMenuButton.isHidden = alpha == 0
    }
    
    // MARK: - Elements
    
    private lazy var dogsTableViewController: DogsTableVC = {
        let tableView = DogsTableVC(style: .grouped)
        
        tableView.setup(delegate: self)
        
        return tableView
    }()
    
    private let noDogsRecordedLabel: HoundLabel = {
        let label = HoundLabel()
        label.isHidden = true
        label.text = "No pets created yet!\n\nTry creating one..."
        label.textAlignment = .center
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        label.textColor = UIColor.systemBlue
        return label
    }()
    
    private lazy var screenDimmer: HoundView = {
        let view = HoundView()
        view.backgroundColor = UIColor.black
        view.isUserInteractionEnabled = false
        view.alpha = 0
        
        let gesture = UITapGestureRecognizer(target: self, action: #selector(closeCreateNewMenu))
        gesture.delegate = self
        gesture.cancelsTouchesInView = false
        view.addGestureRecognizer(gesture)
        
        return view
    }()
    
    private lazy var createNewMenuButton: HoundButton = {
        let button = HoundButton(huggingPriority: 260, compressionResistancePriority: 260)
        
        button.setImage(UIImage(systemName: "plus.circle.fill"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .secondarySystemBackground))
        button.applyFloatingActionShadow()

        button.addTarget(self, action: #selector(didSelectCreateNew), for: .touchUpInside)

        return button
    }()
    
    private lazy var createNewDogLabel: HoundLabel = {
        let label = HoundLabel()
        label.text = "Create Pet"
        label.font = Constant.Visual.Font.emphasizedPrimaryRegularLabel
        label.textColor = UIColor.systemBackground
        label.isUserInteractionEnabled = true
        
        label.backgroundLabelColor = UIColor.systemBlue
        
        let gesture = UITapGestureRecognizer(target: self, action: #selector(didSelectCreateDog))
        gesture.delegate = self
        gesture.cancelsTouchesInView = false
        label.addGestureRecognizer(gesture)
        
        return label
    }()
    
    private lazy var createNewDogButton: HoundButton = {
        let button = HoundButton()
        
        button.setImage(UIImage(systemName: "plus.circle"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .systemBackground))
        
        button.addTarget(self, action: #selector(didSelectCreateDog), for: .touchUpInside)
        
        return button
    }()
    
    private lazy var createNewDogStack: HoundStackView = {
        let substack = HoundStackView(arrangedSubviews: [createNewDogLabel, createNewDogButton])
        substack.axis = .horizontal
        substack.distribution = .fill
        substack.alignment = .center
        substack.spacing = Constant.Constraint.Spacing.contentIntraHori
        return substack
    }()

    private lazy var createNewContactLabel: HoundLabel = {
        let label = HoundLabel()
        label.text = "Create Contact"
        label.font = Constant.Visual.Font.emphasizedPrimaryRegularLabel
        label.textColor = UIColor.systemBackground
        label.isUserInteractionEnabled = true

        label.backgroundLabelColor = UIColor.systemBlue

        let gesture = UITapGestureRecognizer(target: self, action: #selector(didSelectCreateContact))
        gesture.delegate = self
        gesture.cancelsTouchesInView = false
        label.addGestureRecognizer(gesture)

        return label
    }()

    private lazy var createNewContactButton: HoundButton = {
        let button = HoundButton()

        button.setImage(UIImage(systemName: "plus.circle"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .systemBackground))

        button.addTarget(self, action: #selector(didSelectCreateContact), for: .touchUpInside)

        return button
    }()

    private lazy var createNewContactStack: HoundStackView = {
        let substack = HoundStackView(arrangedSubviews: [createNewContactLabel, createNewContactButton])
        substack.axis = .horizontal
        substack.distribution = .fill
        substack.alignment = .center
        substack.spacing = Constant.Constraint.Spacing.contentIntraHori
        return substack
    }()

    private lazy var createNewReminderLabel: HoundLabel = {
        let label = HoundLabel()
        label.text = "Create Reminder"
        label.font = Constant.Visual.Font.emphasizedPrimaryRegularLabel
        label.textColor = UIColor.systemBackground
        label.isUserInteractionEnabled = true
        
        label.backgroundLabelColor = UIColor.systemBlue
        
        let gesture = UITapGestureRecognizer(target: self, action: #selector(didSelectCreateReminder))
        gesture.delegate = self
        gesture.cancelsTouchesInView = false
        label.addGestureRecognizer(gesture)
        
        return label
    }()
    
    private lazy var createNewReminderButton: HoundButton = {
        let button = HoundButton()
        
        button.setImage(UIImage(systemName: "plus.circle"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .systemBackground))
        
        button.addTarget(self, action: #selector(didSelectCreateReminder), for: .touchUpInside)
        
        return button
    }()
    
    private lazy var createNewReminderStack: HoundStackView = {
        let substack = HoundStackView(arrangedSubviews: [createNewReminderLabel, createNewReminderButton])
        substack.axis = .horizontal
        substack.distribution = .fill
        substack.alignment = .center
        substack.spacing = Constant.Constraint.Spacing.contentIntraHori
        return substack
    }()
    
    private lazy var createNewTriggerLabel: HoundLabel = {
        let label = HoundLabel()
        label.text = "Create Automation"
        label.font = Constant.Visual.Font.emphasizedPrimaryRegularLabel
        label.textColor = UIColor.systemBackground
        label.isUserInteractionEnabled = true
        
        label.backgroundLabelColor = UIColor.systemBlue
        
        let gesture = UITapGestureRecognizer(target: self, action: #selector(didSelectCreateTrigger))
        gesture.delegate = self
        gesture.cancelsTouchesInView = false
        label.addGestureRecognizer(gesture)
        
        return label
    }()
    
    private lazy var createNewTriggerButton: HoundButton = {
        let button = HoundButton()
        
        button.setImage(UIImage(systemName: "plus.circle"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .systemBackground))
        
        button.addTarget(self, action: #selector(didSelectCreateTrigger), for: .touchUpInside)
        
        return button
    }()
    
    private lazy var createNewTriggerStack: HoundStackView = {
        let substack = HoundStackView(arrangedSubviews: [createNewTriggerLabel, createNewTriggerButton])
        substack.axis = .horizontal
        substack.distribution = .fill
        substack.alignment = .center
        substack.spacing = Constant.Constraint.Spacing.contentIntraHori
        return substack
    }()
    
    private var createNewStackVisibleConstraint: NSLayoutConstraint!
    private var createNewStackOffScreenConstraint: NSLayoutConstraint!
    private lazy var createNewLabelsAndButtonsStackView: HoundStackView = {
        let stack = HoundStackView(arrangedSubviews: [createNewDogStack, createNewReminderStack, createNewTriggerStack, createNewContactStack])
        stack.axis = .vertical
        stack.distribution = .equalSpacing
        stack.alignment = .trailing
        stack.spacing = Constant.Constraint.Spacing.contentIntraVert
        return stack
    }()
    
    @objc private func didSelectCreateNew() {
        guard !dogManager.dogs.isEmpty else {
            shouldOpenDogMenu(dogUUID: nil)
            return
        }
        
        createNewMenuIsOpen.toggle()
    }
    
    @objc private func didSelectCreateDog() {
        closeCreateNewMenu()
        shouldOpenDogMenu(dogUUID: nil)
    }
    
    @objc private func didSelectCreateReminder() {
        closeCreateNewMenu()
        presentDogSelection(action: .reminder)
    }
    
    @objc private func didSelectCreateTrigger() {
        closeCreateNewMenu()
        presentDogSelection(action: .trigger)
    }

    @objc private func didSelectCreateContact() {
        closeCreateNewMenu()
        presentDogSelection(action: .contact)
    }
    
    // MARK: - Properties
    
    private weak var delegate: DogsVCDelegate?
    
    private(set) var dogsAddDogViewController: DogsAddDogVC?

    private(set) var dogsAddReminderViewController: DogsAddReminderVC?
    private(set) var dogsAddTriggerViewController: DogsAddTriggerVC?
    private(set) var dogsAddContactViewController: DogsAddContactVC?
    
    private var createNewMenuIsOpen: Bool = false {
        didSet {
            if createNewMenuIsOpen {
                screenDimmer.isUserInteractionEnabled = true
                openCreateNewMenu()
            }
            else {
                screenDimmer.isUserInteractionEnabled = false
                closeCreateNewMenu()
            }
        }
    }
    
    // MARK: - Dog Manager
    
    private(set) var dogManager = DogManager()
    
    func setDogManager(sender: Sender, dogManager: DogManager) {
        self.dogManager = dogManager
        
        // possible senders
        // DogsTableVC
        // DogsAddDogVC
        // MainTabBarController
        
        if !(sender.lastLocation is DogsTableVC) {
            dogsTableViewController.setDogManager(sender: Sender(source: sender, lastLocation: self), dogManager: dogManager)
        }
        
        if (sender.lastLocation is MainTabBarController) == true {
            // main tab bar view controller could have performed a dog manager refresh, meaning the open modification page is invalid
            //            dogsAddDogViewController?.dismiss(animated: false)
            //            dogsAddReminderViewController?.dismiss(animated: false)
            //            dogsAddTriggerViewController?.dismiss(animated: false)
        }
        if !(sender.lastLocation is MainTabBarController) {
            delegate?.didUpdateDogManager(sender: Sender(source: sender, lastLocation: self), dogManager: dogManager)
        }

        noDogsRecordedLabel.isHidden = !dogManager.dogs.isEmpty
        createNewContactStack.isHidden = dogManager.dogs.isEmpty
        createNewReminderStack.isHidden = dogManager.dogs.isEmpty
        createNewTriggerStack.isHidden = dogManager.dogs.isEmpty
    }
    
    // MARK: - Main
    
    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        showAddDogHintBubbleIfNeeded()
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        closeCreateNewMenu()
        HintBubbleManager.shared.hide(.remindersAddDog, animated: animated)
    }
    
    // MARK: - Setup
    
    func setup(delegate: DogsVCDelegate) {
        self.delegate = delegate
    }
    
    // MARK: - Functions
    
    func scrollDogsTableViewControllerToTop() {
        guard let y = dogsTableViewController.referenceContentOffsetY else { return }
        dogsTableViewController.tableView?.setContentOffset(CGPoint(x: 0, y: y), animated: true)
    }
    
    private func showAddDogHintBubbleIfNeeded() {
        guard dogManager.dogs.isEmpty else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + Constant.Visual.HintBubble.showDelay) { [weak self] in
            guard let self else { return }
            guard MainTabBarController.isDisplayingTab(.reminders) else { return }
            guard self.viewIfLoaded?.window != nil else { return }
            guard self.dogManager.dogs.isEmpty else { return }
            HintBubbleManager.shared.showIfNeeded(
                .remindersAddDog,
                for: self.createNewMenuButton,
                style: .blue,
                dismiss: .tapAnywhere,
                placement: .above
            )
        }
    }
    
    private enum CreateAction {
        case reminder
        case trigger
        case contact
    }

    private func presentDogSelection(action: CreateAction) {
        guard dogManager.dogs.isEmpty == false else {
            return
        }

        let openForDog: (Dog) -> Void = { dog in
            switch action {
            case .reminder:
                let numNonTriggerReminders = dog.reminderManager.dogReminders.count(where: { $0.reminderIsTriggerResult == false })

                guard numNonTriggerReminders < Dog.Default.maximumNumberOfReminders else {
                    PresentationManager.enqueueBanner(
                        title: Constant.Visual.BannerText.noAddMoreRemindersTitle(
                            maximumNumberOfReminders: Dog.Default.maximumNumberOfReminders
                        ),
                        subtitle: Constant.Visual.BannerText.noAddMoreRemindersSubtitle,
                        style: .warning
                    )
                    return
                }

                self.shouldOpenReminderMenu(dogUUID: dog.dogUUID, reminder: nil)
            case .trigger:
                let numTriggers = dog.triggerManager.dogTriggers.count

                guard numTriggers < Dog.Default.maximumNumberOfTriggers else {
                    PresentationManager.enqueueBanner(
                        title: Constant.Visual.BannerText.noAddMoreTriggersTitle(
                            maximumNumberOfTriggers: Dog.Default.maximumNumberOfTriggers
                        ),
                        subtitle: Constant.Visual.BannerText.noAddMoreTriggersSubtitle,
                        style: .warning
                    )
                    return
                }

                self.shouldOpenTriggerMenu(dog: dog, trigger: nil)
            case .contact:
                self.presentContactTypeSelection(for: dog)
            }
        }

        if dogManager.dogs.count == 1, let dog = dogManager.dogs.first {
            openForDog(dog)
            return
        }

        let alertTitle: String
        switch action {
        case .reminder:
            alertTitle = "Add Reminder"
        case .trigger:
            alertTitle = "Add Automation"
        case .contact:
            alertTitle = "Add Contact"
        }
        let alert = HoundAlertController(title: alertTitle, message: "Which dog?")
        for dog in dogManager.dogs {
            alert.addAction(HoundAlertController.Action(title: dog.dogName, style: .default) { _ in
                openForDog(dog)
            })
        }
        alert.addAction(HoundAlertController.Action(title: "Cancel", style: .cancel, handler: nil))
        PresentationManager.enqueueViewController(alert)
    }

    private func presentContactTypeSelection(for dog: Dog) {
        let contactTypes = GlobalTypes.shared.dogContactTypes

        guard contactTypes.isEmpty == false else {
            HoundLogger.UI.controllers.error("DogsVC.presentContactTypeSelection: dogContactTypes is empty")
            return
        }

        let openForContactType: (DogContactType) -> Void = { contactType in
            self.shouldOpenContactMenu(dog: dog, contactType: contactType, contact: nil)
        }

        if contactTypes.count == 1, let onlyContactType = contactTypes.first {
            openForContactType(onlyContactType)
            return
        }

        let alert = HoundAlertController(title: "Add Contact", message: "What type?")
        for contactType in contactTypes {
            alert.addAction(HoundAlertController.Action(title: "\(contactType.emoji) \(contactType.readableValue)", style: .default) { _ in
                openForContactType(contactType)
            })
        }
        alert.addAction(HoundAlertController.Action(title: "Cancel", style: .cancel, handler: nil))
        PresentationManager.enqueueViewController(alert)
    }
    
    private func openCreateNewMenu() {
        guard isViewLoaded else { return }
        UIView.animate(
            withDuration: Constant.Visual.Animation.showMultipleElements * LocalConstant.animationDurationMultiplier,
            delay: 0,
            usingSpringWithDamping: Constant.Visual.Animation.defaultSpringDamping,
            initialSpringVelocity: Constant.Visual.Animation.defaultSpringVelocity,
            options: .curveEaseInOut,
            animations: { [weak self] in
                guard let self else { return }
                self.createNewMenuButton.transform = CGAffineTransform(rotationAngle: -.pi / 4)
                self.createNewMenuButton.tintColor = UIColor.systemRed

                self.screenDimmer.alpha = 0.5
                self.tabBarController?.tabBar.alpha = 0.25

                self.createNewStackOffScreenConstraint.isActive = false
                self.createNewStackVisibleConstraint.isActive = true

                self.view.layoutIfNeeded()
            },
            completion: nil
        )
    }
    
    @objc private func closeCreateNewMenu() {
        guard isViewLoaded else { return }
        UIView.animate(
            withDuration: Constant.Visual.Animation.hideMultipleElements * LocalConstant.animationDurationMultiplier,
            delay: 0,
            usingSpringWithDamping: Constant.Visual.Animation.defaultSpringDamping,
            initialSpringVelocity: Constant.Visual.Animation.defaultSpringVelocity,
            options: .curveEaseInOut,
            animations: { [weak self] in
                guard let self else { return }
                self.createNewMenuButton.transform = .identity
                self.createNewMenuButton.tintColor = UIColor.systemBlue

                self.screenDimmer.alpha = 0
                self.tabBarController?.tabBar.alpha = 1

                self.createNewStackVisibleConstraint.isActive = false
                self.createNewStackOffScreenConstraint.isActive = true

                self.view.layoutIfNeeded()
            },
            completion: nil
        )
    }
    
    // MARK: - Setup Elements
    
    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.secondarySystemBackground
        
        super.setupGeneratedViews()
    }
    
    override func addSubViews() {
        super.addSubViews()
        embedChild(dogsTableViewController)
        
        view.addSubview(noDogsRecordedLabel)
        view.addSubview(screenDimmer)
        
        // need to be after screenDimmer so they arent obscured.
        view.addSubview(createNewLabelsAndButtonsStackView)
        view.addSubview(createNewMenuButton)
    }
    
    override func setupConstraints() {
        super.setupConstraints()
        
        // createNewButtons
        for button in [createNewDogButton, createNewContactButton, createNewReminderButton, createNewTriggerButton] {
            NSLayoutConstraint.activate([
                button.createSquareAspectRatio(),
                button.createHeightMultiplier(Constant.Constraint.Button.regularHeightMultiplier, relativeToWidthOf: view),
                button.createMaxHeight(Constant.Constraint.Button.regularMaxHeight)
            ])
        }
        
        // createNewLabelsAndButtonsStackView
        createNewStackVisibleConstraint = createNewLabelsAndButtonsStackView.trailingAnchor.constraint(equalTo: createNewMenuButton.trailingAnchor)
        createNewStackOffScreenConstraint = createNewLabelsAndButtonsStackView.leadingAnchor.constraint(equalTo: view.trailingAnchor)
        createNewStackVisibleConstraint.isActive = false
        createNewStackOffScreenConstraint.isActive = true
        NSLayoutConstraint.activate([
            createNewLabelsAndButtonsStackView.bottomAnchor.constraint(equalTo: createNewMenuButton.topAnchor, constant: -Constant.Constraint.Spacing.contentIntraVert)
        ])
        
        // logsTableViewController.view
        NSLayoutConstraint.activate([
            dogsTableViewController.view.topAnchor.constraint(equalTo: view.topAnchor),
            dogsTableViewController.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            dogsTableViewController.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            dogsTableViewController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        
        // createNewMenuButton
        NSLayoutConstraint.activate([
            createNewMenuButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -Constant.Constraint.Spacing.absoluteVertInset),
            createNewMenuButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteCircleHoriInset),
            createNewMenuButton.createSquareAspectRatio(),
            createNewMenuButton.createHeightMultiplier(Constant.Constraint.Button.largeHeightMultiplier, relativeToWidthOf: view),
            createNewMenuButton.createMaxHeight(Constant.Constraint.Button.largeMaxHeight)
        ])
        
        // screenDimmer
        NSLayoutConstraint.activate([
            screenDimmer.topAnchor.constraint(equalTo: view.topAnchor),
            screenDimmer.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            screenDimmer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            screenDimmer.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        
        // noLogsRecordedLabel
        NSLayoutConstraint.activate([
            noDogsRecordedLabel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            noDogsRecordedLabel.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset),
            noDogsRecordedLabel.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor)
        ])
    }
}
