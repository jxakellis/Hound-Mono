//
//  HoundConfirmationAlertController.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/23/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class HoundConfirmationAlertController: HoundAlertController {

    enum Style {
        case discardChanges
        case delete
        case signOut
        case deleteAccount
        case leaveFamily
        case deleteFamily
        case custom(
            defaultTitle: String?,
            defaultMessage: String?,
            confirmActionTitle: String,
            confirmActionStyle: AlertActionStyle,
            cancelActionTitle: String? = LocalConstant.defaultCancelActionTitle
        )
    }

    private enum LocalConstant {
        static let defaultCancelActionTitle = "Cancel"
        static let discardChangesTitle = "Discard Changes"
        static let discardChangesMessage = "Are you sure you want to exit without saving?"
        static let discardChangesConfirmActionTitle = "Discard"
        static let deleteTitle = "Delete"
        static let deleteMessage = "Are you sure you want to delete this item?"
        static let deleteConfirmActionTitle = "Delete"
        static let signOutTitle = "Sign Out"
        static let signOutMessage = "Are you sure you want to sign out?"
        static let signOutConfirmActionTitle = "Sign Out"
        static let deleteAccountTitle = "Delete Account"
        static let deleteAccountMessage = "Are you sure you want to delete your account?"
        static let deleteAccountConfirmActionTitle = "Delete"
        static let leaveFamilyTitle = "Leave Family"
        static let leaveFamilyMessage = "Are you sure you want to leave your family?"
        static let leaveFamilyConfirmActionTitle = "Leave"
        static let deleteFamilyTitle = "Delete Family"
        static let deleteFamilyMessage = "Are you sure you want to delete your family?"
        static let deleteFamilyConfirmActionTitle = "Delete"
    }

    private struct Configuration {
        let title: String?
        let message: String?
        let confirmActionTitle: String
        let confirmActionStyle: AlertActionStyle
        let cancelActionTitle: String?
    }

    init(
        style: Style,
        title: String? = nil,
        message: String? = nil,
        confirmActionTitleOverride: String? = nil,
        cancelActionTitleOverride: String? = nil,
        allowBackgroundDismissal: Bool = false,
        confirmHandler: @escaping () -> Void,
        cancelHandler: (() -> Void)? = nil
    ) {
        let configuration = Self.configuration(for: style)
        let finalTitle = title ?? configuration.title
        let finalMessage = message ?? configuration.message

        super.init(title: finalTitle, message: finalMessage)

        allowDismissOnBackgroundTapWithoutCancelAction = allowBackgroundDismissal

        let confirmTitle = confirmActionTitleOverride ?? configuration.confirmActionTitle
        let confirmAction = HoundAlertController.Action(title: confirmTitle, style: configuration.confirmActionStyle) { _ in
            confirmHandler()
        }
        addAction(confirmAction)

        let finalCancelTitle = cancelActionTitleOverride ?? configuration.cancelActionTitle
        if let finalCancelTitle {
            let cancelAction = HoundAlertController.Action(title: finalCancelTitle, style: .cancel) { _ in
                cancelHandler?()
            }
            addAction(cancelAction)
        }
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    private static func configuration(for style: Style) -> Configuration {
        switch style {
        case .discardChanges:
            return Configuration(
                title: LocalConstant.discardChangesTitle,
                message: LocalConstant.discardChangesMessage,
                confirmActionTitle: LocalConstant.discardChangesConfirmActionTitle,
                confirmActionStyle: .destructive,
                cancelActionTitle: LocalConstant.defaultCancelActionTitle
            )
        case .delete:
            return Configuration(
                title: LocalConstant.deleteTitle,
                message: LocalConstant.deleteMessage,
                confirmActionTitle: LocalConstant.deleteConfirmActionTitle,
                confirmActionStyle: .destructive,
                cancelActionTitle: LocalConstant.defaultCancelActionTitle
            )
        case .signOut:
            return Configuration(
                title: LocalConstant.signOutTitle,
                message: LocalConstant.signOutMessage,
                confirmActionTitle: LocalConstant.signOutConfirmActionTitle,
                confirmActionStyle: .destructive,
                cancelActionTitle: LocalConstant.defaultCancelActionTitle
            )
        case .deleteAccount:
            return Configuration(
                title: LocalConstant.deleteAccountTitle,
                message: LocalConstant.deleteAccountMessage,
                confirmActionTitle: LocalConstant.deleteAccountConfirmActionTitle,
                confirmActionStyle: .destructive,
                cancelActionTitle: LocalConstant.defaultCancelActionTitle
            )
        case .leaveFamily:
            return Configuration(
                title: LocalConstant.leaveFamilyTitle,
                message: LocalConstant.leaveFamilyMessage,
                confirmActionTitle: LocalConstant.leaveFamilyConfirmActionTitle,
                confirmActionStyle: .destructive,
                cancelActionTitle: LocalConstant.defaultCancelActionTitle
            )
        case .deleteFamily:
            return Configuration(
                title: LocalConstant.deleteFamilyTitle,
                message: LocalConstant.deleteFamilyMessage,
                confirmActionTitle: LocalConstant.deleteFamilyConfirmActionTitle,
                confirmActionStyle: .destructive,
                cancelActionTitle: LocalConstant.defaultCancelActionTitle
            )
        case let .custom(defaultTitle, defaultMessage, confirmActionTitle, confirmActionStyle, cancelActionTitle):
            return Configuration(
                title: defaultTitle,
                message: defaultMessage,
                confirmActionTitle: confirmActionTitle,
                confirmActionStyle: confirmActionStyle,
                cancelActionTitle: cancelActionTitle
            )
        }
    }
}
