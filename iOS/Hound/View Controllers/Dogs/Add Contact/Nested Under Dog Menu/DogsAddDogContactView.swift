//
//  DogsAddDogContactView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol DogsAddDogContactViewDelegate: AnyObject {
    func shouldOpenContactType(contactType: DogContactType, contacts: [DogContact])
    func didUpdateContactCount()
}

final class DogsAddDogContactView: HoundView, UITableViewDataSource, UITableViewDelegate {
    // MARK: - Elements

    private lazy var tableView: HoundTableView = {
        let tableView = HoundTableView()
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(DogsAddDogContactTypeTVC.self, forCellReuseIdentifier: DogsAddDogContactTypeTVC.reuseIdentifier)
        tableView.isScrollEnabled = false
        tableView.shouldAutomaticallyAdjustHeight = true
        return tableView
    }()

    // MARK: - Properties

    private weak var delegate: DogsAddDogContactViewDelegate?

    private(set) var contactManager: DogContactManager = .init()
    private(set) var initialContactManager: DogContactManager = .init()
    private var isSettingInitialValues: Bool = false

    var didUpdateInitialValues: Bool {
        if initialContactManager.dogContacts.count != contactManager.dogContacts.count { return true }
        for contact in initialContactManager.dogContacts where contactManager.dogContacts.first(where: { $0.contactUUID == contact.contactUUID && $0 == contact }) == nil {
            return true
        }
        return false
    }

    var didUpdateInitialValuesHandler: (() -> Void)?

    // MARK: - Setup

    func setup(delegate: DogsAddDogContactViewDelegate, contactManager: DogContactManager?) {
        isSettingInitialValues = true
        defer { isSettingInitialValues = false }

        self.delegate = delegate
        self.contactManager = (contactManager?.copy() as? DogContactManager) ?? DogContactManager()
        initialContactManager = (contactManager?.copy() as? DogContactManager) ?? DogContactManager()
        tableView.reloadData()
    }

    // MARK: - Functions

    func didAddContact(contact: DogContact) {
        contactManager.addContact(contact: contact)
        tableView.reloadData()
        delegate?.didUpdateContactCount()
        notifyDidUpdateInitialValuesIfNeeded()
    }

    func didUpdateContact(contact: DogContact) {
        contactManager.addContact(contact: contact)
        tableView.reloadData()
        delegate?.didUpdateContactCount()
        notifyDidUpdateInitialValuesIfNeeded()
    }

    func didRemoveContact(contactUUID: UUID) {
        contactManager.removeContact(contactUUID: contactUUID)
        tableView.reloadData()
        delegate?.didUpdateContactCount()
        notifyDidUpdateInitialValuesIfNeeded()
    }

    // MARK: - Table View Data Source

    func numberOfSections(in _: UITableView) -> Int {
        return GlobalTypes.shared.dogContactTypes.count
    }

    func tableView(_: UITableView, numberOfRowsInSection _: Int) -> Int {
        return 1
    }

    func tableView(_ tableView: UITableView, heightForFooterInSection section: Int) -> CGFloat {
        let lastSection = GlobalTypes.shared.dogContactTypes.count - 1
        return section == lastSection ? 0 : Constant.Constraint.Spacing.contentTallIntraVert
    }

    func tableView(_: UITableView, viewForFooterInSection section: Int) -> UIView? {
        let lastSection = GlobalTypes.shared.dogContactTypes.count - 1
        guard section != lastSection else { return nil }
        let footer = HoundTVHeaderFooterView()
        return footer
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: DogsAddDogContactTypeTVC.reuseIdentifier, for: indexPath)
        if let casted = cell as? DogsAddDogContactTypeTVC {
            let type = GlobalTypes.shared.dogContactTypes[indexPath.section]
            let contactsForType = contactManager.dogContacts.filter { $0.contactTypeId == type.contactTypeId }
            let count = contactsForType.count
            let needsSync = contactsForType.contains { $0.offlineModeComponents.needsSyncedWithHoundServer }
            casted.setup(contactType: type, count: count, needsSync: needsSync)
            casted.containerView.roundedCorners = .all
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let type = GlobalTypes.shared.dogContactTypes[indexPath.section]
        let contacts = contactManager.dogContacts.filter { $0.contactTypeId == type.contactTypeId }
        delegate?.shouldOpenContactType(contactType: type, contacts: contacts)
    }

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()
        addSubview(tableView)
    }

    override func setupConstraints() {
        super.setupConstraints()
        tableView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }

    private func notifyDidUpdateInitialValuesIfNeeded() {
        guard isSettingInitialValues == false else { return }
        didUpdateInitialValuesHandler?()
    }
}
