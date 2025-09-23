//
//  FamilyAlertController.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/23/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class FamilyLeaveAlertController: HoundAlertController {
    
    enum Mode {
        case leave
        case delete
    }
    
    private enum LocalConstant {
        static let leaveTitle = "Leave Family"
        static let leaveMessage = "Are you sure you want to leave your family?"
        static let leaveActionTitle = "Leave"
        static let deleteTitle = "Delete Family"
        static let deleteMessage = "Are you sure you want to delete your family?"
        static let deleteActionTitle = "Delete"
        static let cancelActionTitle = "Cancel"
    }
    
    init(mode: Mode, confirmHandler: @escaping () -> Void) {
        let configuration: (title: String, message: String, actionTitle: String)
        switch mode {
        case .leave:
            configuration = (
                title: LocalConstant.leaveTitle,
                message: LocalConstant.leaveMessage,
                actionTitle: LocalConstant.leaveActionTitle
            )
        case .delete:
            configuration = (
                title: LocalConstant.deleteTitle,
                message: LocalConstant.deleteMessage,
                actionTitle: LocalConstant.deleteActionTitle
            )
        }
        
        super.init(title: configuration.title, message: configuration.message)
        
        addAction(
            HoundAlertController.Action(title: configuration.actionTitle, style: .destructive) { _ in
                confirmHandler()
            }
        )
        
        addAction(HoundAlertController.Action(title: LocalConstant.cancelActionTitle, style: .cancel))
    }
    
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("NIB/Storyboard is not supported")
    }
}

final class FamilyKickMemberAlertController: HoundAlertController {
    
    private enum LocalConstant {
        static let cancelActionTitle = "Cancel"
        static let kickActionTitle = "Kick"
    }
    
    init(familyMemberName: String, confirmHandler: @escaping () -> Void) {
        super.init(
            title: "Kick \(familyMemberName)",
            message: "Are you sure you want to remove \(familyMemberName) from your family?"
        )
        
        addAction(
            HoundAlertController.Action(title: LocalConstant.kickActionTitle, style: .destructive) { _ in
                confirmHandler()
            }
        )
        
        addAction(HoundAlertController.Action(title: LocalConstant.cancelActionTitle, style: .cancel))
    }
    
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("NIB/Storyboard is not supported")
    }
}
