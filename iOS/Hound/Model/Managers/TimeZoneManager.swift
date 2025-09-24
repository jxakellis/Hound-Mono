//
//  TimeZoneManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/28/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation
import UIKit

protocol NotificationCenterObserving {
    func addObserver(
        forName name: NSNotification.Name?,
        object obj: Any?,
        queue: OperationQueue?,
        using block: @escaping @Sendable (Notification) -> Void
    ) -> NSObjectProtocol
    func removeObserver(_ observer: NSObjectProtocol)
    func post(name: NSNotification.Name, object: Any?)
}

extension NotificationCenter: NotificationCenterObserving {
    func removeObserver(_ observer: NSObjectProtocol) {
        removeObserver(observer, name: nil, object: nil)
    }
}

protocol TimeZoneTimer: AnyObject {
    func invalidate()
}

extension Timer: TimeZoneTimer {}

protocol TimeZoneTimerScheduling {
    func makeRepeatingTimer(interval: TimeInterval, handler: @escaping (TimeZoneTimer) -> Void) -> TimeZoneTimer
    func addToRunLoop(timer: TimeZoneTimer)
}

struct TimeZoneTimerScheduler: TimeZoneTimerScheduling {
    func makeRepeatingTimer(interval: TimeInterval, handler: @escaping (TimeZoneTimer) -> Void) -> TimeZoneTimer {
        Timer(timeInterval: interval, repeats: true) { timer in
            handler(timer)
        }
    }

    func addToRunLoop(timer: TimeZoneTimer) {
        guard let timer = timer as? Timer else { return }
        RunLoop.main.add(timer, forMode: .common)
    }
}

protocol TimeZonePresentationManaging {
    var isMainInterfaceLoaded: Bool { get }
    func enqueue(viewController: UIViewController)
    func dismissToServerSync()
}

struct TimeZonePresentationManagerAdapter: TimeZonePresentationManaging {
    var isMainInterfaceLoaded: Bool {
        PresentationManager.shared.globalPresenterStackLive.contains { $0 is MainTabBarController }
    }

    func enqueue(viewController: UIViewController) {
        PresentationManager.enqueueViewController(viewController)
    }

    func dismissToServerSync() {
        PresentationManager.dismissToViewControllerIfNotPresentingOrQueued(target: ServerSyncVC.self)
    }
}

protocol DeviceTimeZoneSyncing {
    func updateDeviceTimeZoneOnServer()
}

struct DeviceTimeZoneSyncService: DeviceTimeZoneSyncing {
    func updateDeviceTimeZoneOnServer() {
        guard UserInformation.userId != nil, AuthManager.signInMethod != nil else {
            HoundLogger.App.configuration.error("TimeZoneManager.updateDeviceTimeZoneOnServer: Unable to send time zone to server")
            return
        }

        let body: JSONRequestBody = [
            Constant.Key.userConfigurationDeviceTimeZone.rawValue: .string(UserConfiguration.deviceTimeZone.identifier)
        ]
        UserRequest.update(
            body: body,
            errorAlert: .automaticallyAlertForNone
        ) { _, _ in }
    }
}

protocol TimeZoneReloadMessageDisplaying: AnyObject {
    var text: String? { get set }
}

extension HoundLabel: TimeZoneReloadMessageDisplaying {}

struct TimeZoneReloadAlert {
    let viewController: UIViewController
    let messageLabel: TimeZoneReloadMessageDisplaying
}

protocol TimeZoneReloadAlertCreating {
    func makeReloadAlert(initialCountdown: Int) -> TimeZoneReloadAlert
}

struct TimeZoneReloadAlertFactory: TimeZoneReloadAlertCreating {
    func makeReloadAlert(initialCountdown: Int) -> TimeZoneReloadAlert {
        let alertController = HoundAlertController(title: TimeZoneManager.LocalConstant.reloadAlertTitle, message: nil)

        let messageLabel = HoundLabel()
        messageLabel.font = Constant.Visual.Font.primaryRegularLabel
        messageLabel.textAlignment = .center
        messageLabel.numberOfLines = 0
        messageLabel.text = String(format: TimeZoneManager.LocalConstant.reloadCountdownFormat, initialCountdown)
        alertController.addView(messageLabel)

        return TimeZoneReloadAlert(viewController: alertController, messageLabel: messageLabel)
    }
}

final class TimeZoneManager: HoundManagerProtocol {

    enum LocalConstant {
        static let reloadCountdownInterval: TimeInterval = 1.0
        static let reloadCountdownStart = 5
        static let reloadAlertTitle = "New Time Zone Detected"
        static let reloadCountdownFormat = "Reloading Hound in %d..."
    }

    // MARK: - HoundManagerProtocol

    func initialize() {
        guard didInitialize == false else {
            HoundLogger.App.configuration.warning("\(String(describing: type(of: self))).initialize: Attempting to re-invoke initialize")
            return
        }

        didInitialize = true
        updateDeviceTimeZoneOnServer()
    }

    static let shared = TimeZoneManager()

    private var didInitialize = false

    private var systemObserver: NSObjectProtocol?
    private var reloadCountdownTimer: TimeZoneTimer?
    private var reloadCountdownRemaining: Int?
    private var reloadMessageLabel: TimeZoneReloadMessageDisplaying?

    private let notificationCenter: NotificationCenterObserving
    private let deviceTimeZoneSyncService: DeviceTimeZoneSyncing
    private let presentationManager: TimeZonePresentationManaging
    private let timerScheduler: TimeZoneTimerScheduling
    private let reloadAlertFactory: TimeZoneReloadAlertCreating

    init(
        notificationCenter: NotificationCenterObserving = NotificationCenter.default,
        deviceTimeZoneSyncService: DeviceTimeZoneSyncing = DeviceTimeZoneSyncService(),
        presentationManager: TimeZonePresentationManaging = TimeZonePresentationManagerAdapter(),
        timerScheduler: TimeZoneTimerScheduling = TimeZoneTimerScheduler(),
        reloadAlertFactory: TimeZoneReloadAlertCreating = TimeZoneReloadAlertFactory()
    ) {
        self.notificationCenter = notificationCenter
        self.deviceTimeZoneSyncService = deviceTimeZoneSyncService
        self.presentationManager = presentationManager
        self.timerScheduler = timerScheduler
        self.reloadAlertFactory = reloadAlertFactory

        systemObserver = notificationCenter.addObserver(
            forName: .NSSystemTimeZoneDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.systemTimeZoneDidChange()
        }

        deviceTimeZoneSyncService.updateDeviceTimeZoneOnServer()
    }

    deinit {
        if let systemObserver {
            notificationCenter.removeObserver(systemObserver)
        }
        reloadCountdownTimer?.invalidate()
    }

    // MARK: - Functions

    func systemTimeZoneDidChange() {
        deviceTimeZoneSyncService.updateDeviceTimeZoneOnServer()
        notificationCenter.post(name: .didUpdateUserTimeZone, object: nil)
        showReloadAlertIfNeeded()
    }

    private func showReloadAlertIfNeeded() {
        guard reloadCountdownTimer == nil else { return }
        guard presentationManager.isMainInterfaceLoaded else { return }

        reloadCountdownRemaining = LocalConstant.reloadCountdownStart

        let alert = reloadAlertFactory.makeReloadAlert(initialCountdown: LocalConstant.reloadCountdownStart)
        reloadMessageLabel = alert.messageLabel
        presentationManager.enqueue(viewController: alert.viewController)

        let timer = timerScheduler.makeRepeatingTimer(interval: LocalConstant.reloadCountdownInterval) { [weak self] timer in
            self?.handleReloadCountdownTick(timer: timer)
        }

        reloadCountdownTimer = timer
        timerScheduler.addToRunLoop(timer: timer)
    }

    private func handleReloadCountdownTick(timer: TimeZoneTimer) {
        guard var remainingCountdown = reloadCountdownRemaining else {
            timer.invalidate()
            reloadCountdownTimer = nil
            return
        }

        remainingCountdown -= 1

        guard remainingCountdown > 0 else {
            timer.invalidate()
            reloadCountdownTimer = nil
            reloadCountdownRemaining = nil
            reloadMessageLabel = nil
            presentationManager.dismissToServerSync()
            return
        }

        reloadCountdownRemaining = remainingCountdown
        reloadMessageLabel?.text = String(format: LocalConstant.reloadCountdownFormat, remainingCountdown)
    }

    func updateDeviceTimeZoneOnServer() {
        deviceTimeZoneSyncService.updateDeviceTimeZoneOnServer()
    }
}
