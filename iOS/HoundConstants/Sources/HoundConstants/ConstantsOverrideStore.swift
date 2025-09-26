//
//  ConstantsOverrideStore.swift
//  HoundConstants
//
//  Created by Jonathan Xakellis on 9/25/25.
//

import Foundation

/// Using @unchecked Sendable because the queue serializes all access to `overrides`, making mutations deterministic.
final class ConstantOverrideStore<Key: Hashable>: @unchecked Sendable {
    private let queue: DispatchQueue
    private var overrides: [Key: Int]

    init(label: String) {
        queue = DispatchQueue(label: label, attributes: .concurrent)
        overrides = [:]
    }

    func update(with overrides: [Key: Int]) {
        queue.sync(flags: .barrier) {
            self.overrides = overrides
        }
    }

    func reset() {
        queue.sync(flags: .barrier) {
            overrides.removeAll(keepingCapacity: false)
        }
    }

    func value(for key: Key, fallback: () -> Int) -> Int {
        var resolved: Int?
        queue.sync {
            resolved = overrides[key]
        }
        return resolved ?? fallback()
    }

}
