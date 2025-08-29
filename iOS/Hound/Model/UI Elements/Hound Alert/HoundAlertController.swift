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
        view.applyStyle(.labelBorder)
        return view
    }()
    
    private let contentStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentIntraVert
        return stack
    }()
    
    private let actionsStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraVert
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
        textField.applyStyle(.thinGrayBorder)
        configurationHandler?(textField)
        textFields.append(textField)
    }
    
    // MARK: - Main
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupContent()
    }
    
    // MARK: - Setup
    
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
                make.leading.greaterThanOrEqualTo(view.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
                make.trailing.lessThanOrEqualTo(view.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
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
                    // TODO WTF is this magic. how does it work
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

        let uiAction = UIAction { [weak self] _ in
            self?.dismiss(animated: true) {
                action.invoke()
            }
        }
        button.addAction(uiAction, for: .touchUpInside)

        switch action.style {
        case .default:
            // TODO FUTURE we need to standardize these styles for hound buttons.
            button.setTitleColor(.systemBackground, for: .normal)
            button.backgroundColor = UIColor.systemBlue
            button.shouldRoundCorners = true
        case .cancel:
            button.setTitleColor(.label, for: .normal)
            button.backgroundColor = UIColor.systemBackground
            button.applyStyle(.labelBorder)
        case .destructive:
            button.setTitleColor(.systemBackground, for: .normal)
            button.backgroundColor = UIColor.systemRed
            button.shouldRoundCorners = true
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
