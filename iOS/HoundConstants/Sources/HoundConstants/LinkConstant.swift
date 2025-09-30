//
//  LinkConstant.swift
//  HoundConstants
//
//  Created by Jonathan Xakellis on 9/12/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

extension Constant {
    public enum Link {
        public static let openApp: URL = URL(string: "hound://")! // swiftlint:disable:this force_unwrapping
        public static let openLiveActivity: URL = URL(string: "hound://live-activity/open")! // swiftlint:disable:this force_unwrapping
        public static let stopLiveActivity: URL = URL(string: "hound://live-activity/stop")! // swiftlint:disable:this force_unwrapping
    }
}
