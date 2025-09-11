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
    
    private lazy var pageHeaderView: HoundPageSheetHeaderView = {
           let view = HoundPageSheetHeaderView(huggingPriority: 330, compressionResistancePriority: 330)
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
        button.titleLabel?.font = Constant.Visual.Font.regularButton
               button.applyStyle(.buttonDefault)
        button.addTarget(self, action: #selector(didTouchUpInsideAddContact), for: .touchUpInside)
        return button
    }()
    
    // MARK: - Properties
    
    private weak var delegate: DogsAddDogContactTypeVCDelegate?
    private var dogUUID: UUID?
    private var contactType: DogContactType?
    private var contacts: [DogContact] = []
    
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
        
        pageHeaderView.pageHeaderLabel.text = contactType.readableValue
                addContactButton.setTitle("Add \(contactType.readableValue)", for: .normal)
        tableView.reloadData()
    }
    
    // MARK: - Functions
    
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
            tableView.reloadSections([index], with: .automatic)
        }
        delegate?.didUpdateContact(sender: sender, dogUUID: dogUUID, contact: contact)
    }

    func didRemoveContact(sender: Sender, dogUUID: UUID?, contactUUID: UUID) {
        if let index = contacts.firstIndex(where: { $0.contactUUID == contactUUID }) {
            contacts.remove(at: index)
            tableView.deleteSections([index], with: .automatic)
        }
        delegate?.didRemoveContact(sender: sender, dogUUID: dogUUID, contactUUID: contactUUID)
    }
    
    // MARK: - Table View Data Source
    
    func numberOfSections(in _: UITableView) -> Int {
        return contacts.count
    }

    func tableView(_: UITableView, numberOfRowsInSection _: Int) -> Int {
        return 1
    }

    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        let lastSection = contacts.count - 1
        return section == lastSection ? 0 : Constant.Constraint.Spacing.contentTallIntraVert
    }

    func tableView(_: UITableView, viewForFooterInSection section: Int) -> UIView? {
        let lastSection = contacts.count - 1
        guard section != lastSection else { return nil }
        let footer = HoundHeaderFooterView()
        return footer
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: DogsAddDogContactTVC.reuseIdentifier, for: indexPath)
        if let casted = cell as? DogsAddDogContactTVC {
            casted.setup(contact: contacts[indexPath.section])
            casted.containerView.roundCorners(setCorners: .all)
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard let dogUUID, let contactType else { return }
        let contact = contacts[indexPath.section]
        let vc = DogsAddContactVC()
        vc.setup(delegate: self, dogUUID: dogUUID, contactType: contactType, contactToUpdate: contact)
        PresentationManager.enqueueViewController(vc)
    }

    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete else { return }
        let contact = contacts[indexPath.section]
        
        let removeConfirmation = HoundAlertController(
            title: "Delete \(contact.contactName)",
            message: "Are you sure you want to delete \(contact.contactName)?"
        )
        
        let removeAction = HoundAlertController.Action(title: "Delete", style: .destructive) { [weak self] _ in
            guard let self = self else { return }
            if let dogUUID = self.dogUUID {
                DogContactRequest.delete(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dogUUID, contactUUIDs: [contact.contactUUID]) { status, _ in
                    guard status != .failureResponse else { return }
                    self.contacts.remove(at: indexPath.section)
                    self.tableView.deleteSections([indexPath.section], with: .fade)
                    self.delegate?.didRemoveContact(sender: Sender(source: self, lastLocation: self), dogUUID: dogUUID, contactUUID: contact.contactUUID)
                }
            }
            else {
                self.contacts.remove(at: indexPath.section)
                self.tableView.deleteSections([indexPath.section], with: .fade)
                self.delegate?.didRemoveContact(sender: Sender(source: self, lastLocation: self), dogUUID: nil, contactUUID: contact.contactUUID)
            }
        }
        
        let cancelAction = HoundAlertController.Action(title: "Cancel", style: .cancel, handler: nil)
        removeConfirmation.addAction(removeAction)
        removeConfirmation.addAction(cancelAction)
        PresentationManager.enqueueViewController(removeConfirmation)
    }
    
    func tableView(_: UITableView, canEditRowAt _: IndexPath) -> Bool {
        return contacts.isEmpty == false
    }

    func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        guard contacts.isEmpty == false else { return nil }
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
        containerView.addSubview(pageHeaderView)
        containerView.addSubview(tableView)
    }
    
    override func setupConstraints() {
        super.setupConstraints()
        
        pageHeaderView.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.top)
            make.leading.equalTo(containerView.snp.leading)
            make.trailing.equalTo(containerView.snp.trailing)
        }
        
        tableView.snp.makeConstraints { make in
            make.top.equalTo(pageHeaderView.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
                        make.leading.equalTo(containerView.snp.leading)
                        make.trailing.equalTo(containerView.snp.trailing)
            make.bottom.equalTo(containerView.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
        }

        addContactButton.snp.makeConstraints { make in
            make.leading.equalTo(view.safeAreaLayoutGuide.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(view.safeAreaLayoutGuide.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }
    }
}
