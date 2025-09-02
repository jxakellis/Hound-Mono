//
//  ConstraintConstant.swift
//  Hound
//
//  Created by Jonathan Xakellis on 6/17/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

private let maxScaleFactor = 1.3
private let screenWidth = 414.0

public enum ConstraintConstant {
    enum Spacing {
        // MARK: Inset of All Content Elements From Bounding View

        static let absoluteHoriInset: CGFloat = 20.0
        static let absoluteVertInset: CGFloat = 10.0
        static let absoluteCircleHoriInset: CGFloat = 10.0

        // MARK: Spacing Between Content Elements

        static let contentTightIntraHori: CGFloat = 3.75
        static let contentIntraHori: CGFloat = 7.5

        static let contentTightIntraVert: CGFloat = 3.75
        static let contentIntraVert: CGFloat = 7.5
        static let contentTallIntraVert: CGFloat = 23.75
        static let contentSectionVert: CGFloat = 45.0
    }

    enum Text {
        // MARK: Header Label & Spacing

        static let megaHeaderLabelHeightMultipler: CGFloat = Self.primaryHeaderLabelHeightMultipler * (Constant.Visual.Font.megaHeaderLabel.pointSize / Constant.Visual.Font.primaryHeaderLabel.pointSize)
        static let megaHeaderLabelMaxHeight: CGFloat = Self.primaryHeaderLabelMaxHeight * (Constant.Visual.Font.megaHeaderLabel.pointSize / Constant.Visual.Font.primaryHeaderLabel.pointSize)

        static let primaryHeaderLabelHeightMultipler: CGFloat = 40.0 / screenWidth
        static let primaryHeaderLabelMaxHeight: CGFloat = Self.primaryHeaderLabelHeightMultipler * screenWidth * maxScaleFactor

        // MARK: Section Label & Spacing

        static let sectionLabelHeightMultipler: CGFloat = 25.0 / screenWidth
        static let sectionLabelMaxHeight: CGFloat = Self.sectionLabelHeightMultipler * screenWidth * maxScaleFactor

        // MARK: Paw With Hands

        static let pawHeightMultiplier: CGFloat = 145.0 / screenWidth
        static let pawMaxHeight: CGFloat = Self.pawHeightMultiplier * screenWidth * maxScaleFactor
    }

    enum Button {
        static let largeHeightMultiplier: CGFloat = 100.0 / screenWidth
        static let largeMaxHeight: CGFloat = Self.largeHeightMultiplier * screenWidth * maxScaleFactor

        static let regularHeightMultiplier: CGFloat = 60.0 / screenWidth
        static let regularMaxHeight: CGFloat = Self.regularHeightMultiplier * screenWidth * maxScaleFactor
        
        static let smallHeightMultiplier: CGFloat = 47.5 / screenWidth
        static let smallMaxHeight: CGFloat = Self.smallHeightMultiplier * screenWidth * maxScaleFactor

        static let miniHeightMultiplier: CGFloat = 35.0 / screenWidth
        static let miniMaxHeight: CGFloat = Self.miniHeightMultiplier * screenWidth * maxScaleFactor

        static let tinyHeightMultiplier: CGFloat = 21.5 / screenWidth
        static let tinyMaxHeight: CGFloat = Self.tinyHeightMultiplier * screenWidth * maxScaleFactor

        // MARK: Chevron Button

        static let chevronAspectRatio: CGFloat = 65.0 / 100.0
        static let chevronHeightMultiplier: CGFloat = 27.5 / screenWidth
        static let chevronMaxHeight: CGFloat = Self.chevronHeightMultiplier * screenWidth * maxScaleFactor
    }

    enum Input {
        // MARK: Text Input Field

        static let textFieldHeightMultiplier: CGFloat = 45.0 / screenWidth
        static let textFieldMaxHeight: CGFloat = Self.textFieldHeightMultiplier * screenWidth * maxScaleFactor

        // MARK: Text Input Field

        static let textViewHeightMultiplier: CGFloat = 135.0 / screenWidth
        static let textViewMaxHeight: CGFloat = Self.textViewHeightMultiplier * screenWidth * maxScaleFactor

        // MARK: Segmented Input Field

        static let segmentedHeightMultiplier: CGFloat = 37.5 / screenWidth
        static let segmentedMaxHeight: CGFloat = Self.segmentedHeightMultiplier * screenWidth * maxScaleFactor

        // MARK: Date Picker Field

        static let datePickerHeightMultiplier: CGFloat = 120.0 / screenWidth
        static let datePickerMaxHeight: CGFloat = Self.datePickerHeightMultiplier * screenWidth * maxScaleFactor

        static let megaDatePickerHeightMultiplier: CGFloat = datePickerHeightMultiplier * 2.25
        static let megaDatePickerMaxHeight: CGFloat = datePickerMaxHeight * 2.25
    }

    enum Alert {
        static let minWidthMultiplier: CGFloat = 0.7
        static let maxWidthMultiplier: CGFloat = (screenWidth - (Spacing.absoluteHoriInset * 2)) / screenWidth
    }
    
    enum InfoBubble {
        // TODO INFO BUBBLE screen width is NOT accurate for diff devices b/c its an abolsute value based off of 414. instead there should be no min width (its determined by the content inside. then the max width should be a multiplier of whatever view the info buble is presetned on. similar to maxWidthMultiplier for Alert but instead max is only around 0.7 of the screen size
        static let maxWidth: CGFloat = 0.7 * screenWidth
        static let minWidth: CGFloat = 0.3 * screenWidth
        static let aspectRatio: CGFloat = 3.5 / 1.0
        
    }
}
