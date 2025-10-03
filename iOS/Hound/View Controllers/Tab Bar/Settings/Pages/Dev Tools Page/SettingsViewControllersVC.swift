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
        static let dismissAfterHeaderText = "Dismiss After"
        static let dismissAfterPlaceholderText = "Seconds"
        static let defaultDismissAfterSeconds: TimeInterval = 5.0
        static let minimumDismissAfterSeconds: TimeInterval = 0.0
        static let inactiveControlAlpha: CGFloat = 0.6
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

    private let dismissAfterHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        label.text = LocalConstant.dismissAfterHeaderText
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return label
    }()

    private lazy var dismissAfterSwitch: HoundSwitch = {
        let uiSwitch = HoundSwitch(huggingPriority: 260, compressionResistancePriority: 260)
        uiSwitch.isOn = false
        uiSwitch.addTarget(self, action: #selector(didToggleDismissAfterSwitch(_:)), for: .valueChanged)
        return uiSwitch
    }()

    private lazy var dismissAfterSecondsTextField: HoundTextField = {
        let textField = HoundTextField()
        textField.shouldInsetText = true
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
        textField.keyboardType = .decimalPad
        textField.placeholder = LocalConstant.dismissAfterPlaceholderText
        textField.delegate = self
        textField.addTarget(self, action: #selector(didEndEditingDismissAfterSecondsTextField(_:)), for: .editingDidEnd)
        return textField
    }()

    private lazy var buttonStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTallIntraVert
        return stack
    }()

    // MARK: - Properties

    private let dismissAfterNumberFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        return formatter
    }()

    private var dismissAfterSeconds: TimeInterval = LocalConstant.defaultDismissAfterSeconds
    private var dismissAfterWorkItem: DispatchWorkItem?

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
        updateDismissAfterSecondsTextFieldText()
        refreshDismissAfterControls()
    }

    // MARK: - Functions

    private func configureButtons() {
        for entry in entries {
            let button = HoundButton()
            button.staticCornerRadius = nil
            button.setTitle(entry.title, for: .normal)
            button.titleLabel?.font = Constant.Visual.Font.regularButton
            button.applyStyle(.buttonDefault)
            button.addAction(UIAction { [weak self] _ in
                guard let self else { return }
                self.present(entry: entry)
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

    private func present(entry: ViewControllerEntry) {
        view.endEditing(true)

        let viewController = entry.build()
        PresentationManager.enqueueViewController(viewController)
        handleDismissAfterIfNeeded(for: viewController)
    }

    private func handleDismissAfterIfNeeded(for viewController: UIViewController) {
        guard dismissAfterSwitch.isOn else { return }

        dismissAfterWorkItem?.cancel()

        let delay = max(dismissAfterSeconds, LocalConstant.minimumDismissAfterSeconds)
        let workItem = DispatchWorkItem { [weak self, weak viewController] in
            guard let viewController else { return }
            self?.dismissAfterWorkItem = nil
            viewController.dismiss(animated: true)
        }

        dismissAfterWorkItem = workItem

        if delay == 0.0 {
            DispatchQueue.main.async(execute: workItem)
            return
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: workItem)
    }

    private func refreshDismissAfterControls() {
        let alpha = dismissAfterSwitch.isOn ? 1.0 : LocalConstant.inactiveControlAlpha
        dismissAfterSecondsTextField.alpha = alpha
        dismissAfterSecondsTextField.isUserInteractionEnabled = true
    }

    private func updateDismissAfterSecondsTextFieldText() {
        let number = NSNumber(value: dismissAfterSeconds)
        let formatted = dismissAfterNumberFormatter.string(from: number) ?? String(dismissAfterSeconds)
        dismissAfterSecondsTextField.text = formatted
    }

    private func normalizedDismissAfterSeconds(from text: String?) -> TimeInterval? {
        guard let text else { return nil }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return nil }
        guard let value = TimeInterval(trimmed) else { return nil }
        guard value >= LocalConstant.minimumDismissAfterSeconds else { return nil }
        return value
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBackground
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()

        containerView.addSubview(pageHeaderView)

        containerView.addSubview(dismissAfterHeaderLabel)
        containerView.addSubview(dismissAfterSwitch)
        containerView.addSubview(dismissAfterSecondsTextField)

        containerView.addSubview(buttonStack)
    }

    override func setupConstraints() {
        super.setupConstraints()

        dismissAfterHeaderLabel.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.top)
            make.leading.equalTo(containerView.snp.leading)
                .offset(Constant.Constraint.Spacing.absoluteHoriInset)
        }

        dismissAfterSwitch.snp.makeConstraints { make in
            make.centerY.equalTo(dismissAfterHeaderLabel.snp.centerY)
            make.leading.equalTo(dismissAfterHeaderLabel.snp.trailing)
                .offset(Constant.Constraint.Spacing.contentIntraHori)
            make.trailing.equalTo(containerView.snp.trailing)
                .inset(Constant.Constraint.Spacing.absoluteHoriInset * 2.0)
        }

        dismissAfterSecondsTextField.snp.makeConstraints { make in
            make.top.equalTo(dismissAfterHeaderLabel.snp.bottom)
                .offset(Constant.Constraint.Spacing.contentIntraVert)
            make.leading.equalTo(containerView.snp.leading)
                .offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(containerView.snp.trailing)
                .inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        pageHeaderView.snp.makeConstraints { make in
            make.top.equalTo(dismissAfterSecondsTextField.snp.bottom)
                .offset(Constant.Constraint.Spacing.contentSectionVert)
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

    @objc private func didToggleDismissAfterSwitch(_ sender: UISwitch) {
        if sender.isOn == false {
            dismissAfterWorkItem?.cancel()
            dismissAfterWorkItem = nil
        }
        refreshDismissAfterControls()
    }

    @objc private func didEndEditingDismissAfterSecondsTextField(_ sender: UITextField) {
        guard sender === dismissAfterSecondsTextField else { return }

        let updatedSeconds = normalizedDismissAfterSeconds(from: sender.text) ?? LocalConstant.defaultDismissAfterSeconds
        dismissAfterSeconds = updatedSeconds
        updateDismissAfterSecondsTextFieldText()
    }

    deinit {
        dismissAfterWorkItem?.cancel()
    }
}

extension SettingsViewControllersVC: UITextFieldDelegate {
    func textField(
        _ textField: UITextField,
        shouldChangeCharactersIn range: NSRange,
        replacementString string: String
    ) -> Bool {
        guard textField === dismissAfterSecondsTextField else { return true }

        guard string.isEmpty == false else { return true }

        let allowedCharacters = CharacterSet(charactersIn: "0123456789.")
        guard string.rangeOfCharacter(from: allowedCharacters.inverted) == nil else { return false }

        let currentText = textField.text ?? ""
        let prospectiveText = (currentText as NSString).replacingCharacters(in: range, with: string)
        return prospectiveText.components(separatedBy: ".").count <= 2
    }
}

// MARK: - PresentationQueueExclusive

extension SettingsViewControllersVC: PresentationQueueExclusive {}
