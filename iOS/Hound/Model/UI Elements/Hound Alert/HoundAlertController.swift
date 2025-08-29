//
//  HoundAlertController.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/28/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit
import SnapKit

final class HoundAlertController: HoundViewController {
    
    /// Defines the layout of the alert.
    enum Style {
        case alert
        case actionSheet
    }
    
    /// Action object used by `HoundAlertController`.
    final class Action {
        enum Style {
            case `default`
            case cancel
            case destructive
        }
        
        let title: String?
        let style: Style
        private let handler: ((Action) -> Void)?
        
        init(title: String?, style: Style, handler: ((Action) -> Void)? = nil) {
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
    
    private let alertTitle: String?
    private let message: String?
    private let preferredStyle: Style
    private var actions: [Action] = []
    private var textFields: [HoundTextField] = []
    
    // MARK: - Main
    
    init(title: String?, message: String?, preferredStyle: Style) {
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
        actions.append(action)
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
                button.setTitleColor(.label, for: .normal)
                button.backgroundColor = .systemBackground
                button.applyStyle(.labelBorder)
            case .cancel:
                button.setTitleColor(.label, for: .normal)
                button.backgroundColor = .systemBackground
                button.applyStyle(.labelBorder)
            case .destructive:
                button.setTitleColor(.systemRed, for: .normal)
                button.backgroundColor = .systemBackground
                button.applyStyle(.redBorder)
            }

            actionsStack.addArrangedSubview(button)
            button.snp.makeConstraints { make in
                make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.wideHeightMultiplier).priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Button.wideMaxHeight)
            }
        }
    }
    
    @objc private func dismissFromBackground() {
        dismiss(animated: true)
    }
}
