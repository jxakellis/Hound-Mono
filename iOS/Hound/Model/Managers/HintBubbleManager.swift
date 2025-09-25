//
//  HintBubbleManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/2/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class HintBubbleManager: HoundManagerProtocol {
    
    // MARK: - HoundManagerProtocol
    
    func initialize() {
        guard didInitialize == false else {
            HoundLogger.Features.engagement.warning("\(String(describing: type(of: self))).initialize: Attempting to re-invoke initialize")
            return
        }

        didInitialize = true
    }

    static let shared = HintBubbleManager()

    private var didInitialize = false

    private init() {}
    
    enum Identifier: Equatable {
        case logDoubleTapToLike(familyMemberName: String)
        case remindersAddDog
        case dogsAddInfo
        case logsCreateDog
        case liveActivity
        
        var key: String {
            switch self {
            case .logDoubleTapToLike:
                return "logDoubleTapToLike"
            case .remindersAddDog:
                return "remindersAddDog"
            case .dogsAddInfo:
                return "dogsAddInfo"
            case .logsCreateDog:
                return "logsCreateDog"
            case .liveActivity:
                return "liveActivity"
            }
        }
        
        var text: String {
            switch self {
            case .logDoubleTapToLike(let familyMemberName):
                return "Double-tap to like and show \(familyMemberName) some love!"
            case .remindersAddDog:
                return "Tap here to add your first dog!"
            case .dogsAddInfo:
                return "Add your dog's birthday, microchip, contacts, and more here"
            case .logsCreateDog:
                return "Tap here to open Dogs and create your first dog!"
            case .liveActivity:
                return "Tap here to track your log in real time (even when Hound is closed)!"
            }
        }
        
        static func == (lhs: Identifier, rhs: Identifier) -> Bool {
            lhs.key == rhs.key
        }
    }
    
    enum DismissBehavior {
        case tapAnywhere
        case tapBubble
        case none
    }
    
    enum Placement {
        case auto
        case above
        case below
    }
    
    private final class PassthroughTapGestureRecognizer: UITapGestureRecognizer, UIGestureRecognizerDelegate {
        override init(target: Any?, action: Selector?) {
            super.init(target: target, action: action)
            cancelsTouchesInView = false
            delegate = self
        }
        
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            true
        }
    }
    
    // Track the currently visible bubble along with the view it is anchored to so
    // that we can reposition the bubble if the view moves (e.g. during scrolling).
    private final class ActiveBubble {
        let id: Identifier
        let bubble: HoundHintBubble
        weak var anchor: UIView?
        let gesture: UITapGestureRecognizer?
        let placement: Placement
        
        init(id: Identifier,
             bubble: HoundHintBubble,
             anchor: UIView,
             gesture: UITapGestureRecognizer?,
             placement: Placement) {
            self.id = id
            self.bubble = bubble
            self.anchor = anchor
            self.gesture = gesture
            self.placement = placement
        }
    }
    
    private var current: ActiveBubble?
    
    func hasShown(_ id: Identifier) -> Bool {
        LocalConfiguration.localShownHintBubbleIdentifiers.contains(id.key)
    }
    
    private func markShown(_ id: Identifier) {
        LocalConfiguration.localShownHintBubbleIdentifiers.insert(id.key)
        LocalConfiguration.persistLocalShownHintBubbleIdentifiers()
    }
    
    /// Show an info bubble if the identifier has not been displayed before.
    /// Calling this multiple times for the same identifier will only show once.
    func showIfNeeded(_ id: Identifier, for targetView: UIView, style: HoundHintBubble.Style, dismiss: DismissBehavior = .tapBubble, placement: Placement = .auto) {
        guard hasShown(id) == false else { return }
        show(id, for: targetView, style: style, dismiss: dismiss, placement: placement)
    }
    
    /// Present an info bubble anchored to the supplied view. If another bubble is
    /// already visible it will be hidden first so only one bubble is onscreen at
    /// a time.
    private func show(_ id: Identifier, for targetView: UIView, style: HoundHintBubble.Style, dismiss: DismissBehavior, placement: Placement) {
        hide(animated: false)
        guard isEligibleForPresentation(anchor: targetView) else { return }
        guard let rootView = targetView.window else { return }

        let anchorFrame = targetView.convert(targetView.bounds, to: rootView)
        guard rootView.bounds.intersects(anchorFrame) else { return }

        let text = id.text

        markShown(id)

        let bubble = HoundHintBubble(text: text, style: style, direction: .up)
        bubble.alpha = 0.0
        rootView.addSubview(bubble)
        
        let maxAllowedWidth = min(
            rootView.bounds.width * Constant.Constraint.HintBubble.maxWidthMultiplier,
            rootView.bounds.width - Constant.Constraint.Spacing.absoluteHoriInset * 2.0
        )
        let size = bubble.sizeFitting(
            maxWidth: maxAllowedWidth,
            minWidth: 0.0,
            aspectRatio: Constant.Constraint.HintBubble.aspectRatio
        )
        let width  = size.width
        let height = size.height
        
        layoutBubble(bubble,
                     anchorFrame: anchorFrame,
                     rootView: rootView,
                     width: width,
                     height: height,
                     placement: placement)
        
        let undershootScale = Constant.Visual.Animation.defaultUndershootScale
        bubble.transform = CGAffineTransform(scaleX: undershootScale, y: undershootScale)
        UIView.animate(
            withDuration: Constant.Visual.Animation.showOrHideSingleElement,
            delay: 0,
            usingSpringWithDamping: Constant.Visual.Animation.defaultSpringDamping,
            initialSpringVelocity: Constant.Visual.Animation.defaultSpringVelocity,
            options: [.curveEaseInOut, .beginFromCurrentState],
            animations: {
                bubble.alpha = 1.0
                bubble.transform = .identity
            },
            completion: nil
        )
        
        var gesture: UITapGestureRecognizer?
        
        switch dismiss {
        case .tapAnywhere:
            let tap = PassthroughTapGestureRecognizer(target: self, action: #selector(didTapBubble))
            rootView.addGestureRecognizer(tap)
            gesture = tap
        case .tapBubble:
            let tap = PassthroughTapGestureRecognizer(target: self, action: #selector(didTapBubble))
            bubble.addGestureRecognizer(tap)
            gesture = tap
        case .none:
            break
        }
        
        current = ActiveBubble(id: id,
                               bubble: bubble,
                               anchor: targetView,
                               gesture: gesture,
                               placement: placement)
    }
    
    /// Update the position of the current info bubble so it stays anchored to
    /// its target view. If the target view is no longer in a window, the bubble
    /// will be hidden.
    func updatePosition(_ id: Identifier) {
        guard let current else { return }
        guard current.id == id else { return }
        guard let anchor = current.anchor else {
            hide(animated: false)
            return
        }
        guard isEligibleForPresentation(anchor: anchor) else {
            hide(animated: false)
            return
        }

        guard let rootView = anchor.window else {
            hide(animated: false)
            return
        }

        let anchorFrame = anchor.convert(anchor.bounds, to: rootView)

        guard rootView.bounds.intersects(anchorFrame) else {
            hide(animated: false)
            return
        }

        let width  = current.bubble.bounds.width
        let height = current.bubble.bounds.height

        layoutBubble(current.bubble,
                     anchorFrame: anchorFrame,
                     rootView: rootView,
                     width: width,
                     height: height,
                     placement: current.placement)
    }
    
    @objc private func didTapBubble(_ gesture: UITapGestureRecognizer) {
        hide()
    }
    
    /// Hide the currently presented info bubble. If an identifier is supplied,
    /// the bubble will only hide if it matches.
    func hide(_ id: Identifier? = nil, animated: Bool = true) {
        guard let current else { return }
        if let id, current.id != id { return }
        if let gesture = current.gesture {
            gesture.view?.removeGestureRecognizer(gesture)
        }
        current.bubble.hide(animated: animated)
        self.current = nil
    }
    
    // MARK: - Helpers
    
    /// Positions the bubble on screen and adjusts the arrow for the anchor view.
    private func layoutBubble(_ bubble: HoundHintBubble,
                              anchorFrame: CGRect,
                              rootView: UIView,
                              width: CGFloat,
                              height: CGFloat,
                              placement: Placement) {
        let spaceBelow = rootView.bounds.height - anchorFrame.maxY
        let willPlaceBelow: Bool
        switch placement {
        case .above:
            willPlaceBelow = false
        case .below:
            willPlaceBelow = true
        case .auto:
            willPlaceBelow = (spaceBelow >= (height + Constant.Constraint.Spacing.absoluteVertInset))
        }
        let finalDirection: HoundHintBubble.ArrowDirection = willPlaceBelow ? .up : .down
        bubble.setDirection(finalDirection)
        
        let centerX = min(
            max(anchorFrame.midX, width / 2.0 + Constant.Constraint.Spacing.absoluteHoriInset),
            rootView.bounds.width - width / 2.0 - Constant.Constraint.Spacing.absoluteHoriInset
        )
        let bubbleLeft = centerX - width / 2.0
        
        bubble.snp.remakeConstraints { make in
            make.width.equalTo(width)
            make.left.equalToSuperview().offset(bubbleLeft)
            if willPlaceBelow {
                make.top.equalToSuperview().offset(anchorFrame.maxY + Constant.Constraint.Spacing.absoluteVertInset)
            }
            else {
                let top = anchorFrame.minY - Constant.Constraint.Spacing.absoluteVertInset - height
                make.top.equalToSuperview().offset(top)
            }
        }
        
        rootView.layoutIfNeeded()
        
        let bubbleCenterX = bubble.frame.midX
        let arrowOffset = anchorFrame.midX - bubbleCenterX
        let edgeClearance = Constant.Visual.Layer.defaultCornerRadius + 8.0
        let maxOffset = (width / 2.0) - edgeClearance
        bubble.setArrowOffset(min(max(arrowOffset, -maxOffset), maxOffset))
    }

    private func isEligibleForPresentation(anchor: UIView) -> Bool {
        guard anchor.window != nil else { return false }
        guard anchor.bounds.isEmpty == false else { return false }
        guard anchor.alpha > .leastNonzeroMagnitude else { return false }

        var view: UIView? = anchor
        while let currentView = view {
            if currentView.isHidden {
                return false
            }
            if currentView.alpha <= .leastNonzeroMagnitude {
                return false
            }
            view = currentView.superview
        }

        return true
    }

    func reset(_ id: Identifier) {
        LocalConfiguration.localShownHintBubbleIdentifiers.remove(id.key)
        LocalConfiguration.persistLocalShownHintBubbleIdentifiers()
    }
}
