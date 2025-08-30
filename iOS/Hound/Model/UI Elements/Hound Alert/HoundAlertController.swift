//
//  HoundAlertController.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/28/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

class HoundAlertController: HoundViewController {
    
    enum AlertStyle {
        case alert
        case actionSheet
    }
    
    enum AlertActionStyle {
        case `default`
        case cancel
        case destructive
    }
    
    final class Action {
        let title: String?
        let style: AlertActionStyle
        private let handler: ((Action) -> Void)?
        
        fileprivate weak var button: HoundButton?
        var isEnabled: Bool = true {
            didSet {
                button?.isEnabled = isEnabled
            }
        }
        
        init(title: String?, style: AlertActionStyle, handler: ((Action) -> Void)? = nil) {
            self.title = title
            self.style = style
            self.handler = handler
        }
        
        fileprivate func invoke() {
            handler?(self)
        }
    }
    
    // MARK: - Elements
    
    private lazy var dimmingView: HoundView = {
        let view = HoundView()
        
        let tap = UITapGestureRecognizer(target: self, action: #selector(dismissFromBackground))
        view.addGestureRecognizer(tap)
        
        view.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        return view
    }()
    
    private let alertView: HoundView = {
        let view = HoundView()
        view.shouldRoundCorners = true
        view.backgroundColor = UIColor.systemBackground
        view.applyStyle(.borderLabel)
        return view
    }()
    
    private let contentStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = Constant.Constraint.Spacing.contentIntraVert
        return stack
    }()
    
    private let actionsStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = Constant.Constraint.Spacing.contentIntraVert
        return stack
    }()
    
    // MARK: - Properties
    
    let alertTitle: String?
    let message: String?
    let preferredStyle: AlertStyle
    /// Actions that are not `.cancel`.
    private var actions: [Action] = []
    /// A single cancel action. If multiple cancel actions are added, the most recent replaces the previous one.
    private var cancelAction: Action?
    private var textFields: [HoundTextField] = []
    
    // MARK: - Main
    
    init(title: String?, message: String?, preferredStyle: AlertStyle) {
        self.alertTitle = title
        self.message = message
        self.preferredStyle = preferredStyle
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }
    
    required init?(coder: NSCoder) {
        fatalError("NIB/Storyboard is not supported")
    }
    
    // MARK: - Public API
    
    func addAction(_ action: Action) {
        switch action.style {
        case .cancel:
            cancelAction = action
        default:
            actions.append(action)
        }
    }
    
    func addTextField(configurationHandler: ((HoundTextField) -> Void)? = nil) {
        let textField = HoundTextField()
        textField.shouldInsetText = true
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
        configurationHandler?(textField)
        textFields.append(textField)
    }
    
    func addContentView(_ view: UIView) {
        contentStack.addArrangedSubview(view)
    }
    
    // MARK: - Main
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupContent()
    }
    
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        // Inform the presentation manager when the alert is fully dismissed.
        if isBeingDismissed {
            PresentationManager.notifyDismissal(of: self)
        }
    }
    
    // MARK: - Setup
    
    override func setupGeneratedViews() {
        // Allow the presenting view to remain visible through our dimming view.
        view.backgroundColor = .clear
        
        super.setupGeneratedViews()
    }
    
    override func addSubViews() {
        super.addSubViews()
        view.addSubview(dimmingView)
        view.addSubview(alertView)
        alertView.addSubview(contentStack)
    }
    
    override func setupConstraints() {
        super.setupConstraints()
        
        dimmingView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        
        alertView.snp.makeConstraints { make in
            switch preferredStyle {
            case .alert:
                make.centerY.equalTo(view.snp.centerY)
                make.centerX.equalTo(view.snp.centerX)
                make.width.greaterThanOrEqualTo(view.snp.width).multipliedBy(Constant.Constraint.Alert.minWidthMultiplier)
                make.width.lessThanOrEqualTo(view.snp.width).multipliedBy(Constant.Constraint.Alert.maxWidthMultiplier)
            case .actionSheet:
                make.leading.equalTo(view.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
                make.trailing.equalTo(view.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
                make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
            }
        }
        
        contentStack.snp.makeConstraints { make in
            make.verticalEdges.equalTo(alertView.snp.verticalEdges).inset(Constant.Constraint.Spacing.absoluteVertInset)
            make.horizontalEdges.equalTo(alertView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }
    }
    
    private func setupContent() {
        if let alertTitle = alertTitle {
            let titleLabel = HoundLabel()
            titleLabel.text = alertTitle
            titleLabel.font = Constant.Visual.Font.emphasizedSecondaryHeaderLabel
            titleLabel.textAlignment = .center
            titleLabel.numberOfLines = 0
            contentStack.addArrangedSubview(titleLabel)
        }
        
        if let message = message, !message.isEmpty {
            let messageLabel = HoundLabel()
            messageLabel.text = message
            messageLabel.font = Constant.Visual.Font.secondaryRegularLabel
            messageLabel.textAlignment = .center
            messageLabel.numberOfLines = 0
            contentStack.addArrangedSubview(messageLabel)
        }
        
        for textField in textFields {
            contentStack.addArrangedSubview(textField)
            textField.snp.makeConstraints { make in
                make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
            }
        }
        
        if !actions.isEmpty {
            contentStack.addArrangedSubview(actionsStack)
        }
        
        for action in actions {
            let button = makeButton(for: action)
            actionsStack.addArrangedSubview(button)
            applyWideButtonConstraints(button)
        }
        
        if let cancelAction = cancelAction {
            let cancelButton = makeButton(for: cancelAction)
            if preferredStyle == .actionSheet {
                if !actions.isEmpty {
                    contentStack.setCustomSpacing(Constant.Constraint.Spacing.contentSectionVert, after: actionsStack)
                }
                contentStack.addArrangedSubview(cancelButton)
                applyWideButtonConstraints(cancelButton)
            }
            else {
                actionsStack.addArrangedSubview(cancelButton)
                applyWideButtonConstraints(cancelButton)
            }
        }
    }
    
    private func makeButton(for action: Action) -> HoundButton {
        let button = HoundButton()
        button.setTitle(action.title, for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.wideButton
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        
        let uiAction = UIAction { [weak self] _ in
            self?.dismiss(animated: true) {
                action.invoke()
            }
        }
        button.addAction(uiAction, for: .touchUpInside)
        
        action.button = button
        button.isEnabled = action.isEnabled
        
        switch action.style {
        case .default:
            button.applyStyle(.buttonDefault)
        case .cancel:
            button.applyStyle(.buttonCancel)
        case .destructive:
            button.applyStyle(.buttonDestructive)
        }
        
        return button
    }
    
    private func applyWideButtonConstraints(_ button: UIView) {
        button.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.wideHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.wideMaxHeight)
        }
    }
    
    @objc private func dismissFromBackground() {
        dismiss(animated: true)
    }
}
