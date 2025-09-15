//
//  ConstraintConstant.swift
//  HoundConstants
//
//  Created by Jonathan Xakellis on 6/17/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

private let maxScaleFactor = 1.3
private let screenWidth = 414.0

extension Constant {
    public enum Constraint {
        public enum Spacing {
            // MARK: Inset of All Content Elements From Bounding View
            
            public static let absoluteHoriInset: CGFloat = 20.0
            public static let absoluteVertInset: CGFloat = 10.0
            public static let absoluteCircleHoriInset: CGFloat = 10.0
            
            // MARK: Spacing Between Content Elements
            
            public static let contentTightIntraHori: CGFloat = 3.75
            public static let contentIntraHori: CGFloat = 7.5
            
            public static let contentTightIntraVert: CGFloat = 3.75
            public static let contentIntraVert: CGFloat = 7.5
            public static let contentTallIntraVert: CGFloat = 23.75
            public static let contentSectionVert: CGFloat = 45.0
        }
        
        public enum Text {
            // MARK: Header Label & Spacing
            
            public static let megaHeaderLabelHeightMultipler: CGFloat = Self.primaryHeaderLabelHeightMultipler * (Constant.Visual.Font.megaHeaderLabel.pointSize / Constant.Visual.Font.primaryHeaderLabel.pointSize)
            public static let megaHeaderLabelMaxHeight: CGFloat = Self.primaryHeaderLabelMaxHeight * (Constant.Visual.Font.megaHeaderLabel.pointSize / Constant.Visual.Font.primaryHeaderLabel.pointSize)
            
            public static let primaryHeaderLabelHeightMultipler: CGFloat = 40.0 / screenWidth
            public static let primaryHeaderLabelMaxHeight: CGFloat = Self.primaryHeaderLabelHeightMultipler * screenWidth * maxScaleFactor
            
            // MARK: Section Label & Spacing
            
            public static let sectionLabelHeightMultipler: CGFloat = 25.0 / screenWidth
            public static let sectionLabelMaxHeight: CGFloat = Self.sectionLabelHeightMultipler * screenWidth * maxScaleFactor
            
            // MARK: Paw With Hands
            
            public static let pawHeightMultiplier: CGFloat = 145.0 / screenWidth
            public static let pawMaxHeight: CGFloat = Self.pawHeightMultiplier * screenWidth * maxScaleFactor
        }
        
        public enum Button {
            public static let largeHeightMultiplier: CGFloat = 100.0 / screenWidth
            public static let largeMaxHeight: CGFloat = Self.largeHeightMultiplier * screenWidth * maxScaleFactor
            
            public static let regularHeightMultiplier: CGFloat = 60.0 / screenWidth
            public static let regularMaxHeight: CGFloat = Self.regularHeightMultiplier * screenWidth * maxScaleFactor
            
            public static let smallHeightMultiplier: CGFloat = 47.5 / screenWidth
            public static let smallMaxHeight: CGFloat = Self.smallHeightMultiplier * screenWidth * maxScaleFactor
            
            public static let miniHeightMultiplier: CGFloat = 35.0 / screenWidth
            public static let miniMaxHeight: CGFloat = Self.miniHeightMultiplier * screenWidth * maxScaleFactor
            
            public static let tinyHeightMultiplier: CGFloat = 21.5 / screenWidth
            public static let tinyMaxHeight: CGFloat = Self.tinyHeightMultiplier * screenWidth * maxScaleFactor
            
            // MARK: Chevron Button
            
            public static let chevronAspectRatio: CGFloat = 65.0 / 100.0
            public static let chevronHeightMultiplier: CGFloat = 27.5 / screenWidth
            public static let chevronMaxHeight: CGFloat = Self.chevronHeightMultiplier * screenWidth * maxScaleFactor
        }
        
        public enum Input {
            // MARK: Text Input Field
            
            public static let textFieldHeightMultiplier: CGFloat = 45.0 / screenWidth
            public static let textFieldMaxHeight: CGFloat = Self.textFieldHeightMultiplier * screenWidth * maxScaleFactor
            
            // MARK: Text Input Field
            
            public static let textViewHeightMultiplier: CGFloat = 135.0 / screenWidth
            public static let textViewMaxHeight: CGFloat = Self.textViewHeightMultiplier * screenWidth * maxScaleFactor
            
            // MARK: Segmented Input Field
            
            public static let segmentedHeightMultiplier: CGFloat = 37.5 / screenWidth
            public static let segmentedMaxHeight: CGFloat = Self.segmentedHeightMultiplier * screenWidth * maxScaleFactor
            
            // MARK: Date Picker Field
            
            public static let datePickerHeightMultiplier: CGFloat = 120.0 / screenWidth
            public static let datePickerMaxHeight: CGFloat = Self.datePickerHeightMultiplier * screenWidth * maxScaleFactor
            
            public static let megaDatePickerHeightMultiplier: CGFloat = datePickerHeightMultiplier * 2.25
            public static let megaDatePickerMaxHeight: CGFloat = datePickerMaxHeight * 2.25
        }
        
        public enum Alert {
            public static let minWidthMultiplier: CGFloat = 0.7
            public static let maxWidthMultiplier: CGFloat = (screenWidth - (Spacing.absoluteHoriInset * 2)) / screenWidth
        }
        
        public enum Badge {
            /// Default width/height ratio for a badge relative to its superview.
            public static let defaultRatio: CGFloat = 0.35
        }
        
        public enum InfoBubble {
            public static let maxWidthMultiplier: CGFloat = 0.7
            public static let aspectRatio: CGFloat = 3.5 / 1.0
        }
    }
}
