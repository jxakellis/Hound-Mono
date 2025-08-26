//
//  JSONTypes.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/10/24.
//  Copyright © 2024 Jonathan Xakellis. All rights reserved.
//

import Foundation

typealias JSONRequestBody = [String: JSONValue?]
typealias JSONResponseBody = [String: Any?]

/// Decodes a Bool from a loosely-typed `Any?`.
/// - Parameters:
///   - any: The value to decode (can be nil, NSNull, Bool, NSNumber, Int/Double, or String).
///   - allowNonZeroAsTrue: If true, any non-zero numeric decodes to `true` (C-style truthiness).
///                         If false (default), only 0 → false and 1 → true are accepted; other numbers → nil.
/// - Returns: Bool if decodable; nil otherwise.
func decodeBool(_ any: Any?, allowNonZeroAsTrue: Bool = false) -> Bool? {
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

func decodeBool(_ any: Any??, allowNonZeroAsTrue: Bool = false) -> Bool? {
    decodeBool(
        (any ?? nil) as Any?, // swiftlint:disable:this redundant_nil_coalescing
        allowNonZeroAsTrue: allowNonZeroAsTrue
    )
}

struct AnyDecodable: Decodable {
    let value: Any?

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            value = nil
        }
        else if let boolVal = try? container.decode(Bool.self) {
            value = boolVal
        }
        else if let intVal = try? container.decode(Int.self) {
            value = intVal
        }
        else if let doubleVal = try? container.decode(Double.self) {
            value = doubleVal
        }
        else if let stringVal = try? container.decode(String.self) {
            value = stringVal
        }
        else if let arrayVal = try? container.decode([AnyDecodable].self) {
            value = arrayVal.map { $0.value }
        }
        else if let dictVal = try? container.decode([String: AnyDecodable].self) {
            value = dictVal.mapValues { $0.value }
        }
        else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported JSON value")
        }
    }
}

typealias JSONResponseData = [String: AnyDecodable]

enum JSONValue {
    case string(String?)
    case int(Int?)
    case double(Double?)
    case bool(Bool?)
    case array([JSONValue?])
    case object([String: JSONValue?])

    func toAny() -> Any? {
        switch self {
        case let .string(str): return str
        case let .int(int): return int
        case let .double(dbl): return dbl
        case let .bool(bool): return bool
        case let .array(arr):
            // For JSON, NSNull represents nil elements in arrays
            return arr.map { $0?.toAny() ?? NSNull() }
        case let .object(obj):
            // Remove any nil values if needed, or keep as NSNull
            var dict = [String: Any]()
            for (key, value) in obj {
                dict[key] = value?.toAny() ?? NSNull()
            }
            return dict
        }
    }
}

extension Dictionary where Key == String, Value == JSONValue? {
    func toAnyDictionary() -> [String: Any] {
        var out = [String: Any]()
        for (k, v) in self {
            if let val = v?.toAny() {
                out[k] = val
            }
            else {
                out[k] = NSNull() // or skip if you prefer to omit null keys
            }
        }
        return out
    }
}

extension Dictionary where Key == String, Value == AnyDecodable {
    var toJSONResponseBody: JSONResponseBody {
        var out: JSONResponseBody = [:]
        for (k, v) in self {
            out[k] = v.value
        }
        return out
    }
}
