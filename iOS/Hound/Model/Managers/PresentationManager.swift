//
//  PresentationManager.swift
//
//  Created by Jonathan Xakellis
//

import NotificationBannerSwift
import ObjectiveC
import SnapKit
import SwiftMessages
import UIKit

// MARK: - Internal Utilities

protocol MainQueueDispatching {
    func execute(_ work: @escaping () -> Void)
    func execute(after delay: TimeInterval, _ work: @escaping () -> Void)
}

struct MainQueueDispatcher: MainQueueDispatching {
    func execute(_ work: @escaping () -> Void) {
        if Thread.isMainThread {
            work()
        }
        else {
            DispatchQueue.main.async(execute: work)
        }
    }
    
    func execute(after delay: TimeInterval, _ work: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }
}

protocol PresentationStacking: AnyObject {
    var live: [UIViewController] { get }
    var last: UIViewController? { get }
    func add(_ vc: UIViewController)
    func remove(_ vc: UIViewController)
    @discardableResult func clean() -> Int
}

protocol PresentationQueueExclusive: AnyObject {}

protocol FetchingInformationAlertControlling: AnyObject where Self: UIViewController {}

extension HoundFetchingAlertController: FetchingInformationAlertControlling {}

private struct WeakBox<T: AnyObject> {
    weak var value: T?
    init(_ value: T) { self.value = value }
}

private enum AssocKeys {
    // Using a static UInt8 avoids "UnsafeRawPointer to inout String" issues.
    static var presentationDelegateKey: UInt8 = 0
}

// Handles interactive sheet swipes / programmatic dismissals for non-.alert cases.
private final class AdaptiveDismissDelegate: NSObject, UIAdaptivePresentationControllerDelegate {
    private let onDidDismiss: () -> Void
    init(onDidDismiss: @escaping () -> Void) { self.onDidDismiss = onDidDismiss }
    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        onDidDismiss()
    }
}

// Manages the weak stack of global presenters.
private final class GlobalPresenterStack: PresentationStacking {
    private var boxes: [WeakBox<UIViewController>] = []
    
    var live: [UIViewController] { boxes.compactMap { $0.value } }
    var last: UIViewController? { live.last }
    
    func add(_ vc: UIViewController) {
        clean()
        boxes.removeAll { $0.value == nil || $0.value === vc }
        boxes.append(WeakBox(vc))
    }
    
    func remove(_ vc: UIViewController) {
        boxes.removeAll { $0.value == nil || $0.value === vc }
    }
    
    @discardableResult
    func clean() -> Int {
        let before = boxes.count
        var seen = Set<ObjectIdentifier>()
        boxes = boxes.compactMap { box in
            guard let vc = box.value else { return nil }
            let inHierarchy = (vc.viewIfLoaded?.window != nil) || vc.isBeingPresented || vc.presentedViewController != nil
            guard inHierarchy else { return nil }
            let id = ObjectIdentifier(vc)
            guard seen.insert(id).inserted else { return nil }
            return box
        }
        return before - boxes.count
    }
}

private enum BannerFactory {
    static func showBanner(
        title: String,
        subtitle: String?,
        style: BannerStyle,
        on presenter: UIViewController,
        hapticsEnabled: Bool
    ) {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedSubtitle = subtitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        // De-dupe against currently queued/displayed banners.
        let dup = NotificationBannerQueue.default.banners.contains { (b: BaseNotificationBanner) in
            let t = b.titleLabel?.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if let f = b as? FloatingNotificationBanner {
                let s = f.subtitleLabel?.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                return (t == trimmedTitle && s == trimmedSubtitle)
            }
            return (t == trimmedTitle)
        }
        guard dup == false else { return }
        
        // Normalize style to 4 levels.
        let normalized: BannerStyle = {
            switch style {
            case .success: return .success
            case .info:    return .info
            case .warning: return .warning
            case .danger:  return .danger
            default:       return .success
            }
        }()
        
        // Left icon per style.
        let leftImage: UIImage? = {
            switch normalized {
            case .success: return UIImage(systemName: "checkmark.circle")
            case .info:    return UIImage(systemName: "info.circle")
            case .warning: return UIImage(systemName: "exclamationmark.triangle")
            case .danger:  return UIImage(systemName: "exclamationmark.triangle")
            default:       return UIImage(systemName: "exclamationmark.triangle")
            }
        }()
        let leftView = leftImage.map { HoundImageView(image: $0) }
        leftView?.tintColor = .white
        
        let banner = FloatingNotificationBanner(title: title, subtitle: subtitle, leftView: leftView, style: normalized)
        banner.contentMode = .scaleAspectFit
        
        // Duration scales with style + subtitle length.
        banner.duration = {
            let baseSuccess = 1.25
            var d = baseSuccess
            switch normalized {
            case .success: d = baseSuccess
            case .info:    d = 4.5
            case .warning: d = 3.0
            case .danger:  d = 2.25
            default:       d = baseSuccess
            }
            if let s = subtitle, s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false {
                let chars = s.filter { $0.isWhitespace == false }
                d += Double(chars.count) * 0.032
            }
            return d
        }()
        
        banner.backgroundColor = {
            switch normalized {
            case .success: return UIColor.systemGreen
            case .info:    return UIColor.systemBlue
            case .warning: return UIColor.houndYellow
            case .danger:  return UIColor.systemRed
            default:       return UIColor.systemGreen
            }
        }()
        
        banner.haptic = hapticsEnabled
        ? {
            switch normalized {
            case .success: return .light
            case .info:    return .medium
            case .warning: return .medium
            case .danger:  return .heavy
            default:       return .light
            }
        }()
        : .none
        
        let topInset: CGFloat = {
            let safeTop = UIApplication.keyWindow?.safeAreaInsets.top ?? 0.0
            let hasDynamicIsland = safeTop > 50.0
            let hasNotch = safeTop >= 44.0
            let isPortrait: Bool = {
                if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                    return scene.interfaceOrientation.isPortrait
                }
                return true
            }()
            let navHidden = presenter.navigationController?.isNavigationBarHidden ?? true
            if hasDynamicIsland, isPortrait, navHidden { return 44.0 }
            if hasNotch, isPortrait, navHidden { return 40.0 }
            if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let h = scene.statusBarManager?.statusBarFrame.height { return h }
            return 20.0
        }()
        
        banner.show(
            on: presenter,
            edgeInsets: UIEdgeInsets(top: topInset, left: 10, bottom: 10, right: 10),
            cornerRadius: Constant.Visual.Layer.defaultCornerRadius,
            shadowColor: UIColor.label,
            shadowOpacity: 0.5,
            shadowBlurRadius: 15,
            shadowEdgeInsets: .zero
        )
    }
}

// MARK: - Public Facade

final class PresentationManager: HoundManagerProtocol {
    
    // MARK: - HoundManagerProtocol
    
    func initialize() {
        guard didInitialize == false else {
            HoundLogger.UI.presentation.warning("\(String(describing: type(of: self))).initialize: Attempting to re-invoke initialize")
            return
        }

        didInitialize = true
    }

    static let shared = PresentationManager()

    private var didInitialize = false

    private(set) var currentPresentedViewController: UIViewController? {
        didSet {
            HoundLogger.UI.presentation.debug("currentPresentedViewController: \(currentPresentedViewController?.description ?? "none") on \(presenterStack.last?.description ?? "none")")
            //        HoundLogger.UI.presentation.debug("globalPresenterStack(live): \(presenterStack.live)")
        }
    }
    var globalPresenterStackLive: [UIViewController] { presenterStack.live }
    var globalPresenter: UIViewController? { presenterStack.last }
    
    // MARK: - State
    
    private let presenterStack: PresentationStacking
    private var queue: [UIViewController]
    
    private let dispatcher: MainQueueDispatching
    private let fetchingInformationAlertController: (UIViewController & FetchingInformationAlertControlling)
    
    init(
        presenterStack: PresentationStacking = GlobalPresenterStack(),
        dispatcher: MainQueueDispatching = MainQueueDispatcher(),
        fetchingAlertController: (UIViewController & FetchingInformationAlertControlling) = HoundFetchingAlertController()
    ) {
        self.presenterStack = presenterStack
        self.dispatcher = dispatcher
        fetchingInformationAlertController = fetchingAlertController
        queue = []
    }
    
    // MARK: - Global Presenter Management
    
    func addGlobalPresenterToStack(_ vc: UIViewController) {
        dispatcher.execute {
            self.presenterStack.clean()
            self.presenterStack.add(vc)
            
            if let current = self.currentPresentedViewController,
               self.presenterStack.live.contains(where: { $0 === current }) {
                self.currentPresentedViewController = nil
                self.presentNext()
            }
        }
    }
    
    func removeGlobalPresenterFromStack(_ vc: UIViewController) {
        dispatcher.execute { self.presenterStack.remove(vc) }
    }
    
    // MARK: - Fetching Indicator (Public)
    
    func beginFetchingInformationIndicator() {
        dispatcher.execute { self.enqueueViewController(self.fetchingInformationAlertController, forceToFront: false) }
    }
    
    func endFetchingInformationIndicator(completion: (() -> Void)? = nil) {
        dispatcher.execute {
            let alert = self.fetchingInformationAlertController
            
            guard alert.isBeingDismissed == false else {
                self.dispatcher.execute(after: 0.05) { [weak self] in
                    self?.endFetchingInformationIndicator(completion: completion)
                }
                return
            }
            guard alert.isBeingPresented == false else {
                self.dispatcher.execute(after: 0.05) { [weak self] in
                    self?.endFetchingInformationIndicator(completion: completion)
                }
                return
            }
            guard alert.presentingViewController != nil else {
                self.queue.removeAll { $0 === alert }
                if self.currentPresentedViewController === alert {
                    self.currentPresentedViewController = nil
                }
                self.presentNext()
                completion?()
                return
            }
            alert.dismiss(animated: true) { [weak self] in
                guard let self else {
                    completion?()
                    return
                }
                self.queue.removeAll { $0 === alert }
                if self.currentPresentedViewController === alert {
                    self.currentPresentedViewController = nil
                }
                self.presentNext()
                completion?()
            }
        }
    }
    
    func isViewControllerEnqueued<T: UIViewController>(_: T.Type) -> Bool {
        // Ensure the check happens on the main thread so the result is accurate
        // even if called from a background thread.
        if Thread.isMainThread {
            if self.currentPresentedViewController is T { return true }
            return self.queue.contains { $0 is T }
        }
        
        var result = false
        DispatchQueue.main.sync {
            if self.currentPresentedViewController is T {
                result = true
            }
            else {
                result = self.queue.contains { $0 is T }
            }
        }
        return result
    }
    
    /// Dismiss back to `target` unless a `barrier` appears first in the presenting chain.
    /// If `target` is not found and `barrier` is not encountered, a new `target` is enqueued.
    /// `completion` is called when the final dismiss or enqueue path finishes.
    func dismissToViewControllerIfNotPresentingOrQueued<Target: UIViewController>(
        target _: Target.Type,
        barrier barrierType: UIViewController.Type? = nil,
        animated: Bool = true,
        completion: (() -> Void)? = nil
    ) {
        dispatcher.execute {
            _ = self.presenterStack.clean()
            
            // Fast-path: if the target is already being shown or queued, we're done.
            if self.currentPresentedViewController is Target { completion?(); return }
            if self.isViewControllerEnqueued(Target.self) { completion?(); return }
            
            // Pick a stable anchor to start the upward walk:
            // - If an alert is on top, use its presenter (alerts can report nil presenters during transitions).
            // - If current is being dismissed, fall back to the last known presenter.
            guard let startVC = self.resolveAnchor(for: self.currentPresentedViewController) else {
                // No visible stack—just ensure the target exists.
                self.enqueue(Target.init(), forceToFront: true)
                completion?()
                return
            }
            
            // Walk the modal chain upward to find the first match (closest to the top).
            var walker: UIViewController? = startVC
            var firstTarget: UIViewController?
            var firstBarrier: UIViewController?
            
            while let cur = walker {
                // barrier encountered first → stop scanning
                if firstBarrier == nil, let barrierType, cur.isKind(of: barrierType) {
                    firstBarrier = cur
                    break
                }
                if firstTarget == nil, cur is Target {
                    firstTarget = cur
                    break
                }
                walker = cur.presentingViewController
            }

            // If the barrier is found first → do nothing (do not dismiss it).
            if firstBarrier != nil {
                completion?()
                return
            }

            // If target found first → dismiss from that ancestor to reveal it.
            if let destAncestor = firstTarget {
                if destAncestor === startVC {
                    completion?()
                    return
                }
                // If a transition is in-flight, chain after it to avoid racing UIKit.
                if let coord = startVC.transitionCoordinator {
                    coord.animate(alongsideTransition: nil) { [weak destAncestor] _ in
                        destAncestor?.dismiss(animated: animated, completion: completion)
                    }
                }
                else {
                    destAncestor.dismiss(animated: animated, completion: completion)
                }
                return
            }
            
            // Neither found (no barrier and no existing target) → create one.
            self.enqueue(Target.init(), forceToFront: true)
            completion?()
        }
    }

    // MARK: - Helpers

    private func shouldPreventExclusiveDuplicate(for viewController: UIViewController) -> Bool {
        guard viewController is PresentationQueueExclusive else { return false }

        let incomingType: AnyClass = type(of: viewController)

        if let current = currentPresentedViewController {
            if current.isKind(of: incomingType) { return true }
            if let navigationController = current as? UINavigationController,
               navigationController.viewControllers.contains(where: { $0.isKind(of: incomingType) }) {
                return true
            }
        }

        if queue.contains(where: { candidate in
            if candidate.isKind(of: incomingType) { return true }
            if let navigationController = candidate as? UINavigationController {
                return navigationController.viewControllers.contains { $0.isKind(of: incomingType) }
            }
            return false
        }) {
            return true
        }

        return false
    }

    private func resolveAnchor(for current: UIViewController?) -> UIViewController? {
        if let current {
            if let alert = current as? HoundAlertController {
                return alert.presentingViewController ?? resolveTopPresenter()
            }
            if current === fetchingInformationAlertController {
                return fetchingInformationAlertController.presentingViewController ?? resolveTopPresenter()
            }
            if current.isBeingDismissed {
                return resolveTopPresenter()
            }
            return current
        }
        return resolveTopPresenter()
    }

    private func resolveTopPresenter() -> UIViewController? {
        guard let root = presenterStack.last else { return nil }
        var visited = Set<ObjectIdentifier>()
        var candidate: UIViewController? = root
        while let presented = candidate?.presentedViewController,
              presented.isBeingDismissed == false {
            let identifier = ObjectIdentifier(presented)
            guard visited.insert(identifier).inserted else { break }
            candidate = presented
        }
        return candidate
    }

    // MARK: - Enqueue APIs
    
    func enqueueViewController(_ vc: UIViewController, forceToFront: Bool = false) {
        dispatcher.execute { self.enqueue(vc, forceToFront: forceToFront) }
    }

    func enqueueCriticalAlertController(_ alert: HoundAlertController) {
        dispatcher.execute { self.enqueueCriticalAlert(alert) }
    }
    
    func enqueueBanner(title: String, subtitle: String?, style: BannerStyle, onTap: (() -> Void)? = nil) {
        dispatcher.execute {
            guard let presenter = self.presenterStack.last else {
                HoundLogger.UI.presentation.error("PresentationManager.enqueueBanner: no presenter available")
                return
            }
            
            // Tap handling
            if let onTap {
                // SwiftMessages' FloatingNotificationBanner exposes `onTap`.
                // Assigning here so consumer can react.
                // Note: BannerFactory builds the banner and shows it; we can't inject the closure post-build there.
                // Workaround: temporarily set a static storage or rebuild here; simplest is to call BannerFactory then set.
                // For cleanliness, just rebuild here inline:
                let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
                let trimmedSubtitle = subtitle?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                
                // De-dupe quickly (same logic as factory).
                let dup = NotificationBannerQueue.default.banners.contains { (b: BaseNotificationBanner) in
                    let t = b.titleLabel?.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    if let f = b as? FloatingNotificationBanner {
                        let s = f.subtitleLabel?.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                        return (t == trimmedTitle && s == trimmedSubtitle)
                    }
                    return (t == trimmedTitle)
                }
                guard dup == false else { return }
                
                // Build + show with identical rules as BannerFactory (duplicated minimally to inject onTap).
                let normalized: BannerStyle = {
                    switch style {
                    case .success: return .success
                    case .info:    return .info
                    case .warning: return .warning
                    case .danger:  return .danger
                    default:       return .success
                    }
                }()
                let leftImage: UIImage? = {
                    switch normalized {
                    case .success: return UIImage(systemName: "checkmark.circle")
                    case .info:    return UIImage(systemName: "info.circle")
                    case .warning: return UIImage(systemName: "exclamationmark.triangle")
                    case .danger:  return UIImage(systemName: "exclamationmark.triangle")
                    default:       return UIImage(systemName: "exclamationmark.triangle")
                    }
                }()
                let leftView = leftImage.map { HoundImageView(image: $0) }
                leftView?.tintColor = .white
                
                let banner = FloatingNotificationBanner(title: title, subtitle: subtitle, leftView: leftView, style: normalized)
                banner.contentMode = .scaleAspectFit
                banner.onTap = onTap
                
                banner.duration = {
                    let baseSuccess = 1.25
                    var d = baseSuccess
                    switch normalized {
                    case .success: d = baseSuccess
                    case .info:    d = 4.5
                    case .warning: d = 3.0
                    case .danger:  d = 2.25
                    default:       d = baseSuccess
                    }
                    if let s = subtitle, s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false {
                        let chars = s.filter { $0.isWhitespace == false }
                        d += Double(chars.count) * 0.032
                    }
                    return d
                }()
                
                banner.backgroundColor = {
                    switch normalized {
                    case .success: return UIColor.systemGreen
                    case .info:    return UIColor.systemBlue
                    case .warning: return UIColor.houndYellow
                    case .danger:  return UIColor.systemRed
                    default:       return UIColor.systemGreen
                    }
                }()
                
                banner.haptic = !UserConfiguration.isHapticsEnabled ? .none : {
                    switch normalized {
                    case .success: return .light
                    case .info:    return .medium
                    case .warning: return .medium
                    case .danger:  return .heavy
                    default:       return .light
                    }
                }()
                
                let topInset: CGFloat = {
                    let safeTop = UIApplication.keyWindow?.safeAreaInsets.top ?? 0.0
                    let hasDynamicIsland = safeTop > 50.0
                    let hasNotch = safeTop >= 44.0
                    let isPortrait: Bool = {
                        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                            return scene.interfaceOrientation.isPortrait
                        }
                        return true
                    }()
                    let navHidden = presenter.navigationController?.isNavigationBarHidden ?? true
                    if hasDynamicIsland, isPortrait, navHidden { return 44.0 }
                    if hasNotch, isPortrait, navHidden { return 40.0 }
                    if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                       let h = scene.statusBarManager?.statusBarFrame.height { return h }
                    return 20.0
                }()
                
                banner.show(
                    on: presenter,
                    edgeInsets: UIEdgeInsets(top: topInset, left: 10, bottom: 10, right: 10),
                    cornerRadius: Constant.Visual.Layer.defaultCornerRadius,
                    shadowColor: UIColor.label,
                    shadowOpacity: 0.5,
                    shadowBlurRadius: 15,
                    shadowEdgeInsets: .zero
                )
                return
            }
            
            // No tap—use the factory path.
            BannerFactory.showBanner(
                title: title,
                subtitle: subtitle,
                style: style,
                on: presenter,
                hapticsEnabled: UserConfiguration.isHapticsEnabled
            )
        }
    }
    
    // MARK: - Internal Queue
    
    private func enqueueCriticalAlert(_ alert: HoundAlertController) {
        guard currentPresentedViewController !== alert else { return }

        queue.removeAll { $0 === alert }
        queue.removeAll { viewController in
            guard viewController !== alert else { return false }
            return viewController is HoundAlertController
        }

        if let current = currentPresentedViewController,
           current.isBeingDismissed == false,
           current.presentingViewController != nil {
            current.dismiss(animated: true)
        }

        queue.insert(alert, at: 0)
        presentNext()
    }

    private func enqueue(_ vc: UIViewController, forceToFront: Bool) {
        // Avoid duplicates by identity.
        guard currentPresentedViewController !== vc,
              queue.contains(where: { $0 === vc }) == false
        else {
            HoundLogger.UI.presentation.debug("PresentationManager.enqueue: already presented or queued \(vc)")
            return
        }

        guard shouldPreventExclusiveDuplicate(for: vc) == false else {
            HoundLogger.UI.presentation.debug("PresentationManager.enqueue: skipping duplicate \(String(describing: type(of: vc)))")
            return
        }
        
        // Special handling: merge alarms when possible.
        if let incoming = vc as? HoundAlarmAlertController {
            guard incoming.absorbedInto == nil else { return }
            if let presented = currentPresentedViewController as? HoundAlarmAlertController, presented.absorb(incoming) {
                return
            }
            for q in queue {
                if let queuedAlarm = q as? HoundAlarmAlertController, queuedAlarm.absorb(incoming) {
                    return
                }
            }
        }
        
        if forceToFront {
            queue.insert(vc, at: 0)
        }
        else {
            queue.append(vc)
        }
        presentNext()
    }
    
    private func presentNext() {
        _ = presenterStack.clean()
        
        guard let next = queue.first else {
            return
        }
        if let current = currentPresentedViewController {
            // If the currently tracked view controller no longer has a presenter
            // and its view has been detached from the window hierarchy, then it
            // has effectively been dismissed without notifying the presentation
            // manager. Clear it out so the queue can continue.
            let presenter = presenterStack.last
            if current.presentingViewController == nil,
               current.viewIfLoaded?.window == nil,
               current.parent == nil {
                HoundLogger.UI.presentation.debug("PresentationManager.presentNext: clearing stale currentPresentedViewController \(current.debugDescription)")
                currentPresentedViewController = nil
            }
            else if presenter?.presentedViewController !== current {
                HoundLogger.UI.presentation.debug("PresentationManager.presentNext: clearing mismatched currentPresentedViewController \(current.debugDescription)")
                currentPresentedViewController = nil
            }
            else {
                HoundLogger.UI.presentation.debug("PresentationManager.presentNext: already presenting \(current.debugDescription)")
                return
            }
        }
        guard let presenter = presenterStack.last,
              presenter.isBeingPresented == false,
              presenter.isBeingDismissed == false,
              presenter.presentedViewController == nil,
              presenter.viewIfLoaded?.window != nil
        else {
            _ = presenterStack.clean()
            HoundLogger.UI.presentation.debug("PresentationManager.presentNext: presenter not ready, retrying soon")
            HoundLogger.UI.presentation.debug("\tglobalPresenter \(presenterStack.last.debugDescription)")
            HoundLogger.UI.presentation.debug("\tisBeingPresented \(presenterStack.last?.isBeingPresented == true)")
            HoundLogger.UI.presentation.debug("\tisBeingDismissed \(presenterStack.last?.isBeingDismissed == true)")
            HoundLogger.UI.presentation.debug("\tpresentedViewController \(presenterStack.last?.presentedViewController.debugDescription ?? "")")
            HoundLogger.UI.presentation.debug("\twindow \(presenterStack.last?.viewIfLoaded?.window.debugDescription ?? "")\n")
            dispatcher.execute(after: 0.05) { [weak self] in
                self?.presentNext()
            }
            return
        }
        
        // Dequeue and present.
        queue.removeFirst()
        currentPresentedViewController = next
        
        presenter.present(next, animated: true) {
            self.attachDismissObserver(to: next) { [weak self, weak next] in
                guard let self, let next else { return }
                self.dispatcher.execute {
                    self.queue.removeAll { $0 === next }
                    if self.currentPresentedViewController === next {
                        self.currentPresentedViewController = nil
                    }
                    self.presentNext()
                }
            }
        }
    }
    
    /// Manually notify the presentation manager that a view controller has been
    /// dismissed. This is used for presentation styles that do not provide a
    /// presentation controller delegate callback.
    func notifyDismissal(of vc: UIViewController) {
        dispatcher.execute {
            self.queue.removeAll { $0 === vc }
            if self.currentPresentedViewController === vc {
                self.currentPresentedViewController = nil
            }
            self.presentNext()
        }
    }
    
    // MARK: - Dismiss Observers
    
    private func attachDismissObserver(to vc: UIViewController, onDidDismiss: @escaping () -> Void) {
        // UIActivityViewController manages its own dismissal internally and does not
        // reliably trigger `UIPresentationControllerDelegate` callbacks. To ensure
        // the presentation queue continues after it disappears, hook into the
        // activity controller's completion handler and notify when it finishes.
        if let activityVC = vc as? UIActivityViewController {
            let originalHandler = activityVC.completionWithItemsHandler
            activityVC.completionWithItemsHandler = { activityType, completed, items, error in
                originalHandler?(activityType, completed, items, error)
                onDidDismiss()
            }
            return
        }
        
        guard let pc = vc.presentationController else { return }
        let delegate = AdaptiveDismissDelegate(onDidDismiss: onDidDismiss)
        objc_setAssociatedObject(vc, &AssocKeys.presentationDelegateKey, delegate, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        pc.delegate = delegate
    }
}

// MARK: - Static Convenience (optional)

extension PresentationManager {
    
    static var globalPresenter: UIViewController? { shared.globalPresenter }
    static var currentPresentedViewController: UIViewController? { shared.currentPresentedViewController }
    
    static func addGlobalPresenterToStack(_ vc: UIViewController) { shared.addGlobalPresenterToStack(vc) }
    static func removeGlobalPresenterFromStack(_ vc: UIViewController) { shared.removeGlobalPresenterFromStack(vc) }
    
    static func beginFetchingInformationIndicator() { shared.beginFetchingInformationIndicator() }
    static func endFetchingInformationIndicator(completion: (() -> Void)? = nil) { shared.endFetchingInformationIndicator(completion: completion) }
    
    static func isViewControllerEnqueued<T: UIViewController>(_: T.Type) -> Bool { shared.isViewControllerEnqueued(T.self) }
    
    static func dismissToViewControllerIfNotPresentingOrQueued<Target: UIViewController>(
        target: Target.Type,
        barrier: UIViewController.Type? = nil,
        completion: (() -> Void)? = nil
    ) {
        shared.dismissToViewControllerIfNotPresentingOrQueued(target: target, barrier: barrier, completion: completion)
    }
    
    static func enqueueViewController(_ vc: UIViewController, forceToFront: Bool = false) { shared.enqueueViewController(vc, forceToFront: forceToFront) }
    static func enqueueCriticalAlertController(_ alert: HoundAlertController) { shared.enqueueCriticalAlertController(alert) }
    static func enqueueBanner(title: String, subtitle: String?, style: BannerStyle, onTap: (() -> Void)? = nil) {
        shared.enqueueBanner(title: title, subtitle: subtitle, style: style, onTap: onTap)
    }
    
    static func notifyDismissal(of vc: UIViewController) { shared.notifyDismissal(of: vc) }
}
