//
//  VisualTextConstant.swift
//  HoundConstants
//
//  Created by Jonathan Xakellis on 9/15/25.
//

import Foundation

extension Constant.Visual {
    public enum Text {
        public static let unknownText = "Unknown ⚠️"
        public static let unknownName = "Missing Name"
        public static let unknownEmail = "Missing Email"
        public static let unknownUserId = "Missing User ID"
        public static let unknownHash = "0123456789012345678901234567890123456789012345678901234567890123"
        public static let unknownUUID: UUID = .init(uuidString: "00000000-0000-4000-8000-000000000000")! // swiftlint:disable:this force_unwrapping
    }
}
