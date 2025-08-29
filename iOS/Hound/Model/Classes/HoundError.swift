//
//  HoundError.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/22/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

class HoundError: Error {
    // MARK: - Properties

    /// Constant name of error. When HoundErrors are accessed from the Error Constant enum, they calculated properties. That means each time a HoundError is accessed, it's description might have changed. However, it's name and type will always be the same.
    private(set) var name: String
    /// Dynamic descripton of error. When HoundErrors are accessed from the Error Constant enum, they calculated properties. That means each time a HoundError is accessed, it's description might have changed. However, it's name and type will always be the same.
    private(set) var description: String

    /// If a HoundError is generated, a banner is shown for it, and the user taps the banner, this is the action that will be taken (after the banner is tapped).
    private(set) var onTap: () -> Void
    private(set) var canAlert: Bool

    // MARK: - Main

    init(name: String, description: String, onTap: (() -> Void)?, canAlert: Bool = true) {
        self.name = name
        self.description = description
        let userId = UserInformation.userId
        self.canAlert = canAlert

        /// If onTap isn't specified, this is the default action to take.
        let defaultOnTap: (() -> Void) = {
            var message = "Name: \(name)\nDescription: \(description)"
            if let userId = userId {
                message.append("\nSupport ID: \(userId)")
            }

            let errorInformationAlertController = HoundAlertController(title: "Error Information", message: message, preferredStyle: .alert)
            let copyAlertAction = HoundAlertController.Action(title: "Copy to Clipboard", style: .default) { _ in
                UIPasteboard.general.setPasteboard(string: message)
            }
            let cancelAlertAction = HoundAlertController.Action(title: "Cancel", style: .cancel)
            errorInformationAlertController.addAction(copyAlertAction)
            errorInformationAlertController.addAction(cancelAlertAction)
            PresentationManager.enqueueAlert(errorInformationAlertController)
        }

        self.onTap = onTap ?? defaultOnTap
    }

    // MARK: - Functions

    /// Alerts the user to this error. If the error is an appVersionOutdated error, presents a undismissable alert to update the app (bricking Hound until they update). Otherwise, presents a banner about the error
    func alert() {
        HoundLogger.general.error("HoundError.alert(): Alerting user for error: \(description)")
        
        guard canAlert else {
            HoundLogger.general.debug("HoundError.alert(): Not alerting user because canAlert is false")
            return
        }

        guard name != Constant.Error.GeneralResponseError.appVersionOutdated(requestId: -1).name else {
            guard PresentationManager.isViewControllerEnqueued(AppVersionOutdatedVC.self) == false else { return }
            let vc = AppVersionOutdatedVC()
            PresentationManager.enqueueViewController(vc)
            return
        }

        guard name != Constant.Error.FamilyResponseError.limitFamilyMemberExceeded(requestId: -1).name else {
            guard PresentationManager.isViewControllerEnqueued(LimitExceededViewController.self) == false else { return }
            let vc = LimitExceededViewController()
            PresentationManager.enqueueViewController(vc)
            return
        }

        PresentationManager.enqueueBanner(title: Constant.Visual.BannerText.errorAlertTitle, subtitle: description, style: .danger) {
            self.onTap()
        }
    }
}

final class HoundServerError: HoundError {
    // MARK: - Properties

    /// The requestId of a request to the Hound server that failed and generated an error
    private(set) var requestId: Int

    // MARK: - Main

    init(name: String, description: String, onTap: (() -> Void)?, canAlert: Bool = true, requestId: Int) {
        self.requestId = requestId
        let userId = UserInformation.userId

        /// If onTap isn't specified, this is the default action to take.
        let defaultOnTap: (() -> Void) = {
            var message = "Name: \(name)\nDescription: \(description)\nRequest ID: \(requestId)"
            if let userId = userId {
                message.append("\nSupport ID: \(userId)")
            }

            let errorInformationAlertController = HoundAlertController(title: "Error Information", message: message, preferredStyle: .alert)
            let copyAlertAction = HoundAlertController.Action(title: "Copy to Clipboard", style: .default) { _ in
                UIPasteboard.general.setPasteboard(string: message)
            }
            let cancelAlertAction = HoundAlertController.Action(title: "Cancel", style: .cancel)
            errorInformationAlertController.addAction(copyAlertAction)
            errorInformationAlertController.addAction(cancelAlertAction)
            PresentationManager.enqueueAlert(errorInformationAlertController)
        }

        super.init(name: name, description: description, onTap: onTap ?? defaultOnTap, canAlert: canAlert)
    }
}
