//
//  JSONDecode.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/25/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

// MARK: - Core decoding

/// Decodes a Bool from a loosely-typed `Any?`.
/// - Parameters:
///   - any: The value to decode (can be nil, NSNull, Bool, NSNumber, Int/Double, or String).
///   - allowNonZeroAsTrue: If true, any non-zero numeric decodes to `true` (C-style truthiness).
///                         If false (default), only 0 → false and 1 → true are accepted; other numbers → nil.
/// - Returns: Bool if decodable; nil otherwise.
fileprivate func decodeBool(_ any: Any?, allowNonZeroAsTrue: Bool = false) -> Bool? {
    // nil / NSNull
    guard let any = any, !(any is NSNull) else { return nil }

    // Already Bool
    if let b = any as? Bool { return b }

    // NSNumber (covers JSONSerialization and many bridges). Distinguish CFBoolean.
    if let num = any as? NSNumber {
        // If it's actually a CFBoolean (true/false), use it directly.
        if CFGetTypeID(num) == CFBooleanGetTypeID() {
            return num.boolValue
        }
        // Otherwise treat as numeric.
        let iv = num.intValue
        if allowNonZeroAsTrue { return iv != 0 }
        switch iv {
        case 0: return false
        case 1: return true
        default: return nil
        }
    }

    // Swift numeric types (rare if coming through Foundation, but cheap to support)
    if let i = any as? Int {
        if allowNonZeroAsTrue { return i != 0 }
        switch i { case 0: return false; case 1: return true; default: return nil }
    }
    if let d = any as? Double {
        if allowNonZeroAsTrue { return d != 0 }
        switch d {
        case 0: return false
        case 1: return true
        default: return nil
        }
    }

    // String forms
    if let s = any as? String {
        let v = s.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch v {
        case "true", "t", "yes", "y": return true
        case "false", "f", "no", "n": return false
        case "1": return true
        case "0": return false
        case "null", "nil": return nil
        default:
            // Try numeric strings
            if let n = Int(v) {
                if allowNonZeroAsTrue { return n != 0 }
                switch n { case 0: return false; case 1: return true; default: return nil }
            }
            if let n = Double(v) {
                if allowNonZeroAsTrue { return n != 0 }
                switch n { case 0: return false; case 1: return true; default: return nil }
            }
            return nil
        }
    }

    // Anything else (arrays, dicts, etc.) → not decodable as Bool
    return nil
}

private func decodeBool(_ any: Any??, allowNonZeroAsTrue: Bool = false) -> Bool? {
    decodeBool(
        (any ?? nil) as Any?, // swiftlint:disable:this redundant_nil_coalescing
        allowNonZeroAsTrue: allowNonZeroAsTrue
    )
}

extension Optional where Wrapped == Any {
    func decodeAsBool(allowNonZeroAsTrue: Bool = false) -> Bool? {
        switch self {
        case .some(let v): return decodeBool(v as Any?, allowNonZeroAsTrue: allowNonZeroAsTrue)
        case .none:        return nil
        }
    }
}

extension Optional where Wrapped == Any? {
    func decodeAsBool(allowNonZeroAsTrue: Bool = false) -> Bool? {
        decodeBool(self, allowNonZeroAsTrue: allowNonZeroAsTrue)
    }
}
