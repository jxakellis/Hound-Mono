//
//  DogsAddTriggerVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/8/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

protocol DogsAddTriggerVCDelegate: AnyObject {
    func didAddTrigger(sender: Sender, dogUUID: UUID?, trigger: Trigger)
    func didUpdateTrigger(sender: Sender, dogUUID: UUID?, trigger: Trigger)
    func didRemoveTrigger(sender: Sender, dogUUID: UUID?, triggerUUID: UUID)
}

final class DogsAddTriggerVC: HoundScrollViewController {
    // MARK: - Elements

    private lazy var editPageHeaderView: HoundEditPageHeaderView = {
        let view = HoundEditPageHeaderView(huggingPriority: 330, compressionResistancePriority: 330)
        view.leadingButton.setImage(UIImage(systemName: "doc.circle"), for: .normal)
        view.leadingButton.addTarget(self, action: #selector(didTouchUpInsideDuplicateTrigger), for: .touchUpInside)

        view.trailingButton.setImage(UIImage(systemName: "trash.circle"), for: .normal)
        view.trailingButton.addTarget(self, action: #selector(didTouchUpInsideRemoveTrigger), for: .touchUpInside)

        return view
    }()

    private let managerView: DogsAddTriggerManagerView = {
        let view = DogsAddTriggerManagerView(huggingPriority: 320, compressionResistancePriority: 320)
        return view
    }()

    private lazy var saveButton: HoundButton = {
        let button = HoundButton(huggingPriority: 350, compressionResistancePriority: 350)
        button.setImage(UIImage(systemName: "checkmark.circle.fill"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .systemBackground))
        button.addTarget(self, action: #selector(didTouchUpInsideSaveTrigger), for: .touchUpInside)
        return button
    }()

    private lazy var backButton: HoundButton = {
        let button = HoundButton(huggingPriority: 340, compressionResistancePriority: 340)
        button.setImage(UIImage(systemName: "arrow.backward.circle.fill"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemGray2, backgroundCircleTintColor: .systemBackground))
        button.addTarget(self, action: #selector(didTouchUpInsideBack), for: .touchUpInside)
        return button
    }()

    // MARK: - Properties

    private weak var delegate: DogsAddTriggerVCDelegate?
    /// This variable is not solely based upon the existance of self.dog. If it is true, then dog MUST be provided. However, dog can be provided and this can be false (e.g. DogsAddDogVC it editing a dog and opens this menu to add/edit a trigger. It doesn't want server persistence, but it does have a dog set).
    private var shouldPersistChangesToServer: Bool = false
    private var dog: Dog?
    private var triggerToUpdate: Trigger?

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
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()

        let saveButtonTop = saveButton.convert(saveButton.bounds, to: view).minY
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

    /// Changes made by this view controller will not be persisted to the server, and will only be used locally. Dog is optional
    func setupWithoutServerPersistence(delegate: DogsAddTriggerVCDelegate, dog: Dog?, triggerToUpdate: Trigger?) {
        shouldPersistChangesToServer = false
        commonSetup(delegate: delegate, dog: dog, triggerToUpdate: triggerToUpdate)
    }

    /// Changes made by this view controller will be persisted to the server. Dog is required
    func setupWithServerPersistence(delegate: DogsAddTriggerVCDelegate, dog: Dog, triggerToUpdate: Trigger?) {
        shouldPersistChangesToServer = true
        commonSetup(delegate: delegate, dog: dog, triggerToUpdate: triggerToUpdate)
    }

    private func commonSetup(delegate: DogsAddTriggerVCDelegate, dog: Dog?, triggerToUpdate: Trigger?) {
        self.delegate = delegate
        self.dog = dog
        self.triggerToUpdate = triggerToUpdate

        editPageHeaderView.setTitle(triggerToUpdate == nil ? "Create Automation" : "Edit Automation")
        editPageHeaderView.isLeadingButtonEnabled = triggerToUpdate != nil
        editPageHeaderView.isTrailingButtonEnabled = triggerToUpdate != nil
        managerView.setup(dog: dog, triggerToUpdate: triggerToUpdate)
    }

    // MARK: - Functions

    @objc private func didTouchUpInsideSaveTrigger(_: Any) {
        guard let triggerToCreateOrUpdate = managerView.constructTrigger(showErrorIfFailed: true) else { return }

        if shouldPersistChangesToServer, dog == nil {
            HoundLogger.general.error("DogsAddTriggerVC.didTouchUpInsideSaveTrigger: Dog must be set when persisting changes to server.")
        }

        guard shouldPersistChangesToServer, let dog = dog else {
            if triggerToUpdate == nil {
                delegate?.didAddTrigger(sender: Sender(source: self, lastLocation: self), dogUUID: nil, trigger: triggerToCreateOrUpdate)
            }
            else {
                delegate?.didUpdateTrigger(sender: Sender(source: self, lastLocation: self), dogUUID: nil, trigger: triggerToCreateOrUpdate)
            }
            HapticsManager.notification(.success)
            dismiss(animated: true)
            return
        }

        // Otherwise, call API to create/update on server
        view.isUserInteractionEnabled = false
        saveButton.isLoading = true

        let completion: ([Trigger], ResponseStatusType, HoundError?) -> Void = { [weak self] createdOrUpdatedTriggers, status, _ in
            guard let self = self, let createdOrUpdatedTrigger = createdOrUpdatedTriggers.first else { return }
            
            self.view.isUserInteractionEnabled = true
            self.saveButton.isLoading = false

            guard status != .failureResponse else { return }

            if self.triggerToUpdate != nil {
                self.delegate?.didUpdateTrigger(sender: Sender(source: self, lastLocation: self), dogUUID: dog.dogUUID, trigger: createdOrUpdatedTrigger)
            }
            else {
                self.delegate?.didAddTrigger(sender: Sender(source: self, lastLocation: self), dogUUID: dog.dogUUID, trigger: createdOrUpdatedTrigger)
            }

            HapticsManager.notification(.success)
            self.dismiss(animated: true)
        }

        if triggerToUpdate != nil {
            TriggersRequest.update(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dog.dogUUID, dogTriggers: [triggerToCreateOrUpdate], completionHandler: completion)
        }
        else {
            TriggersRequest.create(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dog.dogUUID, dogTriggers: [triggerToCreateOrUpdate], completionHandler: completion)
        }
    }

    @objc private func didTouchUpInsideDuplicateTrigger(_: Any) {
        guard let duplicateTriggerToCreate = managerView.constructTrigger(showErrorIfFailed: true)?.copy() as? Trigger else { return }

        if shouldPersistChangesToServer, dog == nil {
            HoundLogger.general.error("DogsAddTriggerVC.didTouchUpInsideDuplicateTrigger: Dog must be set when persisting changes to server.")
        }

        guard shouldPersistChangesToServer, let dog = dog else {
            delegate?.didAddTrigger(sender: Sender(source: self, lastLocation: self), dogUUID: nil, trigger: duplicateTriggerToCreate)
            HapticsManager.notification(.success)
            dismiss(animated: true)
            return
        }

        view.isUserInteractionEnabled = false
        saveButton.isLoading = true

        TriggersRequest.create(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dog.dogUUID, dogTriggers: [duplicateTriggerToCreate]) { [weak self] createdTriggers, status, _ in
            guard let self = self else { return }
            self.view.isUserInteractionEnabled = true
            self.saveButton.isLoading = false

            guard status != .failureResponse, let createdTrigger = createdTriggers.first else { return }
           
            self.delegate?.didAddTrigger(sender: Sender(source: self, lastLocation: self), dogUUID: dog.dogUUID, trigger: createdTrigger)
            HapticsManager.notification(.success)
            self.dismiss(animated: true)
        }
    }

    @objc private func didTouchUpInsideRemoveTrigger(_: Any) {
        guard let triggerToUpdate = triggerToUpdate else { return }

        if shouldPersistChangesToServer, dog == nil {
            HoundLogger.general.error("DogsAddTriggerVC.didTouchUpInsideRemoveTrigger: Dog must be set when persisting changes to server.")
        }

        guard shouldPersistChangesToServer, let dog = dog else {
            delegate?.didRemoveTrigger(sender: Sender(source: self, lastLocation: self), dogUUID: nil, triggerUUID: triggerToUpdate.triggerUUID)
            HapticsManager.notification(.warning)
            dismiss(animated: true)
            return
        }

        let alert = HoundAlertController(
            title: "Delete Automation?",
            message: "Are you sure you want to delete this automation?"
        )
        let deleteAction = HoundAlertController.Action(title: "Delete", style: .destructive) { [weak self] _ in
            guard let self = self else { return }
            self.view.isUserInteractionEnabled = false
            TriggersRequest.delete(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dog.dogUUID, triggerUUIDs: [triggerToUpdate.triggerUUID]) { [weak self] status, _ in
                guard let self = self else { return }
                self.view.isUserInteractionEnabled = true
                guard status != .failureResponse else { return }
                self.delegate?.didRemoveTrigger(sender: Sender(source: self, lastLocation: self), dogUUID: dog.dogUUID, triggerUUID: triggerToUpdate.triggerUUID)
                HapticsManager.notification(.warning)
                DispatchQueue.main.async { [weak self] in
                    // Use weak self; dismissal may occur after controller is gone
                    self?.dismiss(animated: true)
                }
            }
        }
        alert.addAction(deleteAction)
        alert.addAction(HoundAlertController.Action(title: "Cancel", style: .cancel, handler: nil))
        PresentationManager.enqueueViewController(alert)
    }

    @objc private func didTouchUpInsideBack(_: Any) {
        guard managerView.didUpdateInitialValues else {
            dismiss(animated: true)
            return
        }
        presentUnsavedChangesAlert()
    }

    @objc private func didTapScreen(sender: UITapGestureRecognizer) {
        managerView.didTapScreen(sender: sender)
    }

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()
        view.addSubview(saveButton)
        view.addSubview(backButton)
        containerView.addSubview(editPageHeaderView)
        containerView.addSubview(managerView)

        let didTapScreenGesture = UITapGestureRecognizer(
            target: self,
            action: #selector(didTapScreen(sender:))
        )
        didTapScreenGesture.delegate = self
        didTapScreenGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(didTapScreenGesture)
    }

    override func setupConstraints() {
        super.setupConstraints()
        NSLayoutConstraint.activate([
            editPageHeaderView.topAnchor.constraint(equalTo: containerView.topAnchor),
            editPageHeaderView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            editPageHeaderView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor)
        ])
        NSLayoutConstraint.activate([
            managerView.topAnchor.constraint(equalTo: editPageHeaderView.bottomAnchor),
            managerView.bottomAnchor.constraint(equalTo: containerView.bottomAnchor),
            managerView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            managerView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor)
        ])
        NSLayoutConstraint.activate([
            saveButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -Constant.Constraint.Spacing.absoluteVertInset),
            saveButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteCircleHoriInset),
            saveButton.createHeightMultiplier(Constant.Constraint.Button.largeHeightMultiplier, relativeToWidthOf: view),
            saveButton.createMaxHeight(Constant.Constraint.Button.largeMaxHeight),
            saveButton.createSquareAspectRatio()
        ])
        NSLayoutConstraint.activate([
            backButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -Constant.Constraint.Spacing.absoluteVertInset),
            backButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteCircleHoriInset),
            backButton.createHeightMultiplier(Constant.Constraint.Button.largeHeightMultiplier, relativeToWidthOf: view),
            backButton.createMaxHeight(Constant.Constraint.Button.largeMaxHeight),
            backButton.createSquareAspectRatio()
        ])
    }
}
