//
//  HoundError.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/22/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

protocol HoundErrorType {
    var code: String { get }
}

extension HoundErrorType where Self: RawRepresentable, RawValue == String {
    var code: String { rawValue }
}

class HoundError: Error {
    // MARK: - Properties

    /// Constant code of error. When HoundErrors are accessed from the Error Constant enum, they calculated properties. That means each time a HoundError is accessed, it's description might have changed. However, it's code and type will always be the same.
    private(set) var code: String
    /// Dynamic descripton of error. When HoundErrors are accessed from the Error Constant enum, they calculated properties. That means each time a HoundError is accessed, it's description might have changed. However, it's name and type will always be the same.
    private(set) var description: String

    /// If a HoundError is generated, a banner is shown for it, and the user taps the banner, this is the action that will be taken (after the banner is tapped).
    private(set) var onTap: () -> Void
    private(set) var canAlert: Bool

    // MARK: - Main

    init(code: any HoundErrorType, description: String, onTap: (() -> Void)?, canAlert: Bool = true) {
        let codeValue = code.code
        self.code = codeValue
        self.description = description
        let userId = UserInformation.userId
        self.canAlert = canAlert

        /// If onTap isn't specified, this is the default action to take.
        let defaultOnTap: (() -> Void) = {
            var message = "Code: \(codeValue)\nDescription: \(description)"
            if let userId {
                message.append("\nSupport ID: \(userId)")
            }

            let errorInformationAlertController = HoundAlertController(title: "Error Information", message: message)
            let copyAlertAction = HoundAlertController.Action(title: "Copy", style: .default) { _ in
                UIPasteboard.general.setPasteboard(string: message)
            }
            let cancelAlertAction = HoundAlertController.Action(title: "Cancel", style: .cancel)
            errorInformationAlertController.addAction(copyAlertAction)
            errorInformationAlertController.addAction(cancelAlertAction)
            PresentationManager.enqueueViewController(errorInformationAlertController)
        }

        self.onTap = onTap ?? defaultOnTap
    }

    // MARK: - Functions

    /// Alerts the user to this error. If the error is an appVersionOutdated error, presents a undismissable alert to update the app (bricking Hound until they update). Otherwise, presents a banner about the error
    func alert() {
        HoundLogger.Diagnostics.errors.error("HoundError.error().alert(): Alerting user for error: \(description)")
        
        guard canAlert else {
            HoundLogger.Diagnostics.errors.debug("HoundError.error().alert(): Not alerting user because canAlert is false")
            return
        }

        guard code != Constant.Error.APIGeneralResponse.appVersionOutdated.error(requestId: -1).code else {
            guard PresentationManager.isViewControllerEnqueued(AppVersionOutdatedVC.self) == false else { return }
            let vc = AppVersionOutdatedVC()
            PresentationManager.enqueueViewController(vc)
            return
        }

        guard code != Constant.Error.APIFamilyReponse.limitFamilyMemberExceeded.error(requestId: -1).code else {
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

    init(code: any HoundErrorType, description: String, onTap: (() -> Void)?, canAlert: Bool = true, requestId: Int) {
        self.requestId = requestId
        let userId = UserInformation.userId
        let codeValue = code.code

        /// If onTap isn't specified, this is the default action to take.
        let defaultOnTap: (() -> Void) = {
            var message = "Code: \(codeValue)\nDescription: \(description)\nRequest ID: \(requestId)"
            if let userId {
                message.append("\nSupport ID: \(userId)")
            }

            let errorInformationAlertController = HoundAlertController(title: "Error Information", message: message)
            let copyAlertAction = HoundAlertController.Action(title: "Copy", style: .default) { _ in
                UIPasteboard.general.setPasteboard(string: message)
            }
            let cancelAlertAction = HoundAlertController.Action(title: "Cancel", style: .cancel)
            errorInformationAlertController.addAction(copyAlertAction)
            errorInformationAlertController.addAction(cancelAlertAction)
            PresentationManager.enqueueViewController(errorInformationAlertController)
        }

        super.init(code: code, description: description, onTap: onTap ?? defaultOnTap, canAlert: canAlert)
    }
}
