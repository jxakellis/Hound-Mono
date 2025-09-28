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
        button.applyFloatingActionShadow()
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
    private var isSaveButtonVisible: Bool = true

    private var shouldAlwaysShowSaveButton: Bool { triggerToUpdate == nil }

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
    }

    override func calculateBaseBottomContentInset() -> CGFloat {
        let saveButtonTop = saveButton.convert(saveButton.bounds, to: view).minY
        let backButtonTop = backButton.convert(backButton.bounds, to: view).minY
        let buttonTop = isSaveButtonVisible ? min(saveButtonTop, backButtonTop) : backButtonTop

        let distanceFromBottom = view.bounds.height - buttonTop
        return distanceFromBottom + Constant.Constraint.Spacing.absoluteVertInset
    }

    private func updateSaveButtonVisibility(animated: Bool = true) {
        guard shouldAlwaysShowSaveButton == false else {
            setSaveButtonVisible(true, animated: animated)
            return
        }

        setSaveButtonVisible(managerView.didUpdateInitialValues, animated: animated)
    }

    private func setSaveButtonVisible(_ isVisible: Bool, animated: Bool) {
        guard isVisible != isSaveButtonVisible else { return }
        isSaveButtonVisible = isVisible

        let animations = {
            self.saveButton.alpha = isVisible ? 1 : 0
        }

        let completion: (Bool) -> Void = { _ in
            self.saveButton.isUserInteractionEnabled = isVisible
            self.saveButton.isAccessibilityElement = isVisible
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

        managerView.didUpdateInitialValuesHandler = { [weak self] in
            self?.updateSaveButtonVisibility()
        }

        // editPageHeaderView.setTitle(triggerToUpdate == nil ? "Create Automation" : "Edit Automation")
        editPageHeaderView.setTitle("Automation")
        editPageHeaderView.isLeadingButtonEnabled = triggerToUpdate != nil
        editPageHeaderView.isTrailingButtonEnabled = triggerToUpdate != nil
        managerView.setup(dog: dog, triggerToUpdate: triggerToUpdate)

        updateSaveButtonVisibility(animated: false)
    }

    // MARK: - Functions

    @objc private func didTouchUpInsideSaveTrigger(_: Any) {
        guard let triggerToCreateOrUpdate = managerView.constructTrigger(showErrorIfFailed: true) else { return }

        if shouldPersistChangesToServer, dog == nil {
            HoundLogger.UI.controllers.error("DogsAddTriggerVC.didTouchUpInsideSaveTrigger: Dog must be set when persisting changes to server")
        }

        guard shouldPersistChangesToServer, let dog else {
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

        let completion: ([Trigger], RequestUtils.ResponseStatusType, HoundError?) -> Void = { [weak self] createdOrUpdatedTriggers, status, _ in
            guard let self, let createdOrUpdatedTrigger = createdOrUpdatedTriggers.first else { return }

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
            TriggersRequest.update(
                dogUUID: dog.dogUUID,
                dogTriggers: [triggerToCreateOrUpdate],
                errorAlert: .automaticallyAlertOnlyForFailure,
                completionHandler: completion
            )
        }
        else {
            TriggersRequest.create(
                dogUUID: dog.dogUUID,
                dogTriggers: [triggerToCreateOrUpdate],
                errorAlert: .automaticallyAlertOnlyForFailure,
                completionHandler: completion
            )
        }
    }

    @objc private func didTouchUpInsideDuplicateTrigger(_: Any) {
        guard let duplicateTriggerToCreate = managerView.constructTrigger(showErrorIfFailed: true)?.copy() as? Trigger else { return }

        if shouldPersistChangesToServer, dog == nil {
            HoundLogger.UI.controllers.error("DogsAddTriggerVC.didTouchUpInsideDuplicateTrigger: Dog must be set when persisting changes to server")
        }

        guard shouldPersistChangesToServer, let dog else {
            delegate?.didAddTrigger(sender: Sender(source: self, lastLocation: self), dogUUID: nil, trigger: duplicateTriggerToCreate)
            HapticsManager.notification(.success)
            dismiss(animated: true)
            return
        }

        view.isUserInteractionEnabled = false
        saveButton.isLoading = true

        TriggersRequest.create(
            dogUUID: dog.dogUUID,
            dogTriggers: [duplicateTriggerToCreate],
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { [weak self] createdTriggers, status, _ in
            guard let self else { return }
            self.view.isUserInteractionEnabled = true
            self.saveButton.isLoading = false

            guard status != .failureResponse, let createdTrigger = createdTriggers.first else { return }

            self.delegate?.didAddTrigger(sender: Sender(source: self, lastLocation: self), dogUUID: dog.dogUUID, trigger: createdTrigger)
            HapticsManager.notification(.success)
            self.dismiss(animated: true)
        }
    }

    @objc private func didTouchUpInsideRemoveTrigger(_: Any) {
        guard let triggerToUpdate else { return }

        if shouldPersistChangesToServer, dog == nil {
            HoundLogger.UI.controllers.error("DogsAddTriggerVC.didTouchUpInsideRemoveTrigger: Dog must be set when persisting changes to server")
        }

        guard shouldPersistChangesToServer, let dog else {
            delegate?.didRemoveTrigger(sender: Sender(source: self, lastLocation: self), dogUUID: nil, triggerUUID: triggerToUpdate.triggerUUID)
            HapticsManager.notification(.warning)
            dismiss(animated: true)
            return
        }

        let alert = HoundConfirmationAlertController(
            style: .delete,
            title: "Delete Automation",
            message: "Are you sure you want to delete this automation?",
            confirmHandler: { [weak self] in
                guard let self else { return }
                self.view.isUserInteractionEnabled = false
                TriggersRequest.delete(dogUUID: dog.dogUUID, triggerUUIDs: [triggerToUpdate.triggerUUID], errorAlert: .automaticallyAlertOnlyForFailure) { [weak self] status, _ in
                    guard let self else { return }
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
        )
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

// MARK: - PresentationQueueExclusive

extension DogsAddTriggerVC: PresentationQueueExclusive {}
