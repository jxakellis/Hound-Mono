//
//  LimitConstant.swift
//  HoundConstants
//
//  Created by Jonathan Xakellis on 9/16/25.
//

import Foundation

// TODO FUTURE this should be pulled from the backend on the globalTypes call (but we keep default values here)

extension Constant {
    public enum Limit {
        // Keep in sync with Node/src/main/config/constants.ts LIMIT.NUMBER_OF_MUTATION_OBJECTS_PER_REQUEST.
        public static let mutationObjectsPerRequest = 1_000
    }
}
