//
//  HoundSheetDetent.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

enum HoundSheetDetent: CaseIterable {
    case third
    case medium
    case large
    
    var identifier: UISheetPresentationController.Detent.Identifier {
        switch self {
        case .third:
            return .third
        case .medium:
            return .medium
        case .large:
            return .large
        }
    }
    
    var detent: UISheetPresentationController.Detent {
        if #available(iOS 16.0, *) {
            switch self {
            case .third:
                return .custom(identifier: .third) { context in
                    context.maximumDetentValue * 0.33
                }
            case .medium:
                return .medium()
            case .large:
                return .large()
            }
        } else {
            switch self {
            case .third:
                return .medium()
            case .medium:
                return .medium()
            case .large:
                return .large()
            }
        }
    }
}

extension UISheetPresentationController.Detent.Identifier {
    static let third = UISheetPresentationController.Detent.Identifier("third")
}

extension HoundViewController {
    func configureDetents(
        detents: [HoundSheetDetent],
        initialDetent: HoundSheetDetent,
        prefersScrollingExpandsWhenScrolledToEdge: Bool = false
    ) {
        guard let sheet = sheetPresentationController, !detents.isEmpty else { return }
        sheet.detents = detents.map { $0.detent }
        sheet.selectedDetentIdentifier = initialDetent.identifier
        sheet.prefersGrabberVisible = true
        sheet.prefersScrollingExpandsWhenScrolledToEdge = prefersScrollingExpandsWhenScrolledToEdge
    }
}
