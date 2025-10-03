//
//  SettingsViewControllersVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 10/2/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class SettingsViewControllersVC: HoundScrollViewController {
    private enum LocalConstant {
        static let descriptionText = "Do NOT use Hound's Development Tools unless you are debugging Hound. These actions overwrite local data and can create unstable states"
    }
    
    private struct ViewControllerEntry {
        let title: String
        let build: () -> UIViewController
    }
    
    // MARK: - Elements
    
    private let pageHeaderView: HoundViewPageHeaderView = {
        let view = HoundViewPageHeaderView()
        view.pageHeaderLabel.text = "View Controllers"
        view.isDescriptionEnabled = true
        view.pageDescriptionLabel.text = LocalConstant.descriptionText
        return view
    }()
    
    private lazy var buttonStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTallIntraVert
        return stack
    }()
    
    // MARK: - Properties
    
    private lazy var entries: [ViewControllerEntry] = {
        let entries: [ViewControllerEntry] = [
            .init(title: String(describing: AppVersionOutdatedVC.self), build: { AppVersionOutdatedVC() }),
            .init(title: String(describing: FamilyFullViewController.self), build: { FamilyFullViewController() }),
            .init(title: String(describing: FamilyUpgradeIntroductionVC.self), build: { FamilyUpgradeIntroductionVC() }),
            .init(title: String(describing: HoundIntroductionVC.self), build: { HoundIntroductionVC() }),
            .init(title: String(describing: LogLikesVC.self), build: { LogLikesVC() }),
            .init(title: String(describing: LogsExportVC.self), build: { LogsExportVC() }),
            .init(title: String(describing: LimitExceededViewController.self), build: { LimitExceededViewController() }),
            .init(title: String(describing: LimitTooLowViewController.self), build: { LimitTooLowViewController() }),
            .init(title: String(describing: RemindersIntroductionVC.self), build: { RemindersIntroductionVC() }),
            .init(title: String(describing: ReleaseNotesVC.self), build: { ReleaseNotesVC() }),
            .init(title: String(describing: ServerFamilyIntroductionVC.self), build: { ServerFamilyIntroductionVC() }),
            .init(title: String(describing: ServerLoginIntroductionVC.self), build: { ServerLoginIntroductionVC() }),
            .init(title: String(describing: ServerMissingNameVC.self), build: { ServerMissingNameVC() }),
            .init(title: String(describing: ServerSyncVC.self), build: { ServerSyncVC() }),
            .init(title: String(describing: SettingsSubscriptionCancelReasonVC.self), build: { SettingsSubscriptionCancelReasonVC() }),
            .init(title: String(describing: SettingsSubscriptionCancelSuggestionsVC.self), build: { SettingsSubscriptionCancelSuggestionsVC() }),
            .init(title: String(describing: SurveyAppExperienceVC.self), build: { SurveyAppExperienceVC() })
        ]
        return entries.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }()
    
    // MARK: - Main
    
    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
        modalPresentationStyle = .pageSheet
    }
    
    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true
        configureButtons()
    }
    
    // MARK: - Functions
    
    private func configureButtons() {
        for entry in entries {
            let button = HoundButton()
            button.staticCornerRadius = nil
            button.setTitle(entry.title, for: .normal)
            button.titleLabel?.font = Constant.Visual.Font.regularButton
            button.applyStyle(.buttonDefault)
            button.addAction(UIAction { _ in
                let viewController = entry.build()
                PresentationManager.enqueueViewController(viewController)
            }, for: .touchUpInside)
            
            buttonStack.addArrangedSubview(button)
            
            button.snp.makeConstraints { make in
                make.height.equalTo(view.snp.width)
                    .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                    .priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
            }
        }
    }
    
    // MARK: - Setup Elements
    
    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBackground
        super.setupGeneratedViews()
    }
    
    override func addSubViews() {
        super.addSubViews()
        containerView.addSubview(pageHeaderView)
        containerView.addSubview(buttonStack)
    }
    
    override func setupConstraints() {
        super.setupConstraints()
        
        pageHeaderView.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.top)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges)
        }
        
        buttonStack.snp.makeConstraints { make in
            make.top.equalTo(pageHeaderView.snp.bottom)
                .offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges)
                .inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(containerView.snp.bottom)
                .inset(Constant.Constraint.Spacing.absoluteVertInset)
        }
    }
}

// MARK: - PresentationQueueExclusive

extension SettingsViewControllersVC: PresentationQueueExclusive {}
