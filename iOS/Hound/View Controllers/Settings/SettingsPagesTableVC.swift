//
//  SettingsPagesTableVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/5/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import StoreKit
import UIKit

protocol SettingsPagesTableVCDelegate: AnyObject {
    func didUpdateDogManager(sender: Sender, dogManager: DogManager)
}

final class SettingsPagesTableVC: HoundTableViewController, SettingsAccountVCDelegate, SettingsGenerationVCDelegate, FamilyUpgradeIntroductionVCDelegate {
    // MARK: - SettingsAccountVCDelegate
    
    func didUpdateDogManager(sender: Sender, dogManager: DogManager) {
        delegate?.didUpdateDogManager(sender: Sender(source: sender, lastLocation: self), dogManager: dogManager)
    }
    
    // MARK: - FamilyUpgradeIntroductionVCDelegate
    
    func didTouchUpInsideUpgrade() {
        guard UserInformation.isUserFamilyHead else {
            Constant.Error.InAppPurchaseError.purchasePermission.error().alert()
            return
        }
        
        SettingsSubscriptionVC.fetchProductsThenGetViewController { vc in
            guard let vc else {
                // Error message automatically handled
                return
            }
            
            PresentationManager.enqueueViewController(vc)
        }
    }
    
    // MARK: - Properties

    private weak var delegate: SettingsPagesTableVCDelegate?

    private var dogManager: DogManager = .init()

    private let devToolsCode = "dev"
    private let devToolsWarningMessage = "Do NOT use Hound's Development Tools unless you are debugging Hound. These tools can change or delete data and may cause the app to misbehave"

    private lazy var secretTapGesture: UITapGestureRecognizer = {
        let gesture = UITapGestureRecognizer(target: self, action: #selector(promptForDevTools))
        gesture.numberOfTapsRequired = 5
        gesture.cancelsTouchesInView = false
        return gesture
    }()
    
    // MARK: - Main
    
    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true

        tableView.register(SettingsPagesTVC.self, forCellReuseIdentifier: SettingsPagesTVC.reuseIdentifier)
        tableView.contentInset.top = Constant.Constraint.Spacing.absoluteVertInset
        tableView.contentInset.bottom = Constant.Constraint.Spacing.absoluteVertInset

        view.addGestureRecognizer(secretTapGesture)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        if LocalConfiguration.localHasCompletedFamilyUpgradeIntroductionViewController == false, FamilyInformation.familyActiveSubscription.productId == Subscription.Default.productId {
            let vc = FamilyUpgradeIntroductionVC()
            vc.setup(delegate: self)
            PresentationManager.enqueueViewController(vc)
        }
    }

    @objc private func promptForDevTools() {
        guard LocalConfiguration.localDevToolsUnlocked == false else {
            return
        }
        
        var codeTextField: HoundTextField?
        let alert = HoundAlertController(title: "Dev Tools", message: devToolsWarningMessage)
        alert.addTextField { textField in
            textField.placeholder = "Enter code..."
            textField.autocapitalizationType = .none
            textField.autocorrectionType = .no
            textField.textContentType = .oneTimeCode
            codeTextField = textField
        }

        let unlockAction = HoundAlertController.Action(title: "Unlock", style: .default) { [weak self] _ in
            guard let self else { return }
            if codeTextField?.text?.lowercased() == self.devToolsCode.lowercased() {
                LocalConfiguration.localDevToolsUnlocked = true
                self.tableView.reloadData()
            }
        }

        let cancelAction = HoundAlertController.Action(title: "Cancel", style: .cancel, handler: nil)
        alert.addAction(unlockAction)
        alert.addAction(cancelAction)

        PresentationManager.enqueueViewController(alert)
    }
    
    // MARK: - Setup
    
    func setup(delegate: SettingsPagesTableVCDelegate) {
        self.delegate = delegate
    }

    func setDogManager(sender _: Sender, dogManager: DogManager) {
        self.dogManager = dogManager
    }
    
    // MARK: - Table View Data Source
    
    private func pages(for section: SettingsSection) -> [SettingsPages] {
        SettingsPages.allCases.filter { $0.section == section && $0.isVisible }
    }

    private var visibleSections: [SettingsSection] {
        SettingsSection.allCases.filter { !pages(for: $0).isEmpty }
    }

    override func numberOfSections(in _: UITableView) -> Int {
        visibleSections.count
    }

    override func tableView(_: UITableView, numberOfRowsInSection section: Int) -> Int {
        let sectionEnum = visibleSections[section]
        return pages(for: sectionEnum).count
    }

    override func tableView(_: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let headerView = HoundTableHeaderFooterView()
        let sectionEnum = visibleSections[section]
        headerView.setTitle(sectionEnum.title)
        return headerView
    }
    
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let sectionEnum = visibleSections[indexPath.section]
        let sectionPages = pages(for: sectionEnum)
        guard let settingsPage = sectionPages[safe: indexPath.row] else {
            return HoundTableViewCell()
        }
        
        let settingsPagesTableViewCell = tableView.dequeueReusableCell(withIdentifier: SettingsPagesTVC.reuseIdentifier, for: indexPath) as? SettingsPagesTVC
        
        guard let settingsPagesTableViewCell else {
            return HoundTableViewCell()
        }
        
        settingsPagesTableViewCell.setup(page: settingsPage)
        
        if sectionPages.count == 1 {
            settingsPagesTableViewCell.containerView.roundCorners(setCorners: .all)
        }
        else if indexPath.row == 0 {
            settingsPagesTableViewCell.containerView.roundCorners(setCorners: .top)
        }
        else if indexPath.row == sectionPages.count - 1 {
            settingsPagesTableViewCell.containerView.roundCorners(setCorners: .bottom)
        }
        else {
            settingsPagesTableViewCell.containerView.roundCorners(setCorners: .none)
        }
        
        return settingsPagesTableViewCell
    }
    
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let sectionEnum = visibleSections[indexPath.section]
        let page = pages(for: sectionEnum)[indexPath.row]
        
        switch page {
        case .account:
            let vc = SettingsAccountVC()
            vc.setup(delegate: self)
            PresentationManager.enqueueViewController(vc)
        case .family:
            let vc = SettingsFamilyVC()
            PresentationManager.enqueueViewController(vc)
        case .subscription:
            guard UserInformation.isUserFamilyHead else {
                Constant.Error.InAppPurchaseError.purchasePermission.error().alert()
                return
            }
            
            SettingsSubscriptionVC.fetchProductsThenGetViewController { vc in
                guard let vc else {
                    // Error message automatically handled
                    return
                }
                
                PresentationManager.enqueueViewController(vc)
            }
        case .appearance:
            let vc = SettingsAppearanceVC()
            PresentationManager.enqueueViewController(vc)
        case .notifications:
            let vc = SettingsNotifsVC()
            PresentationManager.enqueueViewController(vc)
        case .logs:
            let vc = SettingsLogsVC()
            PresentationManager.enqueueViewController(vc)
        case .generation:
            let vc = SettingsGenerationVC()
            vc.setup(dogManager: dogManager, delegate: self)
            PresentationManager.enqueueViewController(vc)
        case .exportLogs:
            let vc = LogsExportVC()
            PresentationManager.enqueueViewController(vc)
        case .website, .support, .eula, .privacyPolicy, .termsAndConditions:
            if let url = page.url {
                UIApplication.shared.open(url)
            }
        case .feedback:
            let vc = SurveyAppExperienceVC()
            PresentationManager.enqueueViewController(vc)
        case .about:
            let vc = SettingsAboutVC()
            PresentationManager.enqueueViewController(vc)
        case .releaseNotes:
            let vc = ReleaseNotesVC()
            vc.setup(version: AppVersion.current)
            PresentationManager.enqueueViewController(vc)
        }
    }
    
    // MARK: - Setup Elements
    
    override func setupGeneratedViews() {
        tableView.backgroundColor = UIColor.secondarySystemBackground
        
        super.setupGeneratedViews()
    }
    
    override func addSubViews() {
        super.addSubViews()
    }
    
    override func setupConstraints() {
        super.setupConstraints()
    }
}
