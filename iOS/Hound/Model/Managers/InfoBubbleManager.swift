//
//  InfoBubbleManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/2/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class InfoBubbleManager {
    enum Identifier {
        case logDoubleTapToLike(familyMemberName: String)
        case remindersAddDog
        
        var key: String {
            switch self {
            case .logDoubleTapToLike:
                return "logDoubleTapToLike"
            case .remindersAddDog:
                return "remindersAddDog"
            }
        }
        
        var text: String {
            switch self {
            case .logDoubleTapToLike(let familyMemberName):
                return "Double-tap to like and show \(familyMemberName) some love!"
            case .remindersAddDog:
                return "Add your first dog by tapping here"
            }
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
    // that we can reposition the bubble if the view moves (e.g. during
    // scrolling).
    private static var current: (id: Identifier, bubble: HoundInfoBubble, anchor: UIView, gesture: UITapGestureRecognizer?, placement: Placement)?
    
    static func hasShown(_ id: Identifier) -> Bool {
        LocalConfiguration.localShownInfoBubbleIdentifiers.contains(id.key)
    }
    
    private static func markShown(_ id: Identifier) {
        LocalConfiguration.localShownInfoBubbleIdentifiers.insert(id.key)
        let array = Array(LocalConfiguration.localShownInfoBubbleIdentifiers)
        UserDefaults.standard.set(array, forKey: Constant.Key.localShownInfoBubbleIdentifiers.rawValue)
    }
    
    /// Show an info bubble if the identifier has not been displayed before.
    /// Calling this multiple times for the same identifier will only show once.
    static func showIfNeeded(_ id: Identifier, for targetView: UIView, style: HoundInfoBubble.Style, dismiss: DismissBehavior = .tapBubble, placement: Placement = .auto) {
        guard hasShown(id) == false else { return }
        show(id, for: targetView, style: style, dismiss: dismiss, placement: placement)
    }
    
    /// Present an info bubble anchored to the supplied view. If another bubble is
    /// already visible it will be hidden first so only one bubble is onscreen at
    /// a time.
    private static func show(_ id: Identifier, for targetView: UIView, style: HoundInfoBubble.Style, dismiss: DismissBehavior, placement: Placement) {
        hide(animated: false) // ensure any previous bubble is removed
        guard let rootView = targetView.window ?? UIApplication.keyWindow else { return }

        let text = id.text

        let anchorFrame = targetView.convert(targetView.bounds, to: rootView)
        let spaceBelow = rootView.bounds.height - anchorFrame.maxY

        markShown(id)

        // Create with a provisional direction; we'll set the final direction after measuring.
        let bubble = HoundInfoBubble(text: text, style: style, direction: .up)
        bubble.alpha = 0.0
        rootView.addSubview(bubble)

        let maxAllowedWidth = min(
            Constant.Constraint.InfoBubble.maxWidth,
            rootView.bounds.width - Constant.Constraint.Spacing.absoluteHoriInset * 2.0
        )
        let size = bubble.sizeFitting(
            maxWidth: maxAllowedWidth,
            minWidth: Constant.Constraint.InfoBubble.minWidth,
            aspectRatio: Constant.Constraint.InfoBubble.aspectRatio
        )
        let width  = size.width
        let height = size.height

        let willPlaceBelow: Bool
        switch placement {
        case .above:
            willPlaceBelow = false
        case .below:
            willPlaceBelow = true
        case .auto:
            willPlaceBelow = (spaceBelow >= (height + Constant.Constraint.Spacing.absoluteVertInset))
        }
        let finalDirection: HoundInfoBubble.ArrowDirection = willPlaceBelow ? .up : .down
        bubble.setDirection(finalDirection)

        let centerX = min(
            max(anchorFrame.midX, width / 2.0 + Constant.Constraint.Spacing.absoluteHoriInset),
            rootView.bounds.width - width / 2.0 - Constant.Constraint.Spacing.absoluteHoriInset
        )
        let bubbleLeft = centerX - width / 2.0

        bubble.snp.makeConstraints { make in
            make.width.equalTo(width)
            make.left.equalToSuperview().offset(bubbleLeft)
            if willPlaceBelow {
                // Bubble sits BELOW the target; arrow should be on TOP edge pointing UP.
                make.top.equalToSuperview().offset(anchorFrame.maxY + Constant.Constraint.Spacing.absoluteVertInset)
            }
            else {
                // Bubble sits ABOVE the target; arrow should be on BOTTOM edge pointing DOWN.
                let top = anchorFrame.minY - Constant.Constraint.Spacing.absoluteVertInset - height
                make.top.equalToSuperview().offset(top)
            }
        }
        
        rootView.layoutIfNeeded()
        
        let bubbleCenterX = bubble.frame.midX
        let arrowOffset = anchorFrame.midX - bubbleCenterX
        
        // Keep the arrow away from rounded corners a bit more to avoid clipping.
        // If you have concrete values on the bubble for arrow width/padding, use them here.
        let edgeClearance = Constant.Visual.Layer.defaultCornerRadius + 8.0
        let maxOffset = (width / 2.0) - edgeClearance
        
        bubble.setArrowOffset(min(max(arrowOffset, -maxOffset), maxOffset))
        
        rootView.layoutIfNeeded()
        UIView.animate(withDuration: Constant.Visual.Animation.showOrHideSingleElement) {
            bubble.alpha = 1.0
        }
        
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
        
        current = (id, bubble, targetView, gesture, placement)
    }
    
    /// Update the position of the current info bubble so it stays anchored to
    /// its target view. If the target view is no longer in a window, the bubble
    /// will be hidden.
    static func updatePosition(_ id: Identifier) {
        guard let current = current else { return }
        guard current.id.key == id.key else { return }
        guard let rootView = current.anchor.window ?? UIApplication.keyWindow else {
            hide(animated: false)
            return
        }
        
        let anchorFrame = current.anchor.convert(current.anchor.bounds, to: rootView)
        
        // If the target view is no longer visible on screen (e.g. the cell has
        // been scrolled offscreen and reused for another log), hide the bubble
        // so it isn't repositioned onto the reused cell.
        guard rootView.bounds.intersects(anchorFrame) else {
            hide(animated: false)
            return
        }
        
        let spaceBelow = rootView.bounds.height - anchorFrame.maxY

        // Use the existing bubble size for layout.
        let width = current.bubble.bounds.width
        let height = current.bubble.bounds.height

        let willPlaceBelow: Bool
        switch current.placement {
        case .above:
            willPlaceBelow = false
        case .below:
            willPlaceBelow = true
        case .auto:
            willPlaceBelow = (spaceBelow >= (height + Constant.Constraint.Spacing.absoluteVertInset))
        }
        let finalDirection: HoundInfoBubble.ArrowDirection = willPlaceBelow ? .up : .down
        current.bubble.setDirection(finalDirection)
        
        let centerX = min(
            max(anchorFrame.midX, width / 2.0 + Constant.Constraint.Spacing.absoluteHoriInset),
            rootView.bounds.width - width / 2.0 - Constant.Constraint.Spacing.absoluteHoriInset
        )
        let bubbleLeft = centerX - width / 2.0
        
        current.bubble.snp.remakeConstraints { make in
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
        
        let bubbleCenterX = current.bubble.frame.midX
        let arrowOffset = anchorFrame.midX - bubbleCenterX
        let edgeClearance = Constant.Visual.Layer.defaultCornerRadius + 8.0
        let maxOffset = (width / 2.0) - edgeClearance
        current.bubble.setArrowOffset(min(max(arrowOffset, -maxOffset), maxOffset))
    }
    
    @objc private static func didTapBubble(_ gesture: UITapGestureRecognizer) {
        // Tapping anywhere on the bubble dismisses it immediately.
        hide()
    }
    
    /// Hide the currently presented info bubble. If an identifier is supplied,
    /// the bubble will only hide if it matches.
    static func hide(_ id: Identifier? = nil, animated: Bool = true) {
        guard let current = current else { return }
        if let id = id, current.id.key != id.key { return }
        if let gesture = current.gesture {
            gesture.view?.removeGestureRecognizer(gesture)
        }
        current.bubble.hide(animated: animated)
        self.current = nil
    }
    
    static func reset(_ id: Identifier) {
        LocalConfiguration.localShownInfoBubbleIdentifiers.remove(id.key)
        let array = Array(LocalConfiguration.localShownInfoBubbleIdentifiers)
        UserDefaults.standard.set(array, forKey: Constant.Key.localShownInfoBubbleIdentifiers.rawValue)
    }
}
