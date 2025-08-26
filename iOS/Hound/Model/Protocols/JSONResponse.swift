//
//  JSONResponseBody.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/25/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

typealias JSONResponseBody = [String: Any?]
typealias JSONResponseData = [String: AnyDecodable]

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

extension Dictionary where Key == String, Value == AnyDecodable {
    var toJSONResponseBody: JSONResponseBody {
        var out: JSONResponseBody = [:]
        for (k, v) in self {
            out[k] = v.value
        }
        return out
    }
}
