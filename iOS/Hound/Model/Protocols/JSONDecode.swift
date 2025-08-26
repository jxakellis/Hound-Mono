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
private func decodeBool(_ any: Any?, allowNonZeroAsTrue: Bool = false) -> Bool? {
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
        switch i {
        case 0: return false
        case 1: return true
        default: return nil
        }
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
                switch n {
                case 0: return false
                case 1: return true
                default: return nil
                }
            }
            if let n = Double(v) {
                if allowNonZeroAsTrue { return n != 0 }
                switch n {
                case 0: return false
                case 1: return true
                default: return nil
                }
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

/// Decodes a Double from a loosely-typed `Any?`.
/// - Parameter any: The value to decode (can be nil, NSNull, NSNumber, Int/Double, or String).
/// - Returns: Double if decodable; nil otherwise.
private func decodeDouble(_ any: Any?) -> Double? {
    // nil / NSNull
    guard let any = any, !(any is NSNull) else { return nil }
    
    // Already Double
    if let d = any as? Double { return d }
    if let f = any as? Float { return Double(f) }
    
    // Int → Double
    if let i = any as? Int { return Double(i) }
    if let i64 = any as? Int64 { return Double(i64) }
    if let i32 = any as? Int32 { return Double(i32) }
    
    // NSNumber (covers JSONSerialization and many bridges).
    if let num = any as? NSNumber {
        // If it's actually a CFBoolean, skip (Bool shouldn't decode as Double).
        if CFGetTypeID(num) == CFBooleanGetTypeID() {
            return nil
        }
        return num.doubleValue
    }
    
    // String → Double
    if let s = any as? String {
        let v = s.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if v.isEmpty { return nil }
        if v == "null" || v == "nil" { return nil }
        
        // Try parsing as Double
        if let d = Double(v) { return d }
        // Fallback: try Int parsing and cast
        if let i = Int(v) { return Double(i) }
    }
    
    // Anything else (arrays, dicts, etc.) → not decodable as Double
    return nil
}

private func decodeDouble(_ any: Any??) -> Double? {
    decodeDouble((any ?? nil) as Any?) // swiftlint:disable:this redundant_nil_coalescing
}

/// Decodes an Int from a loosely-typed `Any?`.
/// - Parameter any: The value to decode (can be nil, NSNull, NSNumber, Int/Double, or String).
/// - Returns: Int if decodable; nil otherwise.
private func decodeInt(_ any: Any?) -> Int? {
    // nil / NSNull
    guard let any = any, !(any is NSNull) else { return nil }
    
    // Already Int
    if let i = any as? Int { return i }
    if let i32 = any as? Int32 { return Int(i32) }
    if let i64 = any as? Int64 { return Int(i64) }
    
    // Double → Int (only if whole number)
    if let d = any as? Double {
        if d.isFinite, floor(d) == d {
            return Int(d)
        }
        return nil
    }
    if let f = any as? Float {
        if f.isFinite, floor(f) == f {
            return Int(f)
        }
        return nil
    }
    
    // NSNumber (covers JSONSerialization and many bridges).
    if let num = any as? NSNumber {
        // If it's actually a CFBoolean, skip (Bool shouldn't decode as Int).
        if CFGetTypeID(num) == CFBooleanGetTypeID() {
            return nil
        }
        return num.intValue
    }
    
    // String → Int
    if let s = any as? String {
        let v = s.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if v.isEmpty { return nil }
        if v == "null" || v == "nil" { return nil }
        
        if let i = Int(v) { return i }
        if let d = Double(v), floor(d) == d {
            return Int(d)
        }
    }
    
    // Anything else (arrays, dicts, etc.) → not decodable as Int
    return nil
}

/// Convenience overload for `Any??`
private func decodeInt(_ any: Any??) -> Int? {
    decodeInt((any ?? nil) as Any?) // swiftlint:disable:this redundant_nil_coalescing
}

/// Decodes a String from a loosely-typed `Any?`.
/// - Parameter any: The value to decode (can be nil, NSNull, String, NSNumber, Int/Double, or Bool).
/// - Returns: String if decodable; nil otherwise.
private func decodeString(_ any: Any?) -> String? {
    // nil / NSNull
    guard let any = any, !(any is NSNull) else { return nil }
    
    // Already String
    if let s = any as? String {
        let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmed.lowercased()
        if lower == "null" || lower == "nil" { return nil }
        return trimmed
    }
    
    // NSNumber (covers JSONSerialization and many bridges).
    if let num = any as? NSNumber {
        // If it's actually a CFBoolean, convert to "true"/"false"
        if CFGetTypeID(num) == CFBooleanGetTypeID() {
            return num.boolValue ? "true" : "false"
        }
        return num.stringValue
    }
    
    // Swift numeric types
    if let i = any as? Int { return String(i) }
    if let d = any as? Double { return String(d) }
    if let f = any as? Float { return String(f) }
    
    // Bool
    if let b = any as? Bool { return b ? "true" : "false" }
    
    // Anything else (arrays, dicts, etc.) → not decodable as String
    return nil
}

/// Convenience overload for `Any??`
private func decodeString(_ any: Any??) -> String? {
    decodeString((any ?? nil) as Any?) // swiftlint:disable:this redundant_nil_coalescing
}

extension Optional where Wrapped == Any {
    func decodeAsBool(allowNonZeroAsTrue: Bool = false) -> Bool? {
        switch self {
        case .some(let v): return decodeBool(v as Any?, allowNonZeroAsTrue: allowNonZeroAsTrue)
        case .none:        return nil
        }
    }
    func decodeAsDouble() -> Double? {
        switch self {
        case .some(let v): return decodeDouble(v as Any?)
        case .none:        return nil
        }
    }
    func decodeAsInt() -> Int? {
        switch self {
        case .some(let v): return decodeInt(v as Any?)
        case .none:        return nil
        }
    }
    func decodeAsString() -> String? {
        switch self {
        case .some(let v): return decodeString(v as Any?)
        case .none:        return nil
        }
    }
}

extension Optional where Wrapped == Any? {
    func decodeAsBool(allowNonZeroAsTrue: Bool = false) -> Bool? {
        decodeBool(self, allowNonZeroAsTrue: allowNonZeroAsTrue)
    }
    func decodeAsDouble() -> Double? {
        decodeDouble(self)
    }
    func decodeAsInt() -> Int? {
        decodeInt(self)
    }
    func decodeAsString() -> String? {
        decodeString(self)
    }
}
