//
//  DogsAddDogTriggerView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

protocol DogsAddDogTriggersViewDelegate: AnyObject {
    func shouldOpenAddTriggerVC(trigger: Trigger?)
    func didUpdateTriggerCount()
}

final class DogsAddDogTriggersView: HoundView, UITableViewDataSource, UITableViewDelegate {
    // MARK: - Elements

    private lazy var tableView: HoundTableView = {
        let tableView = HoundTableView()
        tableView.dataSource = self
        tableView.delegate = self

        tableView.register(DogsAddDogTriggerTVC.self, forCellReuseIdentifier: DogsAddDogTriggerTVC.reuseIdentifier)

        tableView.isScrollEnabled = false

        tableView.shouldAutomaticallyAdjustHeight = true
        tableView.emptyStateEnabled = true
        tableView.emptyStateMessage = "No automations yet..."

        return tableView
    }()

    private lazy var addTriggerButton: HoundButton = {
        let button = HoundButton()

        button.setTitle("Add Automation", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton

        button.applyStyle(.buttonDefault)

        button.addTarget(self, action: #selector(didTouchUpInsideAddTrigger), for: .touchUpInside)

        return button
    }()

    @objc func didTouchUpInsideAddTrigger() {
        guard triggerManager.dogTriggers.count < Dog.Default.maximumNumberOfTriggers else {
            PresentationManager.enqueueBanner(
                title: Constant.Visual.BannerText.noAddMoreTriggersTitle(
                    maximumNumberOfTriggers: Dog.Default.maximumNumberOfTriggers
                ),
                subtitle: Constant.Visual.BannerText.noAddMoreTriggersSubtitle,
                style: .warning
            )
            return
        }

        delegate?.shouldOpenAddTriggerVC(trigger: nil)
    }

    // MARK: - Properties

    private weak var delegate: DogsAddDogTriggersViewDelegate?
    /// dogTriggers is either a copy of dogToUpdate's triggers or a DogTriggerManager initialized to a default array of triggers. This is purposeful so that either, if you dont have a dogToUpdate, you can still create triggers, and if you do have a dogToUpdate, you don't directly update the dogToUpdate until save is pressed
    private(set) var triggerManager: DogTriggerManager = .init(dogTriggers: Trigger.Default.triggers)
    private(set) var initialTriggerManager: DogTriggerManager = .init(dogTriggers: Trigger.Default.triggers)
    private var isSettingInitialValues: Bool = false

    var didUpdateInitialValuesHandler: (() -> Void)?

    var didUpdateInitialValues: Bool {
        // if current triggers has more triggers than initial triggers, the loop below won't catch it, as the loop below just looks to see if each initial trigger is still present in current triggers.
        if initialTriggerManager.dogTriggers.count != triggerManager.dogTriggers.count {
            return true
        }
        // make sure each initial trigger has a corresponding current trigger, otherwise current triggers have been updated
        for initialTrigger in initialTriggerManager.dogTriggers {
            let currentTrigger = triggerManager.dogTriggers.first(where: { $0.triggerUUID == initialTrigger.triggerUUID })

            guard let currentTrigger else {
                // no corresponding trigger
                return true
            }

            // if any of the corresponding triggers are different, then return true to indicate that a trigger has been updated
            if initialTrigger != currentTrigger {
                return true
            }
        }

        return false
    }

    // MARK: - Setup

    func setup(delegate: DogsAddDogTriggersViewDelegate, triggerManager: DogTriggerManager?) {
        isSettingInitialValues = true
        defer { isSettingInitialValues = false }

        self.delegate = delegate

        self.triggerManager = (triggerManager?.copy() as? DogTriggerManager) ?? self.triggerManager
        initialTriggerManager = (triggerManager?.copy() as? DogTriggerManager) ?? initialTriggerManager

        tableView.reloadData()
    }

    // MARK: - Functions

    func didAddTrigger(trigger: Trigger) {
        triggerManager.addTrigger(trigger: trigger)
        delegate?.didUpdateTriggerCount()
        // not in view so no animation
        tableView.reloadData()
        notifyDidUpdateInitialValuesIfNeeded()
    }

    func didUpdateTrigger(trigger: Trigger) {
        triggerManager.addTrigger(trigger: trigger)
        delegate?.didUpdateTriggerCount()
        // not in view so no animation
        tableView.reloadData()
        notifyDidUpdateInitialValuesIfNeeded()
    }

    func didRemoveTrigger(triggerUUID: UUID) {
        triggerManager.removeTrigger(triggerUUID: triggerUUID)
        delegate?.didUpdateTriggerCount()
        // not in view so no animation
        tableView.reloadData()
        notifyDidUpdateInitialValuesIfNeeded()
    }

    // MARK: - Table View Data Source

    func numberOfSections(in _: UITableView) -> Int {
        return triggerManager.dogTriggers.count
    }

    func tableView(_: UITableView, numberOfRowsInSection _: Int) -> Int {
        return 1
    }

    func tableView(_: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        // Only add spacing if NOT the last section
        let lastSection = triggerManager.dogTriggers.count - 1
        return section == lastSection ? 0 : Constant.Constraint.Spacing.contentTallIntraVert
    }

    func tableView(_: UITableView, viewForFooterInSection section: Int) -> UIView? {
        // Only return a view if not the last section
        let lastSection = triggerManager.dogTriggers.count - 1
        guard section != lastSection else { return nil }

        let footer = HoundTVHeaderFooterView()
        return footer
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: DogsAddDogTriggerTVC.reuseIdentifier, for: indexPath)

        if let castedCell = cell as? DogsAddDogTriggerTVC {
            castedCell.setup(trigger: triggerManager.dogTriggers[indexPath.section])
            castedCell.containerView.roundedCorners = .all
        }

        return cell
    }

    func tableView(_: UITableView, didSelectRowAt indexPath: IndexPath) {
        let trigger = triggerManager.dogTriggers[indexPath.section]

        delegate?.shouldOpenAddTriggerVC(trigger: trigger)
    }

    func tableView(_: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete, triggerManager.dogTriggers.isEmpty == false else { return }

        let trigger = triggerManager.dogTriggers[indexPath.section]

        let removeTriggerConfirmation = HoundConfirmationAlertController(
            style: .delete,
            title: "Delete Automation",
            message: "Are you sure you want to delete this automation?",
            confirmHandler: { [weak self] in
                guard let self else { return }
                self.triggerManager.removeTrigger(triggerUUID: trigger.triggerUUID)
                self.delegate?.didUpdateTriggerCount()

                self.tableView.deleteSections([indexPath.section], with: .fade)
                performAnimatedLayoutIfNeeded(
                    duration: Constant.Visual.Animation.moveMultipleElements,
                    usingSpringWithDamping: Constant.Visual.Animation.defaultSpringDamping,
                    initialSpringVelocity: Constant.Visual.Animation.defaultSpringVelocity,
                    options: [.curveEaseInOut, .beginFromCurrentState],
                ) { [weak self] _ in
                    guard let self else { return }
                    self.notifyDidUpdateInitialValuesIfNeeded()
                }
            }
        )
        PresentationManager.enqueueViewController(removeTriggerConfirmation)
    }

    func tableView(_: UITableView, canEditRowAt _: IndexPath) -> Bool {
        return triggerManager.dogTriggers.isEmpty == false
    }

    func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        guard triggerManager.dogTriggers.isEmpty == false else { return nil }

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
        addSubview(addTriggerButton)
    }

    override func setupConstraints() {
        super.setupConstraints()

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: topAnchor),
            tableView.leadingAnchor.constraint(equalTo: leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])

        NSLayoutConstraint.activate([
            addTriggerButton.topAnchor.constraint(equalTo: tableView.bottomAnchor, constant: Constant.Constraint.Spacing.contentTallIntraVert),
            addTriggerButton.bottomAnchor.constraint(equalTo: bottomAnchor),
            addTriggerButton.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            addTriggerButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset),
            addTriggerButton.createHeightMultiplier(Constant.Constraint.Button.regularHeightMultiplier, relativeToWidthOf: self),
            addTriggerButton.createMaxHeight(Constant.Constraint.Button.regularMaxHeight)
        ])
    }

    private func notifyDidUpdateInitialValuesIfNeeded() {
        guard isSettingInitialValues == false else { return }
        didUpdateInitialValuesHandler?()
    }
}
