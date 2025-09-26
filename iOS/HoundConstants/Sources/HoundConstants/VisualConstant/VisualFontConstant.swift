//
//  VisualFontConstant.swift
//  HoundConstants
//
//  Created by Jonathan Xakellis on 9/15/25.
//

import UIKit

extension Constant.Visual {
    public enum Font {
        // MARK: Header Labels
        
        public static let megaHeaderLabel = UIFont.systemFont(ofSize: 47.5, weight: .bold)
        
        public static let primaryHeaderLabel = UIFont.systemFont(ofSize: 35.0, weight: .bold)
        
        public static let secondaryHeaderLabel = UIFont.systemFont(ofSize: 25.0, weight: .medium)
        public static let emphasizedSecondaryHeaderLabel = UIFont.systemFont(ofSize: 25.0, weight: .semibold)
        
        public static let tertiaryHeaderLabel = UIFont.systemFont(ofSize: 21.5, weight: .regular)
        public static let emphasizedTertiaryHeaderLabel = UIFont.systemFont(ofSize: 21.5, weight: .semibold)
        
        // MARK: Regular Labels
        
        public static let primaryRegularLabel = UIFont.systemFont(ofSize: 19.0, weight: .regular)
        public static let emphasizedPrimaryRegularLabel = UIFont.systemFont(ofSize: 19.0, weight: .semibold)
        
        public static let weakSecondaryRegularLabel = UIFont.systemFont(ofSize: 17.0, weight: .light)
        public static let secondaryRegularLabel = UIFont.systemFont(ofSize: 17.0, weight: .regular)
        public static let emphasizedSecondaryRegularLabel = UIFont.systemFont(ofSize: 17.0, weight: .semibold)
        
        public static let tertiaryRegularLabel = UIFont.systemFont(ofSize: 15.5, weight: .regular)
        public static let emphasizedTertiaryRegularLabel = UIFont.systemFont(ofSize: 15.5, weight: .semibold)
        
        // MARK: Description Labels
        
        public static let secondaryColorDescLabel = UIFont.systemFont(ofSize: 15.5, weight: .light)
        public static let emphasizedSecondaryColorDescLabel = UIFont.systemFont(ofSize: 15.5, weight: .semibold)
        
        public static let tertiaryColorDescLabel = UIFont.systemFont(ofSize: 15.5, weight: .regular)
        public static let emphasizedTertiaryColorDescLabel = UIFont.systemFont(ofSize: 15.5, weight: .semibold)
        
        // MARK: Buttons
        
        public static let regularButton = UIFont.systemFont(ofSize: 26.25, weight: .semibold)
        public static let smallButton = UIFont.systemFont(ofSize: 22.5, weight: .medium)
        
        // MARK: Badge
        
        public static let badgeLabel = UIFont.systemFont(ofSize: 12.5, weight: .bold)
    }
}
