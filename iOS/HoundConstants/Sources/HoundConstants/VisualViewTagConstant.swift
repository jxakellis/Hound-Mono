//
//  VisualViewTagConstant.swift
//  HoundConstants
//
//  Created by Jonathan Xakellis on 9/15/25.
//

import Foundation

extension Constant.Visual {
    public enum ViewTag {
        // Reserve lower bound of tag for potential use within app.
        // Tags will never reach anywhere near the upper bound of this reserved range but it costs nothing to reserve some tags.
        public static let weekdayEnabled = 1_000_000_004
        public static let weekdayDisabled = 1_000_000_005
        public static let serverSyncViewControllerRetryLogin = 1_000_000_006
        public static let serverSyncViewControllerGoToLoginPage = 1_000_000_007
    }
}
