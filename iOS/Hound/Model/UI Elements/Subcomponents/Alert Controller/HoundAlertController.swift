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
        view.roundedCorners = .all
        view.backgroundColor = UIColor.systemBackground
        view.applyStyle(.borderLabel)
        return view
    }()
    
    private let scrollView: HoundScrollView = {
        let scrollView = HoundScrollView()
        scrollView.onlyScrollIfBigger()
        return scrollView
    }()
    
    private let contentStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = Constant.Constraint.Spacing.contentIntraVert
        return stack
    }()
    
    private let actionsStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = Constant.Constraint.Spacing.contentIntraVert
        return stack
    }()
    
    // MARK: - Properties
    
    let alertTitle: String?
    let message: String?
    /// Actions that are not `.cancel`.
    private var actions: [Action] = []
    /// A single cancel action. If multiple cancel actions are added, the most recent replaces the previous one and a warning is logged.
    private var cancelAction: Action?
    /// Allows dismissal by tapping the background even when no cancel action exists. Defaults to `false`.
    var allowDismissOnBackgroundTapWithoutCancelAction: Bool = false
    private var textFields: [HoundTextField] = []
    private var views: [UIView] = []
    
    // MARK: - Main
    
    init(title: String?, message: String?) {
        self.alertTitle = title
        self.message = message
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        transitioningDelegate = self
    }
    
    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }
    
    // MARK: - Public API
    
    func addAction(_ action: Action) {
        switch action.style {
        case .cancel:
            if cancelAction != nil {
                HoundLogger.UI.components.warning("HoundAlertController.addAction: multiple cancel actions provided. Using the most recent")
            }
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
        textField.autocapitalizationType = .sentences
        textField.textContentType = .none
        configurationHandler?(textField)
        textFields.append(textField)
    }
    
    func addView(_ view: UIView) {
        views.append(view)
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
        alertView.addSubview(scrollView)
        scrollView.addSubview(contentStack)
    }
    
    override func setupConstraints() {
        super.setupConstraints()
        
        dimmingView.snp.makeConstraints { make in
            // we make the dimming view larger than the superview so that when everything is shrunk during the dismissal animation, there is no gap
            make.edges.equalTo(view).inset(-100)
        }
    
        alertView.snp.makeConstraints { make in
            make.centerY.equalTo(view.snp.centerY)
            make.centerX.equalTo(view.snp.centerX)
            make.height.lessThanOrEqualTo(view.safeAreaLayoutGuide.snp.height).inset(Constant.Constraint.Spacing.absoluteVertInset * 2.0)
            make.width.greaterThanOrEqualTo(view.snp.width).multipliedBy(Constant.Constraint.Alert.minWidthMultiplier)
            make.width.lessThanOrEqualTo(view.snp.width).multipliedBy(Constant.Constraint.Alert.maxWidthMultiplier)
        }
        
        scrollView.snp.makeConstraints { make in
            make.verticalEdges.equalTo(alertView.snp.verticalEdges).inset(Constant.Constraint.Spacing.absoluteVertInset * 2.0)
            make.horizontalEdges.equalTo(alertView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }
        
        contentStack.snp.makeConstraints { make in
            make.edges.equalTo(scrollView.contentLayoutGuide)
            make.width.equalTo(scrollView.frameLayoutGuide)
            // Ensure the alert view hugs its content when the content's height
            // is smaller than the available space. When the content grows
            // beyond the maximum height, this low-priority constraint will be
            // broken, allowing the scroll view to scroll.
            make.height.equalTo(scrollView.frameLayoutGuide).priority(.high)
        }
    }
    
    private func setupContent() {
        if let alertTitle {
            let titleLabel = HoundLabel()
            titleLabel.text = alertTitle
            titleLabel.font = Constant.Visual.Font.emphasizedSecondaryHeaderLabel
            titleLabel.textAlignment = .center
            titleLabel.numberOfLines = 0
            contentStack.addArrangedSubview(titleLabel)
        }
        
        if let message, !message.isEmpty {
            let messageLabel = HoundLabel()
            messageLabel.text = message
            messageLabel.font = Constant.Visual.Font.secondaryRegularLabel
            messageLabel.textAlignment = .center
            messageLabel.numberOfLines = 0
            contentStack.addArrangedSubview(messageLabel)
        }
        
        var lastContentView: UIView?
        
        lastContentView = contentStack.arrangedSubviews.last
        if !views.isEmpty {
            if let lastContentView {
                contentStack.setCustomSpacing(Constant.Constraint.Spacing.contentTallIntraVert, after: lastContentView)
            }
            
            for view in views {
                contentStack.addArrangedSubview(view)
            }
        }
        
        lastContentView = contentStack.arrangedSubviews.last
        if !textFields.isEmpty {
            if let lastContentView {
                contentStack.setCustomSpacing(Constant.Constraint.Spacing.contentTallIntraVert, after: lastContentView)
            }
            
            for textField in textFields {
                contentStack.addArrangedSubview(textField)
                textField.snp.makeConstraints { make in
                    make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
                    make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
                }
            }
        }
        
        lastContentView = contentStack.arrangedSubviews.last
        if !actions.isEmpty {
            if let lastContentView {
                contentStack.setCustomSpacing(Constant.Constraint.Spacing.contentTallIntraVert, after: lastContentView)
            }
            contentStack.addArrangedSubview(actionsStack)
        }
        else if cancelAction != nil {
            if let lastContentView {
                contentStack.setCustomSpacing(Constant.Constraint.Spacing.contentTallIntraVert, after: lastContentView)
            }
        }
        
        for action in actions {
            let button = makeButton(for: action)
            actionsStack.addArrangedSubview(button)
            applyWideButtonConstraints(button)
        }
        
        if let cancelAction {
            let cancelButton = makeButton(for: cancelAction)
            actionsStack.addArrangedSubview(cancelButton)
            applyWideButtonConstraints(cancelButton)
        }
    }
    
    private func makeButton(for action: Action) -> HoundButton {
        let button = HoundButton()
        button.setTitle(action.title, for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton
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
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.regularHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }
    }

    @objc private func dismissFromBackground() {
        if let cancelAction {
            dismiss(animated: true) {
                cancelAction.invoke()
            }
        }
        else if allowDismissOnBackgroundTapWithoutCancelAction {
            dismiss(animated: true)
        }
    }
}

// MARK: - UIViewControllerTransitioningDelegate

extension HoundAlertController: UIViewControllerTransitioningDelegate {
    func animationController(
        forPresented presented: UIViewController,
        presenting: UIViewController,
        source: UIViewController
    ) -> UIViewControllerAnimatedTransitioning? {
        FadeAnimator(isPresenting: true)
    }

    func animationController(
        forDismissed dismissed: UIViewController
    ) -> UIViewControllerAnimatedTransitioning? {
        FadeAnimator(isPresenting: false)
    }

    private final class FadeAnimator: NSObject, UIViewControllerAnimatedTransitioning {
        let isPresenting: Bool

        init(isPresenting: Bool) {
            self.isPresenting = isPresenting
        }

        func transitionDuration(
            using transitionContext: UIViewControllerContextTransitioning?
        ) -> TimeInterval {
            Constant.Visual.Animation.showOrHideAlert
        }

        func animateTransition(
            using transitionContext: UIViewControllerContextTransitioning
        ) {
            let key: UITransitionContextViewKey = isPresenting ? .to : .from
            guard let view = transitionContext.view(forKey: key) else {
                transitionContext.completeTransition(false)
                return
            }

            let container = transitionContext.containerView
            let overshootScale = Constant.Visual.Animation.defaultOvershootScale
            let undershootScale = Constant.Visual.Animation.defaultUndershootScale

            if isPresenting {
                view.alpha = 0.0
                view.transform = CGAffineTransform(scaleX: overshootScale, y: overshootScale)
                container.addSubview(view)
            }

            let duration = transitionDuration(using: transitionContext)

            UIView.animate(
                withDuration: duration * Constant.Visual.Animation.alertFadeFraction,
                delay: 0,
                options: [self.isPresenting ? .curveEaseOut : .curveEaseIn, .beginFromCurrentState],
                animations: {
                    view.alpha = self.isPresenting ? 1.0 : 0.0
                },
                completion: nil
            )

            UIView.animate(
                withDuration: duration,
                delay: 0,
                usingSpringWithDamping: Constant.Visual.Animation.defaultSpringDamping,
                initialSpringVelocity: Constant.Visual.Animation.defaultSpringVelocity,
                options: [.curveEaseInOut, .beginFromCurrentState],
                animations: {
                    view.transform = self.isPresenting
                        ? .identity
                        : CGAffineTransform(scaleX: undershootScale, y: undershootScale)
                },
                completion: { finished in
                    if self.isPresenting == false {
                        view.removeFromSuperview()
                    }
                    transitionContext.completeTransition(finished)
                }
            )

        }
    }
}
