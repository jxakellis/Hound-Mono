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
