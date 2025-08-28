//
//  PresentationManager.swift
//
//  Created by Jonathan Xakellis.
//  Refactor: split into public facade + internal helpers, auto-hop to main thread.
//

import NotificationBannerSwift
import ObjectiveC
import SnapKit
import SwiftMessages
import UIKit

// MARK: - Internal Utilities

private func onMain(_ work: @escaping () -> Void) {
    if Thread.isMainThread { work() }
    else { DispatchQueue.main.async(execute: work) }
}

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

// Polls only for UIAlertController(.alert) (Apple forbids setting its presentation delegate).
private enum AlertDismissPoller {
    static func start(for alert: UIViewController, onDidDismiss: @escaping () -> Void) {
        func tick() {
            if alert.presentingViewController == nil {
                onDidDismiss()
                return
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05, execute: tick)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.10, execute: tick)
    }
}

// Manages the weak stack of global presenters.
private final class GlobalPresenterStack {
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

public final class PresentationManager {
    
    // Singleton-style usage to keep state centralized
    public static let shared = PresentationManager()
    
    // Expose read-only current + stack for logging/debugging
    public var currentPresentedViewController: UIViewController? {
        didSet {
            HoundLogger.general.debug("currentPresentedViewController: \(currentPresentedViewController?.description ?? "none") on \(presenterStack.last?.description ?? "none")")
            HoundLogger.general.debug("globalPresenterStack(live): \(presenterStack.live)")
        }
    }
    public var globalPresenterStackLive: [UIViewController] { presenterStack.live }
    public var globalPresenter: UIViewController? { presenterStack.last }
    
    // MARK: - State
    
    private let presenterStack = GlobalPresenterStack()
    private var queue: [UIViewController] = []
    
    private lazy var fetchingInformationAlertController: UIAlertController = {
        let alert = UIAlertController(title: "Fetching Information...", message: nil, preferredStyle: .alert)
        alert.view.translatesAutoresizingMaskIntoConstraints = false
        
        let spinner = UIActivityIndicatorView(style: .medium)
        spinner.translatesAutoresizingMaskIntoConstraints = false
        spinner.startAnimating()
        alert.view.addSubview(spinner)
        
        NSLayoutConstraint.activate([
            alert.view.heightAnchor.constraint(equalToConstant: 90),
            spinner.bottomAnchor.constraint(equalTo: alert.view.bottomAnchor, constant: -20),
            spinner.centerXAnchor.constraint(equalTo: alert.view.centerXAnchor)
        ])
        return alert
    }()
    
    private init() {}
    
    // MARK: - Global Presenter Management (Public)
    
    public func addGlobalPresenterToStack(_ vc: UIViewController) {
        onMain {
            self.presenterStack.clean()
            self.presenterStack.add(vc)
            
            if let current = self.currentPresentedViewController,
               self.presenterStack.live.contains(where: { $0 === current }) {
                self.currentPresentedViewController = nil
                self.presentNext()
            }
        }
    }
    
    public func removeGlobalPresenterFromStack(_ vc: UIViewController) {
        onMain { self.presenterStack.remove(vc) }
    }
    
    // MARK: - Fetching Indicator (Public)
    
    public func beginFetchingInformationIndicator() {
        onMain { self.enqueue(self.fetchingInformationAlertController, forceToFront: false) }
    }
    
    public func endFetchingInformationIndicator(completion: (() -> Void)? = nil) {
        onMain {
            let alert = self.fetchingInformationAlertController
            
            guard alert.isBeingDismissed == false else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                    self.endFetchingInformationIndicator(completion: completion)
                }
                return
            }
            guard alert.isBeingPresented == false else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                    self.endFetchingInformationIndicator(completion: completion)
                }
                return
            }
            guard alert.presentingViewController != nil else {
                self.queue.removeAll { $0 === alert }
                completion?()
                return
            }
            alert.dismiss(animated: true) { completion?() }
        }
    }
    
    public func isViewControllerEnqueued<T: UIViewController>(_: T.Type) -> Bool {
        var result = false
        onMain {
            if self.currentPresentedViewController is T {
                result = true
            }
            else {
                result = self.queue.contains { $0 is T }
            }
        }
        return result
    }
    
    /// Dismiss back to `Destination` unless a `Check` appears first in the presenting chain (barrier).
    /// If `Destination` is not found and `Check` is not encountered, a new `Destination` is enqueued.
    /// `completion` is called when the final dismiss or enqueue path finishes.
    public func dismissToViewControllerIfNotPresentingOrQueued<Destination: UIViewController, Check: UIViewController>(
        destination: Destination.Type,
        check: Check.Type,
        animated: Bool = true,
        completion: (() -> Void)? = nil
    ) {
        onMain {
            _ = self.presenterStack.clean()
            
            // Fast-path: if Destination is already the one being shown or queued, we're done.
            if self.currentPresentedViewController is Destination { completion?(); return }
            if self.isViewControllerEnqueued(Destination.self) { completion?(); return }
            
            // Pick a stable anchor to start the upward walk:
            // - If an alert is on top, use its presenter (alerts can report nil presenters during transitions).
            // - If current is being dismissed, fall back to the last known presenter.
            let anchor: UIViewController? = {
                if let current = self.currentPresentedViewController {
                    if let alert = current as? UIAlertController {
                        return alert.presentingViewController ?? self.presenterStack.last
                    }
                    if current.isBeingDismissed { return self.presenterStack.last }
                    return current
                }
                return self.presenterStack.last
            }()
            
            guard let startVC = anchor else {
                // No visible stack—just ensure Destination exists.
                self.enqueue(Destination.init(), forceToFront: true)
                completion?()
                return
            }
            
            // Walk the modal chain upward to find the first match (closest to the top).
            var walker: UIViewController? = startVC
            var firstDestination: UIViewController?
            var firstCheck: UIViewController?
            
            while let cur = walker {
                // barrier encountered first → stop scanning
                // TODO BUG WITH WALKER LOGIC
                // if current presented vc is a alter controller (e.g. the fetching alert controller), then presentingViewController is nil. thus we never walk through the hierarchy
                // currentPresentedViewController: <UIAlertController: 0x103018200> on <Hound.SettingsFamilyVC: 0x1048ec600>
                // 15:57:21 [General] globalPresenterStack(live): [<Hound.ServerSyncVC: 0x103021e00>, <Hound.HoundIntroductionVC: 0x10312fc00>, <Hound.SettingsPagesTableVC: 0x103169a00>, <Hound.MainTabBarController: 0x103159000>, <Hound.SettingsFamilyVC: 0x1048ec600>]
                if firstCheck == nil, cur is Check { firstCheck = cur; break }
                if firstDestination == nil, cur is Destination { firstDestination = cur; break }
                walker = cur.presentingViewController
            }
            
            // If the barrier (Check) is found first → do nothing (do not dismiss it).
            if firstCheck != nil {
                completion?()
                return
            }
            
            // If Destination found first → dismiss from that ancestor to reveal it.
            if let destAncestor = firstDestination {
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
            
            // Neither found (no barrier and no existing Destination) → create one.
            self.enqueue(Destination.init(), forceToFront: true)
            completion?()
        }
    }
    
    // MARK: - Enqueue APIs (Public)
    
    public func enqueueViewController(_ vc: UIViewController, forceToFront: Bool = false) {
        onMain { self.enqueue(vc, forceToFront: forceToFront) }
    }
    
    public func enqueueAlert(_ alert: UIAlertController, forceToFront: Bool = false) {
        guard alert.preferredStyle == .alert else { return }
        onMain { self.enqueue(alert, forceToFront: forceToFront) }
    }
    
    public func enqueueActionSheet(_ sheet: UIAlertController, sourceView: UIView) {
        guard sheet.preferredStyle == .actionSheet else { return }
        onMain {
            if UIDevice.current.userInterfaceIdiom == .pad {
                sheet.popoverPresentationController?.sourceView = sourceView
                sheet.popoverPresentationController?.sourceRect = sourceView.bounds
                sheet.popoverPresentationController?.permittedArrowDirections = [.up, .down]
            }
            self.enqueue(sheet, forceToFront: false)
        }
    }
    
    public func enqueueBanner(title: String, subtitle: String?, style: BannerStyle, onTap: (() -> Void)? = nil) {
        onMain {
            guard let presenter = self.presenterStack.last else {
                HoundLogger.general.error("PresentationManager.enqueueBanner: no presenter available")
                return
            }
            
            // Tap handling
            if let onTap = onTap {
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
    
    private func enqueue(_ vc: UIViewController, forceToFront: Bool) {
        // Avoid duplicates by identity.
        guard currentPresentedViewController !== vc,
              queue.contains(where: { $0 === vc }) == false
        else {
            HoundLogger.general.debug("PresentationManager.enqueue: already presented or queued \(vc)")
            return
        }
        
        // Special handling: merge alarms when possible.
        if let incoming = vc as? HoundAlarmAlertController {
            guard incoming.dogUUID != nil, incoming.reminders != nil else { return }
            if let presented = currentPresentedViewController as? HoundAlarmAlertController, presented.absorb(incoming) {
                return
            }
            for q in queue {
                if let queuedAlarm = q as? HoundAlarmAlertController, queuedAlarm.absorb(incoming) {
                    return
                }
            }
        }
        
        if forceToFront { queue.insert(vc, at: 0) }
        else { queue.append(vc) }
        presentNext()
    }
    
    private func presentNext() {
        _ = presenterStack.clean()
        
        guard let next = queue.first else {
            HoundLogger.general.debug("PresentationManager.presentNext: queue empty \(queue)")
            return
        }
        guard currentPresentedViewController == nil else {
            HoundLogger.general.debug("PresentationManager.presentNext: already presenting \(currentPresentedViewController.debugDescription)")
            return
        }
        guard let presenter = presenterStack.last,
              presenter.isBeingPresented == false,
              presenter.isBeingDismissed == false,
              presenter.presentedViewController == nil,
              presenter.viewIfLoaded?.window != nil
        else {
            _ = presenterStack.clean()
            HoundLogger.general.debug("PresentationManager.presentNext: presenter not ready, retrying soon")
            HoundLogger.general.debug("\tglobalPresenter \(presenterStack.last.debugDescription)")
            HoundLogger.general.debug("\tisBeingPresented \(presenterStack.last?.isBeingPresented == true)")
            HoundLogger.general.debug("\tisBeingDismissed \(presenterStack.last?.isBeingDismissed == true)")
            HoundLogger.general.debug("\tpresentedViewController \(presenterStack.last?.presentedViewController.debugDescription ?? "")")
            HoundLogger.general.debug("\twindow \(presenterStack.last?.viewIfLoaded?.window.debugDescription ?? "")\n")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
                self?.presentNext()
            }
            return
        }
        
        // Dequeue and present.
        queue.removeFirst()
        currentPresentedViewController = next
        
        presenter.present(next, animated: true) {
            self.attachDismissObserver(to: next) { [weak self, weak next] in
                guard let self = self, let next = next else { return }
                onMain {
                    self.queue.removeAll { $0 === next }
                    if self.currentPresentedViewController === next {
                        self.currentPresentedViewController = nil
                    }
                    self.presentNext()
                }
            }
        }
    }
    
    // MARK: - Dismiss Observers
    
    private func attachDismissObserver(to vc: UIViewController, onDidDismiss: @escaping () -> Void) {
        if let alert = vc as? UIAlertController, alert.preferredStyle == .alert {
            // Forbidden to set delegate on alert-style alerts; poll instead.
            AlertDismissPoller.start(for: alert, onDidDismiss: onDidDismiss)
            return
        }
        guard let pc = vc.presentationController else { return }
        let delegate = AdaptiveDismissDelegate(onDidDismiss: onDidDismiss)
        objc_setAssociatedObject(vc, &AssocKeys.presentationDelegateKey, delegate, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        pc.delegate = delegate
    }
}

// MARK: - Static Convenience (optional)

public extension PresentationManager {
    
    static var globalPresenter: UIViewController? { shared.globalPresenter }
    static var currentPresentedViewController: UIViewController? { shared.currentPresentedViewController }
    
    static func addGlobalPresenterToStack(_ vc: UIViewController) { shared.addGlobalPresenterToStack(vc) }
    static func removeGlobalPresenterFromStack(_ vc: UIViewController) { shared.removeGlobalPresenterFromStack(vc) }
    
    static func beginFetchingInformationIndicator() { shared.beginFetchingInformationIndicator() }
    static func endFetchingInformationIndicator(completion: (() -> Void)? = nil) { shared.endFetchingInformationIndicator(completion: completion) }
    
    static func isViewControllerEnqueued<T: UIViewController>(_: T.Type) -> Bool { shared.isViewControllerEnqueued(T.self) }
    
    static func dismissToViewControllerIfNotPresentingOrQueued<Destination: UIViewController, Check: UIViewController>(
        destination: Destination.Type,
        check: Check.Type,
        completion: (() -> Void)? = nil
    ) {
        shared.dismissToViewControllerIfNotPresentingOrQueued(destination: destination, check: check, completion: completion)
    }
    
    static func enqueueViewController(_ vc: UIViewController, forceToFront: Bool = false) { shared.enqueueViewController(vc, forceToFront: forceToFront) }
    static func enqueueAlert(_ alert: UIAlertController, forceToFront: Bool = false) { shared.enqueueAlert(alert, forceToFront: forceToFront) }
    static func enqueueActionSheet(_ sheet: UIAlertController, sourceView: UIView) { shared.enqueueActionSheet(sheet, sourceView: sourceView) }
    static func enqueueBanner(title: String, subtitle: String?, style: BannerStyle, onTap: (() -> Void)? = nil) {
        shared.enqueueBanner(title: title, subtitle: subtitle, style: style, onTap: onTap)
    }
}
