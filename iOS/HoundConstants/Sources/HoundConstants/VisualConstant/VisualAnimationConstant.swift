//
//  VisualAnimationConstant.swift
//  HoundConstants
//
//  Created by Jonathan Xakellis on 9/15/25.
//

extension Constant.Visual {
    public enum Animation {
        public static let moveMultipleElements = 0.325
        public static let showMultipleElements = 0.300
        public static let hideMultipleElements = 0.225
        /// Duration after selecting a ui element. For example: toggling weekday(s) for a weekly reminder or setCustomSelected for a drop down table view cell
        public static let selectSingleElement = 0.125
        public static let showOrHideSingleElement = 0.150
        public static let showOrHideAlert = 0.350
        /// Default damping ratio for subtle spring animations
        public static let defaultSpringDamping = 0.850
        /// Default initial velocity for subtle spring animations
        public static let defaultSpringVelocity = 0.000
        /// Default scale applied to slightly overshoot a view before returning to identity.
        public static let defaultOvershootScale = 1.050
        /// Default scale applied to slightly undershoot a view before returning to identity.
        public static let defaultUndershootScale = 0.950
    }
}
