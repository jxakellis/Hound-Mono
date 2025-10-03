//
//  SettingsPages.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/1/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

enum SettingsSection: String, CaseIterable {
    case preferences = "Preferences"
    case links = "Links"
    case devTools = "Dev Tools"

    var title: String { rawValue }
}

enum SettingsPages: String, CaseIterable {
    case account = "Account"
    case family = "Family"
    case subscription = "Subscription"
    case appearance = "Appearance"
    case notifications = "Notifications"

    case about = "About"
    case website = "Website"
    case feedback = "Feedback"
    case support = "Support"
    case exportLogs = "Export Logs"
    case releaseNotes = "Release Notes"
    case eula = "EULA"
    case privacyPolicy = "Privacy Policy"
    case termsAndConditions = "Terms and Conditions"
    case logs = "Logs"
    case generation = "Generation"
    case viewControllers = "View Controllers"

    var section: SettingsSection {
        switch self {
        case .account, .family, .subscription, .appearance, .notifications:
            return .preferences
        case .about, .website, .feedback, .support, .exportLogs, .releaseNotes, .eula, .privacyPolicy, .termsAndConditions:
            return .links
        case .logs, .generation, .viewControllers:
            return .devTools
        }
    }

    var isVisible: Bool {
        switch self {
        case .eula, .termsAndConditions, .website:
            return false
        case .subscription:
            return UserInformation.isUserFamilyHead
        case .logs, .generation, .viewControllers:
            return LocalConfiguration.localDevToolsUnlocked
        default:
            return true
        }
    }

    var url: URL? {
        switch self {
        case .account:
            return nil
        case .family:
            return nil
        case .subscription:
            return nil
        case .appearance:
            return nil
        case .notifications:
            return nil
        case .about:
            return nil
        case .releaseNotes:
            return nil
        case .website:
            return URL(string: "https://www.houndorganizer.com")
        case .feedback:
            return nil
        case .support:
            return URL(string: "https://www.houndorganizer.com/contact")
        case .exportLogs:
            return nil
        case .eula:
            return URL(string: "https://www.houndorganizer.com/eula")
        case .privacyPolicy:
            return URL(string: "https://www.houndorganizer.com/privacy")
        case .termsAndConditions:
            return URL(string: "https://www.houndorganizer.com/terms")
        case .logs, .generation, .viewControllers:
            return nil
        }
    }

    var image: UIImage? {
        switch self {
        case .account:
            return UIImage(systemName: "person.crop.circle")
        case .family:
            return UIImage(systemName: "figure.and.child.holdinghands") ?? UIImage(systemName: "person.3")
        case .subscription:
            return UIImage(systemName: "creditcard")
        case .appearance:
            return UIImage(systemName: "textformat")
        case .notifications:
            return UIImage(systemName: "iphone.radiowaves.left.and.right")
        case .releaseNotes:
            return UIImage(systemName: "doc.text")
        case .website:
            return UIImage(systemName: "globe")
        case .about:
            return UIImage(systemName: "pawprint") ?? UIImage(systemName: "info.circle")
        case .feedback:
            return UIImage(systemName: "square.and.pencil")
        case .support:
            return UIImage(systemName: "envelope")
        case .exportLogs:
            return UIImage(systemName: "square.and.arrow.up")
        case .eula:
            return UIImage(systemName: "doc.plaintext")
        case .privacyPolicy:
            return UIImage(systemName: "shield")
        case .termsAndConditions:
            return UIImage(systemName: "text.book.closed")
        case .logs:
            return UIImage(systemName: "terminal")
        case .generation:
            return UIImage(systemName: "wand.and.stars")
        case .viewControllers:
            return UIImage(systemName: "square.on.square")
        }
    }

    var title: String { rawValue }
}
