//
//  UIViewExtension.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/20/23.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

private var layoutAnimationStateKey: UInt8 = 0

private final class HoundLayoutAnimationState {
    var hasPrimedLayout: Bool = false
    var shouldSkipNextAnimation: Bool = false
}

extension UIView {
    private var layoutAnimationState: HoundLayoutAnimationState {
        if let state = objc_getAssociatedObject(self, &layoutAnimationStateKey) as? HoundLayoutAnimationState {
            return state
        }

        let state = HoundLayoutAnimationState()
        objc_setAssociatedObject(self, &layoutAnimationStateKey, state, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        return state
    }

    /// Once called, any future taps to the view will call dismissKeyboard.
    func dismissKeyboardOnTap(delegate: UIGestureRecognizerDelegate) {
        let tap = UITapGestureRecognizer(
            target: self,
            action: #selector(dismissKeyboard)
        )

        tap.self.delegate = delegate
        tap.cancelsTouchesInView = false

        addGestureRecognizer(tap)
    }

    /// Invokes endEditing(true). This method looks at the current view and its subview hierarchy for the text field that is currently the first responder. If it finds one, it asks that text field to resign as first responder. If the force parameter is set to true, the text field is never even asked; it is forced to resign.
    @objc func dismissKeyboard() {
        endEditing(true)
    }

    func findFirstResponder() -> UIView? {
        if isFirstResponder {
            return self
        }
        for subview in subviews {
            if let responder = subview.findFirstResponder() {
                return responder
            }
        }
        return nil
    }

    enum SetRoundedCorners {
        case none
        case top
        case bottom
        case all
    }

    func roundCorners(setCorners: SetRoundedCorners) {
        switch setCorners {
        case .none:
            layer.maskedCorners = []
        case .top:
            layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        case .bottom:
            layer.maskedCorners = [.layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        case .all:
            layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner]
        }

        layer.cornerRadius = Constant.Visual.Layer.defaultCornerRadius
        layer.cornerCurve = .continuous
        layer.masksToBounds = true
    }

    enum AddRoundedCorners {
        case top
        case bottom
        case all
    }

    func roundCorners(addCorners: AddRoundedCorners) {
        switch addCorners {
        case .top:
            layer.maskedCorners.insert([.layerMinXMinYCorner, .layerMaxXMinYCorner])
        case .bottom:
            layer.maskedCorners.insert([.layerMinXMaxYCorner, .layerMaxXMaxYCorner])
        case .all:
            layer.maskedCorners.insert([.layerMinXMinYCorner, .layerMaxXMinYCorner, .layerMinXMaxYCorner, .layerMaxXMaxYCorner])
        }

        layer.cornerRadius = Constant.Visual.Layer.defaultCornerRadius
        layer.cornerCurve = .continuous
        layer.masksToBounds = true
    }

    var closestParentViewController: UIViewController? {
        var parentResponder: UIResponder? = self
        while parentResponder != nil {
            parentResponder = parentResponder?.next
            if let viewController = parentResponder as? UIViewController {
                return viewController
            }
        }
        return nil
    }

    func createAbsHoriInset(_ relativeTo: UIView) -> [NSLayoutConstraint] {
        return [
            leadingAnchor.constraint(equalTo: relativeTo.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            trailingAnchor.constraint(equalTo: relativeTo.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset)
        ]
    }

    func createHeightMultiplier(_ multiplier: CGFloat, relativeToWidthOf: UIView) -> NSLayoutConstraint {
        return heightAnchor.constraint(equalTo: relativeToWidthOf.widthAnchor, multiplier: multiplier).withPriority(.defaultHigh)
    }

    func createMaxHeight(_ constant: CGFloat) -> NSLayoutConstraint {
        return heightAnchor.constraint(lessThanOrEqualToConstant: constant)
    }

    func createSquareAspectRatio() -> NSLayoutConstraint {
        return createAspectRatio(1.0)
    }

    func createAspectRatio(_ widthToHeightRatio: CGFloat) -> NSLayoutConstraint {
        return widthAnchor.constraint(equalTo: heightAnchor, multiplier: widthToHeightRatio)
    }

    func checkForOversizedFrame() {
        let maxReasonableSize: CGFloat = 5000
        if bounds.width > maxReasonableSize || bounds.height > maxReasonableSize {
            HoundLogger.UI.components.error(
                """
                WARNING: Oversized frame detected.
                Frame: \(bounds.width) x \(bounds.height)
                Self: \(String(describing: self))
                Superview: \(String(describing: superview))
                Stack: \(Thread.callStackSymbols.joined(separator: "\n"))
                """
            )
        }
    }

    /// Returns true if self or any ancestor stack view is hidden.
    /// The search stops once a non-stack superview is encountered.
    func isHiddenInStackHierarchy() -> Bool {
        if isHidden {
            return true
        }
        var parent = superview
        while let stack = parent as? UIStackView {
            if stack.isHidden {
                return true
            }
            parent = stack.superview
        }
        return false
    }

    /// Animates pending layout changes using a spring animation when appropriate. Heavy layout updates can opt out by calling
    /// `skipNextLayoutAnimation()` before invoking this method.
    func performAnimatedLayoutIfNeeded(
        duration: TimeInterval,
        delay: TimeInterval = 0,
        usingSpringWithDamping damping: CGFloat,
        initialSpringVelocity velocity: CGFloat,
        options: UIView.AnimationOptions = [.curveEaseInOut],
        forceAnimation: Bool = false,
        shouldAnimate: Bool = true,
        completion: ((Bool) -> Void)? = nil
    ) {
        let state = layoutAnimationState
        let hasWindow = window != nil
        let canAnimate = hasWindow
            && shouldAnimate
            && (forceAnimation || state.hasPrimedLayout)
            && state.shouldSkipNextAnimation == false

        let animationOptions = options.union(.beginFromCurrentState)

        if canAnimate {
            UIView.animate(
                withDuration: duration,
                delay: delay,
                usingSpringWithDamping: damping,
                initialSpringVelocity: velocity,
                options: animationOptions,
                animations: { [weak self] in
                    self?.layoutIfNeeded()
                },
                completion: { [weak self] finished in
                    if hasWindow {
                        self?.layoutAnimationState.hasPrimedLayout = true
                    }
                    completion?(finished)
                }
            )
        }
        else {
            UIView.performWithoutAnimation { [weak self] in
                self?.layoutIfNeeded()
            }
            if hasWindow {
                state.hasPrimedLayout = true
            }
            completion?(true)
        }

        state.shouldSkipNextAnimation = false
    }

    /// Skip the next layout animation. Used when a pending update is too heavy to animate smoothly.
    func skipNextLayoutAnimation() {
        layoutAnimationState.shouldSkipNextAnimation = true
    }

    /// Reset priming so the next layout change occurs without animation, allowing layout caches to warm up.
    func resetLayoutAnimationPriming() {
        let state = layoutAnimationState
        state.hasPrimedLayout = false
        state.shouldSkipNextAnimation = false
    }
}
