//
//  SettingsNotifsAlarmsVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 11/24/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class SettingsNotifsAlarmsVC: HoundViewController,
    UITableViewDelegate,
    UITableViewDataSource,
    HoundDropDownDataSource,
    HoundDropDownManagerDelegate {
    // MARK: - Properties

    private lazy var tableView = {
        let tableView = HoundTableView(style: .grouped)
        tableView.backgroundColor = .systemBackground
        tableView.delegate = self
        tableView.dataSource = self

        for settingsNotifsTVCReuseIdentifier in settingsNotifsCategoriesTVCReuseIdentifiers {
            switch settingsNotifsTVCReuseIdentifier {
            case SettingsNotifsAlarmsLoudNotificationsTVC.reuseIdentifier:
                tableView.register(SettingsNotifsAlarmsLoudNotificationsTVC.self, forCellReuseIdentifier: SettingsNotifsAlarmsLoudNotificationsTVC.reuseIdentifier)
            case SettingsNotifsAlarmsSnoozeLengthTVC.reuseIdentifier:
                tableView.register(SettingsNotifsAlarmsSnoozeLengthTVC.self, forCellReuseIdentifier: SettingsNotifsAlarmsSnoozeLengthTVC.reuseIdentifier)
            case SettingsNotifsAlarmsNotificationSoundsTVC.reuseIdentifier:
                tableView.register(SettingsNotifsAlarmsNotificationSoundsTVC.self, forCellReuseIdentifier: SettingsNotifsAlarmsNotificationSoundsTVC.reuseIdentifier)
            default: fatalError("You must register all table view cells")
            }
        }

        return tableView
    }()

    private let settingsNotifsCategoriesTVCReuseIdentifiers = [
        SettingsNotifsAlarmsLoudNotificationsTVC.reuseIdentifier,
        SettingsNotifsAlarmsSnoozeLengthTVC.reuseIdentifier,
        SettingsNotifsAlarmsNotificationSoundsTVC.reuseIdentifier
    ]

    private lazy var dropDownManager = HoundDropDownManager<SettingsNotifsAlarmsDropDownTypes>(rootView: view, dataSource: self, delegate: self)

    // MARK: - Main

    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true
        let didTapScreenGesture = UITapGestureRecognizer(target: self, action: #selector(didTapScreen(sender:)))
        didTapScreenGesture.delegate = self
        didTapScreenGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(didTapScreenGesture)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        AudioManager.shared.stopAudio()
    }

    // MARK: - Functions

    func synchronizeAllIsEnabled() {
        for index in settingsNotifsCategoriesTVCReuseIdentifiers.indices {
            let indexPath = IndexPath(row: index, section: 0)
            tableView.reloadRows(at: [indexPath], with: .fade)
        }
    }

    func synchronizeAllValues(animated _: Bool) {
        synchronizeAllIsEnabled()
        for index in settingsNotifsCategoriesTVCReuseIdentifiers.indices {
            let indexPath = IndexPath(row: index, section: 0)
            tableView.reloadRows(at: [indexPath], with: .fade)
        }
    }

    // MARK: - Table View Data Source

    func numberOfSections(in _: UITableView) -> Int {
        1
    }

    func tableView(_: UITableView, numberOfRowsInSection _: Int) -> Int {
        return settingsNotifsCategoriesTVCReuseIdentifiers.count
    }

    func tableView(_: UITableView, viewForHeaderInSection _: Int) -> UIView? {
        let headerView = HoundTVViewPageHeaderFooterView()
        headerView.setup(title: "Alarms")
        return headerView
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard indexPath.row < settingsNotifsCategoriesTVCReuseIdentifiers.count else {
            return HoundTableViewCell()
        }
        let identifier = settingsNotifsCategoriesTVCReuseIdentifiers[indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: identifier, for: indexPath)
        if let soundCell = cell as? SettingsNotifsAlarmsNotificationSoundsTVC {
            soundCell.configure(dropDownManager: dropDownManager, delegate: self)
        }
        return cell
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBackground
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        view.addSubview(tableView)
    }

    override func setupConstraints() {
        super.setupConstraints()
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }

    // MARK: - HoundDropDownManagerDelegate

    @objc func didTapScreen(sender: UITapGestureRecognizer) {
        dropDownManager.hideDropDownIfNotTapped(sender: sender)
    }

    func willShowDropDown(_ identifier: any HoundDropDownType, animated: Bool) {
        guard let type = identifier as? SettingsNotifsAlarmsDropDownTypes else { return }
        switch type {
        case .notificationSound:
            let rows = min(6.5, CGFloat(NotificationSound.allCases.count))
            dropDownManager.show(identifier: .notificationSound, numberOfRowsToShow: rows, animated: animated)
        }
    }

    // MARK: - HoundDropDownDataSource

    func setupCellForDropDown(cell: HoundDropDownTVC, indexPath: IndexPath, identifier: any HoundDropDownType) {
        guard let type = identifier as? SettingsNotifsAlarmsDropDownTypes else { return }
        switch type {
        case .notificationSound:
            let sound = NotificationSound.allCases[indexPath.row]
            cell.label.text = sound == .radar ? "Radar (Default)" : sound.rawValue
            cell.setCustomSelected(sound == UserConfiguration.notificationSound, animated: false)
        }
    }

    func numberOfRows(section _: Int, identifier: any HoundDropDownType) -> Int {
        guard let type = identifier as? SettingsNotifsAlarmsDropDownTypes else { return 0 }
        switch type {
        case .notificationSound:
            return NotificationSound.allCases.count
        }
    }

    func numberOfSections(identifier _: any HoundDropDownType) -> Int {
        1
    }

    func selectItemInDropDown(indexPath: IndexPath, identifier: any HoundDropDownType) {
        guard let type = identifier as? SettingsNotifsAlarmsDropDownTypes else { return }
        switch type {
        case .notificationSound:
            guard let dropDown = dropDownManager.dropDown(for: .notificationSound),
                  let cell = dropDown.dropDownTableView?.cellForRow(at: indexPath) as? HoundDropDownTVC else { return }

            let selectedSound = NotificationSound.allCases[indexPath.row]

            AudioManager.shared.stopAudio()
            AudioManager.shared.playAudio(audioPath: "\(selectedSound.rawValue.lowercased())", numberOfLoops: 0)

            cell.setCustomSelected(true, animated: true)

            guard selectedSound != UserConfiguration.notificationSound else {
                return
            }

            let beforeUpdate = UserConfiguration.notificationSound
            UserConfiguration.notificationSound = selectedSound

            dropDown.hideDropDown(animated: true)

            let body: JSONRequestBody = [Constant.Key.userConfigurationNotificationSound.rawValue: .string(UserConfiguration.notificationSound.rawValue)]

            UserRequest.update(
                body: body,
                errorAlert: .automaticallyAlertOnlyForFailure
            ) { responseStatus, _ in
                guard responseStatus != .failureResponse else {
                    UserConfiguration.notificationSound = beforeUpdate
                    let indexPath = IndexPath(row: self.settingsNotifsCategoriesTVCReuseIdentifiers.firstIndex(of: SettingsNotifsAlarmsNotificationSoundsTVC.reuseIdentifier) ?? 0, section: 0)
                    self.tableView.reloadRows(at: [indexPath], with: .none)
                    return
                }
            }

            let indexPath = IndexPath(row: settingsNotifsCategoriesTVCReuseIdentifiers.firstIndex(of: SettingsNotifsAlarmsNotificationSoundsTVC.reuseIdentifier) ?? 0, section: 0)
            tableView.reloadRows(at: [indexPath], with: .none)
        }
    }

    func firstSelectedIndexPath(identifier: any HoundDropDownType) -> IndexPath? {
        guard let type = identifier as? SettingsNotifsAlarmsDropDownTypes else { return nil }
        switch type {
        case .notificationSound:
            if let idx = NotificationSound.allCases.firstIndex(of: UserConfiguration.notificationSound) {
                return IndexPath(row: idx, section: 0)
            }
            return nil
        }
    }
}

// MARK: - PresentationQueueExclusive

extension SettingsNotifsAlarmsVC: PresentationQueueExclusive {}
