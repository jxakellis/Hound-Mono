//
//  DogsAddContactVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol DogsAddContactVCDelegate: AnyObject {
    func didAddContact(sender: Sender, dogUUID: UUID?, contact: DogContact)
    func didUpdateContact(sender: Sender, dogUUID: UUID?, contact: DogContact)
    func didRemoveContact(sender: Sender, dogUUID: UUID?, contactUUID: UUID)
}

final class DogsAddContactVC: HoundScrollViewController {
    // MARK: - Elements

    private lazy var editPageHeaderView: HoundEditPageHeaderView = {
        let view = HoundEditPageHeaderView(huggingPriority: 330, compressionResistancePriority: 330)
        view.trailingButton.setImage(UIImage(systemName: "trash.circle"), for: .normal)
        view.trailingButton.addTarget(self, action: #selector(didTouchUpInsideRemoveContact), for: .touchUpInside)
        return view
    }()

    private let managerView: DogsAddContactManagerView = {
        let view = DogsAddContactManagerView(huggingPriority: 320, compressionResistancePriority: 320)
        return view
    }()

    private lazy var saveButton: HoundButton = {
        let button = HoundButton(huggingPriority: 350, compressionResistancePriority: 350)
        button.staticCornerRadius = nil
        button.setImage(UIImage(systemName: "checkmark.circle.fill"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .systemBackground))
        button.applyFloatingActionShadow()
        button.addTarget(self, action: #selector(didTouchUpInsideSaveContact), for: .touchUpInside)
        return button
    }()

    private lazy var backButton: HoundButton = {
        let button = HoundButton(huggingPriority: 340, compressionResistancePriority: 340)
        button.staticCornerRadius = nil
        button.setImage(UIImage(systemName: "arrow.backward.circle.fill"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemGray2, backgroundCircleTintColor: .systemBackground))
        button.addTarget(self, action: #selector(didTouchUpInsideBack), for: .touchUpInside)
        return button
    }()

    // MARK: - Properties

    private weak var delegate: DogsAddContactVCDelegate?
    private var dogUUID: UUID?
    private var contactType: DogContactType?
    private var contactToUpdate: DogContact?
    /// This variable is not solely based upon the existence of `dogUUID`. If it is true, then `dogUUID` MUST be provided. However, `dogUUID` can be provided and this can be false (e.g. `DogsAddDogVC` is editing a dog and opens this menu to add/edit a contact. It doesn't want server persistence, but it does have a `dogUUID` set).
    private var shouldPersistChangesToServer: Bool = false
    private var isSaveButtonVisible: Bool = true

    private var shouldAlwaysShowSaveButton: Bool { contactToUpdate == nil }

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

    override func calculateBaseBottomContentInset() -> CGFloat {
        let saveButtonTop = saveButton.convert(saveButton.bounds, to: view).minY
        let backButtonTop = backButton.convert(backButton.bounds, to: view).minY
        let buttonTop = isSaveButtonVisible ? min(saveButtonTop, backButtonTop) : backButtonTop

        let distanceFromBottom = view.bounds.height - buttonTop
        return distanceFromBottom + Constant.Constraint.Spacing.absoluteVertInset
    }

    // MARK: - Setup

    /// Changes made by this view controller will not be persisted to the server, and will only be used locally. `dogUUID` is optional.
    func setupWithoutServerPersistence(delegate: DogsAddContactVCDelegate, dogUUID: UUID?, contactType: DogContactType, contactToUpdate: DogContact?) {
        shouldPersistChangesToServer = false
        commonSetup(delegate: delegate, dogUUID: dogUUID, contactType: contactType, contactToUpdate: contactToUpdate)
    }

    /// Changes made by this view controller will be persisted to the server. `dogUUID` is required.
    func setupWithServerPersistence(delegate: DogsAddContactVCDelegate, dogUUID: UUID, contactType: DogContactType, contactToUpdate: DogContact?) {
        shouldPersistChangesToServer = true
        commonSetup(delegate: delegate, dogUUID: dogUUID, contactType: contactType, contactToUpdate: contactToUpdate)
    }

    private func commonSetup(delegate: DogsAddContactVCDelegate, dogUUID: UUID?, contactType: DogContactType, contactToUpdate: DogContact?) {
        self.delegate = delegate
        self.dogUUID = dogUUID
        self.contactType = contactType
        self.contactToUpdate = contactToUpdate

        // editPageHeaderView.setTitle(contactToUpdate == nil ? "Create \(contactType.readableValue)" : "Edit \(contactType.readableValue)")
        editPageHeaderView.setTitle("\(contactType.emoji) \(contactType.readableValue)")
        editPageHeaderView.isTrailingButtonEnabled = contactToUpdate != nil
        managerView.didUpdateInitialValuesHandler = { [weak self] in
            self?.updateSaveButtonVisibility()
        }
        managerView.setup(contactType: contactType, contactToUpdate: contactToUpdate)

        updateSaveButtonVisibility(animated: false)
    }

    // MARK: - Functions

    @objc private func didTouchUpInsideSaveContact(_: Any) {
        guard let contact = managerView.constructContact() else { return }

        if shouldPersistChangesToServer, dogUUID == nil {
            HoundLogger.UI.controllers.error("DogsAddContactVC.didTouchUpInsideSaveContact: dogUUID must be set when persisting changes to server")
        }

        guard shouldPersistChangesToServer, let dogUUID else {
            if contactToUpdate == nil {
                delegate?.didAddContact(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, contact: contact)
            }
            else {
                delegate?.didUpdateContact(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, contact: contact)
            }
            HapticsManager.notification(.success)
            dismiss(animated: true)
            return
        }

        view.isUserInteractionEnabled = false
        saveButton.isLoading = true

        let completion: ([DogContact], RequestUtils.ResponseStatusType, HoundError?) -> Void = { [weak self] contacts, status, _ in
            guard let self, let createdOrUpdated = contacts.first else { return }
            self.view.isUserInteractionEnabled = true
            self.saveButton.isLoading = false
            guard status != .failureResponse else { return }
            if self.contactToUpdate == nil {
                self.delegate?.didAddContact(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, contact: createdOrUpdated)
            }
            else {
                self.delegate?.didUpdateContact(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, contact: createdOrUpdated)
            }
            HapticsManager.notification(.success)
            self.dismiss(animated: true)
        }

        if contactToUpdate == nil {
            DogContactRequest.create(
                dogUUID: dogUUID,
                dogContacts: [contact],
                errorAlert: .automaticallyAlertOnlyForFailure,
                completionHandler: completion
            )
        }
        else {
            DogContactRequest.update(
                dogUUID: dogUUID,
                dogContacts: [contact],
                errorAlert: .automaticallyAlertOnlyForFailure,
                completionHandler: completion
            )
        }
    }

    @objc private func didTouchUpInsideRemoveContact(_: Any) {
        guard let contactToUpdate else { return }

        if shouldPersistChangesToServer, dogUUID == nil {
            HoundLogger.UI.controllers.error("DogsAddContactVC.didTouchUpInsideRemoveContact: dogUUID must be set when persisting changes to server")
        }

        guard shouldPersistChangesToServer, let dogUUID else {
            delegate?.didRemoveContact(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, contactUUID: contactToUpdate.contactUUID)
            HapticsManager.notification(.warning)
            dismiss(animated: true)
            return
        }

        view.isUserInteractionEnabled = false
        saveButton.isLoading = true

        DogContactRequest.delete(dogUUID: dogUUID, contactUUIDs: [contactToUpdate.contactUUID], errorAlert: .automaticallyAlertOnlyForFailure) { [weak self] status, _ in
            guard let self else { return }
            self.view.isUserInteractionEnabled = true
            self.saveButton.isLoading = false
            guard status != .failureResponse else { return }
            self.delegate?.didRemoveContact(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, contactUUID: contactToUpdate.contactUUID)
            HapticsManager.notification(.warning)
            self.dismiss(animated: true)
        }
    }

    @objc private func didTouchUpInsideBack(_: Any) {
        dismiss(animated: true)
    }

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()
        view.addSubview(saveButton)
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
            make.leading.equalTo(containerView.snp.leading)
            make.trailing.equalTo(containerView.snp.trailing)
            make.bottom.equalTo(containerView.snp.bottom)
        }

        saveButton.snp.makeConstraints { make in
            make.trailing.equalTo(view.safeAreaLayoutGuide.snp.trailing).inset(Constant.Constraint.Spacing.absoluteCircleHoriInset)
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.largeHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.largeMaxHeight)
            make.width.equalTo(saveButton.snp.height)
        }

        backButton.snp.makeConstraints { make in
            make.leading.equalTo(view.safeAreaLayoutGuide.snp.leading).offset(Constant.Constraint.Spacing.absoluteCircleHoriInset)
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.largeHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.largeMaxHeight)
            make.width.equalTo(backButton.snp.height)
        }
    }
}

// MARK: - PresentationQueueExclusive

extension DogsAddContactVC: PresentationQueueExclusive {}
