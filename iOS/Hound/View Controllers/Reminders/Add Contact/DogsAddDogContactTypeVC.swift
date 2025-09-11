//
//  DogsAddDogContactTypeVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol DogsAddDogContactTypeVCDelegate: AnyObject {
    func didAddContact(sender: Sender, dogUUID: UUID?, contact: DogContact)
    func didUpdateContact(sender: Sender, dogUUID: UUID?, contact: DogContact)
    func didRemoveContact(sender: Sender, dogUUID: UUID?, contactUUID: UUID)
}

final class DogsAddDogContactTypeVC: HoundScrollViewController, UITableViewDataSource, UITableViewDelegate, DogsAddContactVCDelegate {

    // MARK: - Elements
    
    private lazy var editPageHeaderView: HoundEditPageHeaderView = {
        let view = HoundEditPageHeaderView(huggingPriority: 330, compressionResistancePriority: 330)
        view.isTrailingButtonEnabled = false
        return view
    }()
    
    private lazy var tableView: HoundTableView = {
        let tableView = HoundTableView()
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(DogsAddDogContactTVC.self, forCellReuseIdentifier: DogsAddDogContactTVC.reuseIdentifier)
        tableView.isScrollEnabled = false
        tableView.shouldAutomaticallyAdjustHeight = true
        tableView.emptyStateEnabled = true
        tableView.emptyStateMessage = "No contacts yet..."
        return tableView
    }()
    
    private lazy var addContactButton: HoundButton = {
        let button = HoundButton(huggingPriority: 350, compressionResistancePriority: 350)
        button.setImage(UIImage(systemName: "plus.circle.fill"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .systemBackground))
        button.addTarget(self, action: #selector(didTouchUpInsideAddContact), for: .touchUpInside)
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
    
    private weak var delegate: DogsAddDogContactTypeVCDelegate?
    private var dogUUID: UUID?
    private var contactType: DogContactType?
    private var contacts: [DogContact] = []

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()

        let addButtonTop = addContactButton.convert(addContactButton.bounds, to: view).minY
        let backButtonTop = backButton.convert(backButton.bounds, to: view).minY
        let buttonTop = min(addButtonTop, backButtonTop)
        let distanceFromBottom = view.bounds.height - buttonTop
        let minInset = distanceFromBottom + Constant.Constraint.Spacing.absoluteVertInset
        let oldBottomInset = scrollView.contentInset.bottom
        let newBottomInset = max(oldBottomInset, minInset)
        if oldBottomInset != newBottomInset {
            scrollView.contentInset.bottom = newBottomInset
        }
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
    }

    // MARK: - Setup
    
    func setup(delegate: DogsAddDogContactTypeVCDelegate, dogUUID: UUID?, contactType: DogContactType, contacts: [DogContact]) {
        self.delegate = delegate
        self.dogUUID = dogUUID
        self.contactType = contactType
        self.contacts = contacts.sorted()
        
        editPageHeaderView.setTitle(contactType.readableValue)
        tableView.reloadData()
    }
    
    // MARK: - Functions
    
    @objc private func didTouchUpInsideBack(_: Any) {
        dismiss(animated: true)
    }
    
    @objc private func didTouchUpInsideAddContact(_: Any) {
        guard let contactType else { return }
        let vc = DogsAddContactVC()
        vc.setup(delegate: self, dogUUID: dogUUID, contactType: contactType, contactToUpdate: nil)
        PresentationManager.enqueueViewController(vc)
    }
    
    // MARK: - DogsAddContactVCDelegate
    
    func didAddContact(sender: Sender, dogUUID: UUID?, contact: DogContact) {
        contacts.append(contact)
        contacts.sort()
        tableView.reloadData()
        delegate?.didAddContact(sender: sender, dogUUID: dogUUID, contact: contact)
    }
    
    func didUpdateContact(sender: Sender, dogUUID: UUID?, contact: DogContact) {
        if let index = contacts.firstIndex(where: { $0.contactUUID == contact.contactUUID }) {
            contacts[index] = contact
            tableView.reloadRows(at: [IndexPath(row: index, section: 0)], with: .automatic)
        }
        delegate?.didUpdateContact(sender: sender, dogUUID: dogUUID, contact: contact)
    }
    
    func didRemoveContact(sender: Sender, dogUUID: UUID?, contactUUID: UUID) {
        if let index = contacts.firstIndex(where: { $0.contactUUID == contactUUID }) {
            contacts.remove(at: index)
            tableView.deleteRows(at: [IndexPath(row: index, section: 0)], with: .automatic)
        }
        delegate?.didRemoveContact(sender: sender, dogUUID: dogUUID, contactUUID: contactUUID)
    }
    
    // MARK: - Table View Data Source
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return contacts.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: DogsAddDogContactTVC.reuseIdentifier, for: indexPath)
        if let casted = cell as? DogsAddDogContactTVC {
            casted.setup(contact: contacts[indexPath.row])
            casted.containerView.roundCorners(setCorners: .all)
        }
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard let dogUUID, let contactType else { return }
        let contact = contacts[indexPath.row]
        let vc = DogsAddContactVC()
        vc.setup(delegate: self, dogUUID: dogUUID, contactType: contactType, contactToUpdate: contact)
        PresentationManager.enqueueViewController(vc)
    }
    
    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete else { return }
        let contact = contacts[indexPath.row]
        
        let removeConfirmation = HoundAlertController(
            title: "Delete \(contact.contactName)",
            message: "Are you sure you want to delete \(contact.contactName)?"
        )
        
        let removeAction = HoundAlertController.Action(title: "Delete", style: .destructive) { [weak self] _ in
            guard let self = self else { return }
            if let dogUUID = self.dogUUID {
                DogContactRequest.delete(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dogUUID, contactUUIDs: [contact.contactUUID]) { status, _ in
                    guard status != .failureResponse else { return }
                    self.contacts.remove(at: indexPath.row)
                    self.tableView.deleteRows(at: [indexPath], with: .fade)
                    self.delegate?.didRemoveContact(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, contactUUID: contact.contactUUID)
                }
            }
            else {
                self.contacts.remove(at: indexPath.row)
                self.tableView.deleteRows(at: [indexPath], with: .fade)
                self.delegate?.didRemoveContact(sender: Sender(source: self, lastLocation: self), dogUUID: nil, contactUUID: contact.contactUUID)
            }
        }
        
        let cancelAction = HoundAlertController.Action(title: "Cancel", style: .cancel, handler: nil)
        removeConfirmation.addAction(removeAction)
        removeConfirmation.addAction(cancelAction)
        PresentationManager.enqueueViewController(removeConfirmation)
    }
    
    func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        return true
    }
    
    func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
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
        view.addSubview(addContactButton)
        view.addSubview(backButton)
        containerView.addSubview(editPageHeaderView)
        containerView.addSubview(tableView)
    }
    
    override func setupConstraints() {
        super.setupConstraints()
        
        editPageHeaderView.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.top)
            make.leading.equalTo(containerView.snp.leading)
            make.trailing.equalTo(containerView.snp.trailing)
        }
        
        tableView.snp.makeConstraints { make in
            make.top.equalTo(editPageHeaderView.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.leading.equalTo(containerView.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(containerView.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(containerView.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
        }

        addContactButton.snp.makeConstraints { make in
            make.trailing.equalTo(view.safeAreaLayoutGuide.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.largeHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.largeMaxHeight)
            make.width.equalTo(addContactButton.snp.height)
        }

        backButton.snp.makeConstraints { make in
            make.leading.equalTo(view.safeAreaLayoutGuide.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.largeHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.largeMaxHeight)
            make.width.equalTo(backButton.snp.height)
        }
    }
}
