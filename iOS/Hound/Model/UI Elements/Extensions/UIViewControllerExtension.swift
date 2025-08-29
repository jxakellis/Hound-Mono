//
//  UIViewControllerExtension.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/30/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

extension UIViewController {
    @objc func dismissKeyboard() {
        view.dismissKeyboard()
    }
    
    /// Dismiss back to the nearest presenting ancestor of type `T`.
    /// If not currently on the main thread, the work is scheduled on the main queue.
    /// - Note: `completion` is only called if a matching ancestor is found and the dismiss completes.
    func dismissTo<T: UIViewController>(
        _ targetType: T.Type,
        includingSubclasses: Bool = true,
        animated: Bool = true,
        completion: (() -> Void)? = nil
    ) {
        if Thread.isMainThread {
            _dismissTo_onMain(
                targetType,
                includingSubclasses: includingSubclasses,
                animated: animated,
                completion: completion
            )
        }
        else {
            DispatchQueue.main.async { [weak self] in
                self?._dismissTo_onMain(
                    targetType,
                    includingSubclasses: includingSubclasses,
                    animated: animated,
                    completion: completion
                )
            }
        }
    }
    
    // MARK: - Main-thread implementation
    
    private func _dismissTo_onMain<T: UIViewController>(
        _ targetType: T.Type,
        includingSubclasses: Bool,
        animated: Bool,
        completion: (() -> Void)?
    ) {
        // Already at target → nothing to do (spec: don't call completion if not found / nothing to dismiss).
        guard (self is T) == false else { return }
        
        // Walk the modal chain to find nearest ancestor matching the type.
        var ancestor = presentingViewController
        while let current = ancestor {
            let matches = includingSubclasses ? (current is T) : (type(of: current) == T.self)
            if matches {
                // If a transition is in flight, enqueue after it.
                if let coord = transitionCoordinator {
                    coord.animate(alongsideTransition: nil) { [weak current] _ in
                        current?.dismiss(animated: animated, completion: completion)
                    }
                }
                else {
                    current.dismiss(animated: animated, completion: completion)
                }
                return
            }
            ancestor = current.presentingViewController
        }
        
        // No match → do nothing (and per your spec, don't call completion).
    }
    
    func embedChild(_ child: UIViewController) {
        addChild(child)
        view.addSubview(child.view)
        child.view.translatesAutoresizingMaskIntoConstraints = false
        child.didMove(toParent: self)
    }
}
