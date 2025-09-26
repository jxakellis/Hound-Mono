//
//  ConstantOverrides.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/25/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

struct ConstantOverrides: Sendable {
    let limit: [Constant.Limit.Key: Int]
    let length: [Constant.Length.Key: Int]

    static let empty = ConstantOverrides(limit: [:], length: [:])

    init(limit: [Constant.Limit.Key: Int], length: [Constant.Length.Key: Int]) {
        self.limit = limit
        self.length = length
    }

    func apply() {
        Constant.Limit.update(with: limit)
        Constant.Length.update(with: length)
    }

    func encode(with coder: NSCoder) {
        coder.encodeRigid(ConstantOverrides.encode(overrides: limit), forKey: Constant.Key.limit.rawValue)
        coder.encodeRigid(ConstantOverrides.encode(overrides: length), forKey: Constant.Key.length.rawValue)
    }

    static func decode(from coder: NSCoder) -> ConstantOverrides {
        let limit = decodeOverrides(from: coder, key: Constant.Key.limit.rawValue, keyInitializer: Constant.Limit.Key.init(rawValue:), logPrefix: "ConstantOverrides.decode: Limit")
        let length = decodeOverrides(from: coder, key: Constant.Key.length.rawValue, keyInitializer: Constant.Length.Key.init(rawValue:), logPrefix: "ConstantOverrides.decode: Length")
        return ConstantOverrides(limit: limit, length: length)
    }

    static func fromGlobalTypes(body: JSONResponseBody) -> ConstantOverrides {
        let limitBody = normalizeToJSONResponseBody(body[Constant.Key.limit.rawValue])
        let lengthBody = normalizeToJSONResponseBody(body[Constant.Key.length.rawValue])
        let limit = parseLimitOverrides(from: limitBody)
        let length = parseLengthOverrides(from: lengthBody)
        return ConstantOverrides(limit: limit, length: length)
    }
}

private extension ConstantOverrides {
    static func encode<Key>(overrides: [Key: Int]) -> [String: Int] where Key: RawRepresentable, Key.RawValue == String {
        return overrides.reduce(into: [:]) { result, entry in
            result[entry.key.rawValue] = entry.value
        }
    }

    static func decodeOverrides<Key>(
        from coder: NSCoder,
        key: String,
        keyInitializer: (String) -> Key?,
        logPrefix: String
    ) -> [Key: Int] where Key: Hashable {
        guard coder.containsValue(forKey: key) else { return [:] }
        let raw = coder.decodeObject(forKey: key)
        return mapDictionary(raw, keyInitializer: keyInitializer) { message in
            HoundLogger.Storage.Global.types.error("\(logPrefix): \(message)")
        }
    }

    static func parseLimitOverrides(from body: JSONResponseBody?) -> [Constant.Limit.Key: Int] {
        guard let body else { return [:] }
        var overrides: [Constant.Limit.Key: Int] = [:]
        for (rawKey, rawValue) in body {
            guard let key = Constant.Limit.Key(rawValue: rawKey) else {
                HoundLogger.apiResponseDecoding.warning("ConstantOverrides.parseLimitOverrides: Unknown limit key '\(rawKey)' ignored")
                continue
            }
            guard let value = convertToInt(rawValue) else {
                HoundLogger.apiResponseDecoding.warning("ConstantOverrides.parseLimitOverrides: Unable to decode limit override for key '\(rawKey)' with value \(String(describing: rawValue))")
                continue
            }
            overrides[key] = value
        }
        return overrides
    }

    static func parseLengthOverrides(from body: JSONResponseBody?) -> [Constant.Length.Key: Int] {
        guard let body else { return [:] }
        let flattened = flatten(dictionary: body)
        var overrides: [Constant.Length.Key: Int] = [:]
        for (rawKey, rawValue) in flattened {
            guard let key = Constant.Length.Key(rawValue: rawKey) else {
                HoundLogger.apiResponseDecoding.warning("ConstantOverrides.parseLengthOverrides: Unknown length key '\(rawKey)' ignored")
                continue
            }
            guard let value = convertToInt(rawValue) else {
                HoundLogger.apiResponseDecoding.warning("ConstantOverrides.parseLengthOverrides: Unable to decode length override for key '\(rawKey)' with value \(String(describing: rawValue))")
                continue
            }
            overrides[key] = value
        }
        return overrides
    }

    static func mapDictionary<Key>(
        _ raw: Any?,
        keyInitializer: (String) -> Key?,
        log: (String) -> Void
    ) -> [Key: Int] where Key: Hashable {
        guard let dictionary = normalizeToJSONResponseBody(raw) else { return [:] }
        return dictionary.reduce(into: [:]) { result, entry in
            guard let key = keyInitializer(entry.key) else {
                log("Unknown key '\(entry.key)' ignored during decode")
                return
            }
            guard let value = convertToInt(entry.value) else {
                log("Failed to decode integer for key '\(entry.key)' during decode")
                return
            }
            result[key] = value
        }
    }

    static func convertToInt(_ value: Any?) -> Int? {
        guard let value else { return nil }
        if let intValue = value as? Int { return intValue }
        if let number = value as? NSNumber { return number.intValue }
        if let string = value as? String { return Int(string) }
        return nil
    }

    static func normalizeToJSONResponseBody(_ possible: Any??) -> JSONResponseBody? {
        return normalizeToJSONResponseBody(possible ?? nil)
    }

    static func normalizeToJSONResponseBody(_ possible: Any?) -> JSONResponseBody? {
        guard let value = possible else { return nil }
        if let json = value as? JSONResponseBody { return json }
        if let dict = value as? [String: Any?] { return dict }
        if let dict = value as? [String: Any] {
            var converted: JSONResponseBody = [:]
            for (key, element) in dict { converted[key] = element }
            return converted
        }
        if let dict = value as? NSDictionary {
            var converted: JSONResponseBody = [:]
            for (key, element) in dict {
                guard let keyString = key as? String else { continue }
                converted[keyString] = element
            }
            return converted
        }
        return nil
    }

    static func flatten(dictionary: JSONResponseBody, prefix: String? = nil) -> [String: Any?] {
        var flattened: [String: Any?] = [:]
        for (key, value) in dictionary {
            let combinedKey = prefix.map { "\($0).\(key)" } ?? key
            if let nested = normalizeToJSONResponseBody(value) {
                flattened.merge(flatten(dictionary: nested, prefix: combinedKey)) { _, new in new }
                continue
            }
            flattened[combinedKey] = value
        }
        return flattened
    }
}
