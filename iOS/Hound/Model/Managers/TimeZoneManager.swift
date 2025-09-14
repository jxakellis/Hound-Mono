//
//  TimeZoneManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/28/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation
import UIKit

final class TimeZoneManager: HoundManager {
    
    // MARK: - HoundManager
    
    func initialize() {
        _ = self
    }
    
    static let shared = TimeZoneManager()

    private var systemObserver: NSObjectProtocol?
    private var reloadCountdownTimer: Timer?

    private init() {
        systemObserver = NotificationCenter.default.addObserver(
            forName: .NSSystemTimeZoneDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.systemTimeZoneDidChange()
        }

        updateDeviceTimeZoneOnServer()
    }

    deinit {
        if let systemObserver {
            NotificationCenter.default.removeObserver(systemObserver)
        }
    }
    
    // MARK: - Functions

    private func systemTimeZoneDidChange() {
        updateDeviceTimeZoneOnServer()
        NotificationCenter.default.post(name: .didUpdateUserTimeZone, object: nil)
        showReloadAlertIfNeeded()
    }

    private func showReloadAlertIfNeeded() {
        guard reloadCountdownTimer == nil else { return }
        let isAppLoaded = PresentationManager.shared.globalPresenterStackLive.contains { $0 is MainTabBarController }
        guard isAppLoaded else { return }

        var countdown = 5
        let alertController = HoundAlertController(title: "New Time Zone Detected", message: nil)

        let messageLabel = HoundLabel()
        messageLabel.font = Constant.Visual.Font.primaryRegularLabel
        messageLabel.textAlignment = .center
        messageLabel.numberOfLines = 0
        messageLabel.text = "Reloading Hound in \(countdown)..."
        alertController.addView(messageLabel)

        PresentationManager.enqueueViewController(alertController)

        reloadCountdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
            guard let self = self else {
                timer.invalidate()
                return
            }
            countdown -= 1
            if countdown > 0 {
                messageLabel.text = "Reloading Hound in \(countdown)..."
            }
            else {
                timer.invalidate()
                self.reloadCountdownTimer = nil
                PresentationManager.dismissToViewControllerIfNotPresentingOrQueued(target: ServerSyncVC.self)
            }
        }
        if let timer = reloadCountdownTimer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    func updateDeviceTimeZoneOnServer() {
        guard UserInformation.userId != nil, AuthManager.signInMethod != nil else {
            HoundLogger.general.error("TimeZoneManager.updateDeviceTimeZoneOnServer: Unable to send time zone to server")
            return
        }
        // device time zone is a calculated property so it already updated itself locally. just need to send to server
        let body: JSONRequestBody = [
            Constant.Key.userConfigurationDeviceTimeZone.rawValue: .string(UserConfiguration.deviceTimeZone.identifier)
        ]
        UserRequest.update(errorAlert: .automaticallyAlertForNone, body: body) { _, _ in }
    }
}
