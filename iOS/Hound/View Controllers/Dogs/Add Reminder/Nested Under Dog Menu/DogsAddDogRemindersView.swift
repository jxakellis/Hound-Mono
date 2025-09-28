//
//  DogsAddDogRemindersView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

protocol DogsAddDogRemindersViewDelegate: AnyObject {
    func shouldOpenAddReminderVC(reminder: Reminder?)
    func didUpdateReminderCount()
}

final class DogsAddDogRemindersView: HoundView,
                                    UITableViewDataSource,
                                    UITableViewDelegate,
                                    DogsAddDogReminderTVCDelegate {
    // MARK: - DogsAddDogReminderTVCDelegate

    func didUpdateReminderIsEnabled(sender _: Sender, reminderUUID: UUID, reminderIsEnabled: Bool) {
        reminderManager.findReminder(reminderUUID: reminderUUID)?.reminderIsEnabled = reminderIsEnabled
        notifyDidUpdateInitialValuesIfNeeded()
    }

    // MARK: - Elements

    private lazy var tableView: HoundTableView = {
        let tableView = HoundTableView()
        tableView.dataSource = self
        tableView.delegate = self

        tableView.register(DogsAddDogReminderTVC.self, forCellReuseIdentifier: DogsAddDogReminderTVC.reuseIdentifier)

        tableView.isScrollEnabled = false

        tableView.shouldAutomaticallyAdjustHeight = true
        tableView.emptyStateEnabled = true
        tableView.emptyStateMessage = "No reminders yet..."

        return tableView
    }()

    private lazy var addReminderButton: HoundButton = {
        let button = HoundButton()

        button.setTitle("Add Reminder", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton
        button.applyStyle(.buttonDefault)

        button.addTarget(self, action: #selector(didTouchUpInsideAddReminder), for: .touchUpInside)

        return button
    }()

    @objc func didTouchUpInsideAddReminder() {
        let numNonTriggerReminders = reminderManager.dogReminders.count(where: { $0.reminderIsTriggerResult == false })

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

        delegate?.shouldOpenAddReminderVC(reminder: nil)
    }

    // MARK: - Properties

    private weak var delegate: DogsAddDogRemindersViewDelegate?
    /// dogReminders is either a copy of dogToUpdate's reminders or a DogReminderManager initialized to a default array of reminders. This is purposeful so that either, if you dont have a dogToUpdate, you can still create reminders, and if you do have a dogToUpdate, you don't directly update the dogToUpdate until save is pressed
    private(set) var reminderManager: DogReminderManager = .init(reminders: Reminder.Default.reminders)
    private(set) var initialReminderManager: DogReminderManager = .init(reminders: Reminder.Default.reminders)

    var didUpdateInitialValues: Bool {
        // if current reminders has more reminders than initial reminders, the loop below won't catch it, as the loop below just looks to see if each initial reminder is still present in current reminders.
        if initialReminderManager.dogReminders.count != reminderManager.dogReminders.count {
            return true
        }
        // make sure each initial reminder has a corresponding current reminder, otherwise current reminders have been updated
        for initialReminder in initialReminderManager.dogReminders {
            let currentReminder = reminderManager.dogReminders.first(where: { $0.reminderUUID == initialReminder.reminderUUID })

            guard let currentReminder else {
                // no corresponding reminder
                return true
            }

            // if any of the corresponding reminders are different, then return true to indicate that a reminder has been updated
            if initialReminder != currentReminder {
                return true
            }
        }

        return false
    }

    // MARK: - Setup

    func setup(delegate: DogsAddDogRemindersViewDelegate, reminderManager: DogReminderManager?) {
        isSettingInitialValues = true
        defer { isSettingInitialValues = false }

        self.delegate = delegate

        self.reminderManager = (reminderManager?.copy() as? DogReminderManager) ?? self.reminderManager
        initialReminderManager = (reminderManager?.copy() as? DogReminderManager) ?? initialReminderManager

        tableView.reloadData()
    }

    // MARK: - Functions

    func didAddReminder(reminder: Reminder) {
        reminderManager.addReminder(reminder: reminder)
        delegate?.didUpdateReminderCount()
        // not in view so no animation
        tableView.reloadData()
        notifyDidUpdateInitialValuesIfNeeded()
    }

    func didUpdateReminder(reminder: Reminder) {
        reminderManager.addReminder(reminder: reminder)
        delegate?.didUpdateReminderCount()
        // not in view so no animation
        tableView.reloadData()
        notifyDidUpdateInitialValuesIfNeeded()
    }

    func didRemoveReminder(reminderUUID: UUID) {
        reminderManager.removeReminder(reminderUUID: reminderUUID)
        delegate?.didUpdateReminderCount()
        // not in view so no animation
        tableView.reloadData()
        notifyDidUpdateInitialValuesIfNeeded()
    }

    // MARK: - Table View Data Source

    func numberOfSections(in _: UITableView) -> Int {
        return reminderManager.dogReminders.count
    }

    func tableView(_: UITableView, numberOfRowsInSection _: Int) -> Int {
        return 1
    }

    func tableView(_: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        // Only add spacing if NOT the last section
        let lastSection = reminderManager.dogReminders.count - 1
        return section == lastSection ? 0 : Constant.Constraint.Spacing.contentTallIntraVert
    }

    func tableView(_: UITableView, viewForFooterInSection section: Int) -> UIView? {
        // Only return a view if not the last section
        let lastSection = reminderManager.dogReminders.count - 1
        guard section != lastSection else { return nil }

        let footer = HoundTVHeaderFooterView()
        return footer
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: DogsAddDogReminderTVC.reuseIdentifier, for: indexPath)

        if let castedCell = cell as? DogsAddDogReminderTVC {
            castedCell.setup(delegate: self, reminder: reminderManager.dogReminders[indexPath.section])
            castedCell.containerView.roundedCorners = .all
        }

        return cell
    }

    func tableView(_: UITableView, didSelectRowAt indexPath: IndexPath) {
        let reminder = reminderManager.dogReminders[indexPath.section]

        guard reminder.reminderIsTriggerResult == false else {
            PresentationManager.enqueueBanner(title: Constant.Visual.BannerText.noEditTriggerResultRemindersTitle, subtitle: Constant.Visual.BannerText.noEditTriggerResultRemindersSubtitle, style: .warning)
            return
        }

        delegate?.shouldOpenAddReminderVC(reminder: reminder)
    }

    func tableView(_: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete, reminderManager.dogReminders.isEmpty == false else { return }

        let reminder = reminderManager.dogReminders[indexPath.section]

        let removeReminderConfirmation = HoundConfirmationAlertController(
            style: .delete,
            title: "Delete \(reminder.reminderActionType.convertToReadableName(customActionName: reminder.reminderCustomActionName))",
            message: "Are you sure you want to delete \(reminder.reminderActionType.convertToReadableName(customActionName: reminder.reminderCustomActionName))?",
            confirmHandler: { [weak self] in
                guard let self else { return }
                self.reminderManager.removeReminder(reminderUUID: reminder.reminderUUID)
                self.delegate?.didUpdateReminderCount()

                self.tableView.deleteSections([indexPath.section], with: .fade)
                UIView.animate(
                    withDuration: Constant.Visual.Animation.moveMultipleElements,
                    delay: 0,
                    usingSpringWithDamping: Constant.Visual.Animation.defaultSpringDamping,
                    initialSpringVelocity: Constant.Visual.Animation.defaultSpringVelocity,
                    options: [.curveEaseInOut, .beginFromCurrentState],
                    animations: { [weak self] in
                        self?.layoutIfNeeded()
                    },
                    completion: { [weak self] _ in
                        self?.notifyDidUpdateInitialValuesIfNeeded()
                    }
                )
            }
        )
        PresentationManager.enqueueViewController(removeReminderConfirmation)
    }

    func tableView(_: UITableView, canEditRowAt _: IndexPath) -> Bool {
        return reminderManager.dogReminders.isEmpty == false
    }

    func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        guard reminderManager.dogReminders.isEmpty == false else { return nil }

        let deleteAction = UIContextualAction(style: .destructive, title: nil) { [weak self] _, _, completion in
            self?.tableView(tableView, commit: .delete, forRowAt: indexPath)
            completion(true)
        }
        deleteAction.image = UIImage(systemName: "trash")

        return UISwipeActionsConfiguration(actions: [deleteAction])
    }

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()
        addSubview(tableView)
        addSubview(addReminderButton)
    }

    override func setupConstraints() {
        super.setupConstraints()

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: topAnchor),
            tableView.leadingAnchor.constraint(equalTo: leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])

        NSLayoutConstraint.activate([
            addReminderButton.topAnchor.constraint(equalTo: tableView.bottomAnchor, constant: Constant.Constraint.Spacing.contentTallIntraVert),
            addReminderButton.bottomAnchor.constraint(equalTo: bottomAnchor),
            addReminderButton.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            addReminderButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset),
            addReminderButton.createHeightMultiplier(Constant.Constraint.Button.regularHeightMultiplier, relativeToWidthOf: self),
            addReminderButton.createMaxHeight(Constant.Constraint.Button.regularMaxHeight)
        ])
    }

    var didUpdateInitialValuesHandler: (() -> Void)?
    private var isSettingInitialValues: Bool = false

    private func notifyDidUpdateInitialValuesIfNeeded() {
        guard isSettingInitialValues == false else { return }
        didUpdateInitialValuesHandler?()
    }
}
