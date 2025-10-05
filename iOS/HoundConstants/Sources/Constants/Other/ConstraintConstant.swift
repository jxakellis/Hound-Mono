//
//  ConstraintConstant.swift
//  HoundConstants
//
//  Created by Jonathan Xakellis on 6/17/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

private enum LocalConstant {
    static let maxScaleFactor: CGFloat = 1.3
    static let baselineScreenWidth: CGFloat = 414.0

    enum ButtonHeight {
        static let mega: CGFloat = 145.0
        static let large: CGFloat = 100.0
        static let regular: CGFloat = 60.0
        static let small: CGFloat = 47.5
        static let mini: CGFloat = 35.0
        static let tiny: CGFloat = 21.5
        static let chevron: CGFloat = 27.5
    }

    enum InputHeight {
        static let textField: CGFloat = 45.0
        static let textView: CGFloat = 135.0
        static let segmented: CGFloat = 37.5
        static let datePicker: CGFloat = 120.0
        static let megaDatePicker: CGFloat = datePicker * 2.25
    }
}

private struct AdaptiveConstraintDimension {
    let baseHeight: CGFloat

    var maxHeight: CGFloat {
        baseHeight * LocalConstant.maxScaleFactor
    }

    @MainActor
    func height(for view: UIView? = nil) -> CGFloat {
        let layoutWidth = ConstraintWidthResolver.resolvedWidth(for: view)
        return baseHeight * ConstraintWidthResolver.scaleFactor(for: layoutWidth)
    }
}

@MainActor
private enum ConstraintWidthResolver {
    static func resolvedWidth(for view: UIView?) -> CGFloat {
        if let windowWidth = view?.window?.bounds.width, windowWidth > 0 {
            return windowWidth
        }

        if let windowScene = view?.window?.windowScene, let sceneWidth = width(in: windowScene) {
            return sceneWidth
        }

        if let activeSceneWidth = activeApplicationWindowWidth() {
            return activeSceneWidth
        }

        let mainScreenWidth = UIScreen.main.bounds.width
        return mainScreenWidth > 0 ? mainScreenWidth : LocalConstant.baselineScreenWidth
    }

    private static func activeApplicationWindowWidth() -> CGFloat? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .sorted { $0.activationState.priority > $1.activationState.priority }
            .compactMap { width(in: $0) }
            .first
    }

    private static func width(in windowScene: UIWindowScene) -> CGFloat? {
        if let keyWindowWidth = windowScene.windows.first(where: { $0.isKeyWindow })?.bounds.width,
           keyWindowWidth > 0 {
            return keyWindowWidth
        }

        if let visibleWindowWidth = windowScene.windows.first(where: { !$0.isHidden && $0.bounds.width > 0 })?.bounds.width {
            return visibleWindowWidth
        }

        let sceneWidth = windowScene.screen.bounds.width
        return sceneWidth > 0 ? sceneWidth : nil
    }

    static func scaleFactor(for width: CGFloat) -> CGFloat {
        guard width > 0 else { return 1.0 }

        let clampedWidth = min(width, LocalConstant.baselineScreenWidth * LocalConstant.maxScaleFactor)
        return clampedWidth / LocalConstant.baselineScreenWidth
    }
}

private extension UIScene.ActivationState {
    var priority: Int {
        switch self {
        case .foregroundActive:
            return 3
        case .foregroundInactive:
            return 2
        case .background:
            return 1
        case .unattached:
            fallthrough
        @unknown default:
            return 0
        }
    }
}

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

            // MARK: Auxiliary Spacing

            public static let dropDownExpansionBuffer: CGFloat = 250.0
        }

        public enum Button {
            private static let megaDimension = AdaptiveConstraintDimension(baseHeight: LocalConstant.ButtonHeight.mega)
            private static let largeDimension = AdaptiveConstraintDimension(baseHeight: LocalConstant.ButtonHeight.large)
            private static let regularDimension = AdaptiveConstraintDimension(baseHeight: LocalConstant.ButtonHeight.regular)
            private static let smallDimension = AdaptiveConstraintDimension(baseHeight: LocalConstant.ButtonHeight.small)
            private static let miniDimension = AdaptiveConstraintDimension(baseHeight: LocalConstant.ButtonHeight.mini)
            private static let tinyDimension = AdaptiveConstraintDimension(baseHeight: LocalConstant.ButtonHeight.tiny)
            private static let chevronDimension = AdaptiveConstraintDimension(baseHeight: LocalConstant.ButtonHeight.chevron)

            public static let megaHeightMultiplier: CGFloat = LocalConstant.ButtonHeight.mega / LocalConstant.baselineScreenWidth
            public static var megaMaxHeight: CGFloat { megaDimension.maxHeight }

            public static let largeHeightMultiplier: CGFloat = LocalConstant.ButtonHeight.large / LocalConstant.baselineScreenWidth
            public static var largeMaxHeight: CGFloat { largeDimension.maxHeight }

            public static let regularHeightMultiplier: CGFloat = LocalConstant.ButtonHeight.regular / LocalConstant.baselineScreenWidth
            public static var regularMaxHeight: CGFloat { regularDimension.maxHeight }

            public static let smallHeightMultiplier: CGFloat = LocalConstant.ButtonHeight.small / LocalConstant.baselineScreenWidth
            public static var smallMaxHeight: CGFloat { smallDimension.maxHeight }

            public static let miniHeightMultiplier: CGFloat = LocalConstant.ButtonHeight.mini / LocalConstant.baselineScreenWidth
            public static var miniMaxHeight: CGFloat { miniDimension.maxHeight }

            public static let tinyHeightMultiplier: CGFloat = LocalConstant.ButtonHeight.tiny / LocalConstant.baselineScreenWidth
            public static var tinyMaxHeight: CGFloat { tinyDimension.maxHeight }

            // MARK: Chevron Button

            public static let chevronAspectRatio: CGFloat = 65.0 / 100.0
            public static let chevronHeightMultiplier: CGFloat = LocalConstant.ButtonHeight.chevron / LocalConstant.baselineScreenWidth
            public static var chevronMaxHeight: CGFloat { chevronDimension.maxHeight }

            @MainActor
            public static func megaHeight(for view: UIView? = nil) -> CGFloat {
                megaDimension.height(for: view)
            }

            @MainActor
            public static func largeHeight(for view: UIView? = nil) -> CGFloat {
                largeDimension.height(for: view)
            }

            @MainActor
            public static func regularHeight(for view: UIView? = nil) -> CGFloat {
                regularDimension.height(for: view)
            }

            @MainActor
            public static func smallHeight(for view: UIView? = nil) -> CGFloat {
                smallDimension.height(for: view)
            }

            @MainActor
            public static func miniHeight(for view: UIView? = nil) -> CGFloat {
                miniDimension.height(for: view)
            }

            @MainActor
            public static func tinyHeight(for view: UIView? = nil) -> CGFloat {
                tinyDimension.height(for: view)
            }

            @MainActor
            public static func chevronHeight(for view: UIView? = nil) -> CGFloat {
                chevronDimension.height(for: view)
            }
        }

        public enum Input {
            // MARK: Text Input Field

            private static let textFieldDimension = AdaptiveConstraintDimension(baseHeight: LocalConstant.InputHeight.textField)

            // MARK: Text Input Field

            private static let textViewDimension = AdaptiveConstraintDimension(baseHeight: LocalConstant.InputHeight.textView)

            // MARK: Segmented Input Field

            private static let segmentedDimension = AdaptiveConstraintDimension(baseHeight: LocalConstant.InputHeight.segmented)

            // MARK: Date Picker Field

            private static let datePickerDimension = AdaptiveConstraintDimension(baseHeight: LocalConstant.InputHeight.datePicker)
            private static let megaDatePickerDimension = AdaptiveConstraintDimension(baseHeight: LocalConstant.InputHeight.megaDatePicker)

            public static let textFieldHeightMultiplier: CGFloat = LocalConstant.InputHeight.textField / LocalConstant.baselineScreenWidth
            public static var textFieldMaxHeight: CGFloat { textFieldDimension.maxHeight }

            public static let textViewHeightMultiplier: CGFloat = LocalConstant.InputHeight.textView / LocalConstant.baselineScreenWidth
            public static var textViewMaxHeight: CGFloat { textViewDimension.maxHeight }

            public static let segmentedHeightMultiplier: CGFloat = LocalConstant.InputHeight.segmented / LocalConstant.baselineScreenWidth
            public static var segmentedMaxHeight: CGFloat { segmentedDimension.maxHeight }

            public static let datePickerHeightMultiplier: CGFloat = LocalConstant.InputHeight.datePicker / LocalConstant.baselineScreenWidth
            public static var datePickerMaxHeight: CGFloat { datePickerDimension.maxHeight }

            public static let megaDatePickerHeightMultiplier: CGFloat = LocalConstant.InputHeight.megaDatePicker / LocalConstant.baselineScreenWidth
            public static var megaDatePickerMaxHeight: CGFloat { megaDatePickerDimension.maxHeight }

            @MainActor
            public static func textFieldHeight(for view: UIView? = nil) -> CGFloat {
                textFieldDimension.height(for: view)
            }

            @MainActor
            public static func textViewHeight(for view: UIView? = nil) -> CGFloat {
                textViewDimension.height(for: view)
            }

            @MainActor
            public static func segmentedHeight(for view: UIView? = nil) -> CGFloat {
                segmentedDimension.height(for: view)
            }

            @MainActor
            public static func datePickerHeight(for view: UIView? = nil) -> CGFloat {
                datePickerDimension.height(for: view)
            }

            @MainActor
            public static func megaDatePickerHeight(for view: UIView? = nil) -> CGFloat {
                megaDatePickerDimension.height(for: view)
            }
        }

        public enum Alert {
            public static let minWidthMultiplier: CGFloat = 0.7
            public static let maxWidthMultiplier: CGFloat = (LocalConstant.baselineScreenWidth - (Spacing.absoluteHoriInset * 2)) / LocalConstant.baselineScreenWidth
        }

        public enum Badge {
            /// Default width/height ratio for a badge relative to its superview.
            public static let defaultRatio: CGFloat = 0.35
        }

        public enum HintBubble {
            public static let maxWidthMultiplier: CGFloat = 0.7
            public static let aspectRatio: CGFloat = 3.5 / 1.0
        }
    }
}
