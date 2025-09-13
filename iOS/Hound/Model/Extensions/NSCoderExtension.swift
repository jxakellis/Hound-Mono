//
//  NSCoderExtension.swift
//  Hound
//
//  Created by Jonathan Xakellis on 6/22/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

// MARK: - Rigid value + conversion

public enum RigidValue {
    case int(Int)
    case bool(Bool)
    case double(Double)
    case float(Float)
    case string(String)
    case data(Data)
    case date(Date)
    case object(NSCoding & AnyObject) // any NSCoding object (incl. custom classes)
    case array([RigidValue]) // homogeneous or mixed
    case dict([String: RigidValue]) // string-keyed dictionaries
    
    fileprivate func toFoundation() -> Any {
        switch self {
        case let .int(v): return NSNumber(value: v)
        case let .bool(v): return NSNumber(value: v)
        case let .double(v): return NSNumber(value: v)
        case let .float(v): return NSNumber(value: v)
        case let .string(v): return v as NSString
        case let .data(v): return v as NSData
        case let .date(v): return v as NSDate
        case let .object(o): return o
        case let .array(a): return a.map { $0.toFoundation() } as NSArray
        case let .dict(d): return d.mapValues { $0.toFoundation() } as NSDictionary
        }
    }
}

// MARK: - Convertible protocol

public protocol RigidValueConvertible {
    var rigidValue: RigidValue { get }
}

// Primitives / Foundation
extension Int: RigidValueConvertible { public var rigidValue: RigidValue { .int(self) } }
extension Bool: RigidValueConvertible { public var rigidValue: RigidValue { .bool(self) } }
extension Double: RigidValueConvertible { public var rigidValue: RigidValue { .double(self) } }
extension Float: RigidValueConvertible { public var rigidValue: RigidValue { .float(self) } }
extension String: RigidValueConvertible { public var rigidValue: RigidValue { .string(self) } }
extension Data: RigidValueConvertible { public var rigidValue: RigidValue { .data(self) } }
extension Date: RigidValueConvertible { public var rigidValue: RigidValue { .date(self) } }

public extension RawRepresentable where RawValue: RigidValueConvertible {
    var rigidValue: RigidValue { rawValue.rigidValue }
}

extension Array: RigidValueConvertible where Element: RigidValueConvertible {
    public var rigidValue: RigidValue { .array(map { $0.rigidValue }) }
}

extension Set: RigidValueConvertible where Element: RigidValueConvertible {
    public var rigidValue: RigidValue { .array(map { $0.rigidValue }) }
}

extension Dictionary: RigidValueConvertible where Key == String, Value: RigidValueConvertible {
    public var rigidValue: RigidValue { .dict(mapValues { $0.rigidValue }) }
}

public extension NSCoder {
    func encodeRigid<T: RigidValueConvertible>(_ value: T, forKey key: String) {
        encode(value.rigidValue.toFoundation(), forKey: key)
    }
    
    func encodeRigid<T: NSCoding & AnyObject>(_ object: T, forKey key: String) {
        encode(object, forKey: key)
    }
    
    func encodeRigid<T: NSCoding & AnyObject>(_ array: [T], forKey key: String) {
        encode(array as NSArray, forKey: key)
    }
    
    func encodeRigid<T: NSCoding & AnyObject & Hashable>(_ set: Set<T>, forKey key: String) {
        encode(Array(set) as NSArray, forKey: key)
    }
    
    func encodeRigid<V: NSCoding & AnyObject>(_ dict: [String: V], forKey key: String) {
        encode(dict as NSDictionary, forKey: key)
    }

    // MARK: - Optional helpers

    /// Only encodes `value` if it is non-nil. This guards against accidentally
    /// encoding a primitive `nil` which would poison the entire archive and cause
    /// subsequent decodes to default to zero/false/empty values.
    func encodeRigidIfPresent<T: RigidValueConvertible>(_ value: T?, forKey key: String) {
        guard let value else { return }
        encodeRigid(value, forKey: key)
    }

    /// Only encodes `object` if it is non-nil.
    func encodeRigidIfPresent<T: NSCoding & AnyObject>(_ object: T?, forKey key: String) {
        guard let object else { return }
        encodeRigid(object, forKey: key)
    }

    /// Only encodes `array` if it is non-nil.
    func encodeRigidIfPresent<T: NSCoding & AnyObject>(_ array: [T]?, forKey key: String) {
        guard let array else { return }
        encodeRigid(array, forKey: key)
    }

    /// Only encodes `set` if it is non-nil.
    func encodeRigidIfPresent<T: NSCoding & AnyObject & Hashable>(_ set: Set<T>?, forKey key: String) {
        guard let set else { return }
        encodeRigid(set, forKey: key)
    }

    /// Only encodes `dict` if it is non-nil.
    func encodeRigidIfPresent<V: NSCoding & AnyObject>(_ dict: [String: V]?, forKey key: String) {
        guard let dict else { return }
        encodeRigid(dict, forKey: key)
    }
}

extension NSCoder {
    func decodeOptionalInteger(forKey key: String) -> Int? {
        guard containsValue(forKey: key) else { return nil }
        // Non-secure path first to avoid poisoning the decoder if the stored
        // value is of an unexpected type.
        if let n = decodeObject(forKey: key) as? NSNumber { return n.intValue }
        // Secure path fallback
        if let n = decodeObject(of: NSNumber.self, forKey: key) { return n.intValue }
        return nil
    }

    func decodeOptionalBool(forKey key: String) -> Bool? {
        guard containsValue(forKey: key) else { return nil }
        // Non-secure path first
        if let n = decodeObject(forKey: key) as? NSNumber { return n.boolValue }
        // Secure path fallback
        if let n = decodeObject(of: NSNumber.self, forKey: key) { return n.boolValue }
        return nil
    }

    func decodeOptionalDouble(forKey key: String) -> Double? {
        guard containsValue(forKey: key) else { return nil }
        // Non-secure path first
        if let n = decodeObject(forKey: key) as? NSNumber { return n.doubleValue }
        // Secure path fallback
        if let n = decodeObject(of: NSNumber.self, forKey: key) { return n.doubleValue }
        return nil
    }

    func decodeOptionalFloat(forKey key: String) -> Float? {
        guard containsValue(forKey: key) else { return nil }
        // Non-secure path first
        if let n = decodeObject(forKey: key) as? NSNumber { return n.floatValue }
        // Secure path fallback
        if let n = decodeObject(of: NSNumber.self, forKey: key) { return n.floatValue }
        return nil
    }

    func decodeOptionalString(forKey key: String) -> String? {
        guard containsValue(forKey: key) else { return nil }
        // Non-secure path first
        if let s = decodeObject(forKey: key) as? String { return s }
        if let ns = decodeObject(forKey: key) as? NSString { return ns as String }
        // Secure path fallback
        if let s = decodeObject(of: [NSString.self], forKey: key) as? String { return s }
        return nil
    }

    func decodeOptionalData(forKey key: String) -> Data? {
        guard containsValue(forKey: key) else { return nil }
        // Non-secure path first
        if let d = decodeObject(forKey: key) as? Data { return d }
        if let nd = decodeObject(forKey: key) as? NSData { return nd as Data }
        // Secure path fallback
        if let d = decodeObject(of: NSData.self, forKey: key) as Data? { return d }
        return nil
    }

    func decodeOptionalObject<T: NSCoding & NSObject>(of type: T.Type, forKey key: String) -> T? {
        guard containsValue(forKey: key) else { return nil }
        // Non-secure path first
        if let obj = decodeObject(forKey: key) as? T { return obj }
        // Secure path fallback
        return decodeObject(of: type, forKey: key)
    }

    func decodeOptionalObject(of type: Date.Type, forKey key: String) -> Date? {
        guard containsValue(forKey: key) else { return nil }
        // Non-secure path first
        if let d = decodeObject(forKey: key) as? Date { return d }
        if let nd = decodeObject(forKey: key) as? NSDate { return nd as Date }
        // Secure path fallback
        if let d = decodeObject(of: NSDate.self, forKey: key) as Date? { return d }
        return nil
    }
    
    func decodeOptionalArray<T: NSCoding & NSObject>(of type: T.Type, forKey key: String) -> [T]? {
        guard containsValue(forKey: key) else { return nil }

        // 1) Legacy/non-secure path first
        if let legacy = decodeObject(forKey: key) as? [T] {
            return legacy
        }

        // 2) Secure fallback (NSArray + element type)
        if let secure = decodeObject(of: [NSArray.self, type], forKey: key) as? [T] {
            return secure
        }

        // 3) Bridging fallback: element-by-element cast
        if let anyArray = decodeObject(forKey: key) as? [Any] {
            let casted = anyArray.compactMap { $0 as? T }
            return casted.isEmpty ? nil : casted
        }

        return nil
    }
    
    func decodeOptionalSet<T: NSCoding & NSObject & Hashable>(of type: T.Type, forKey key: String) -> Set<T>? {
        guard let array: [T] = decodeOptionalArray(of: type, forKey: key) else { return nil }
        return Set(array)
    }
    
    func decodeOptionalDictionary<V: NSCoding & NSObject>(of valueType: V.Type, forKey key: String) -> [String: V]? {
        guard containsValue(forKey: key) else { return nil }

        // 1) Legacy/non-secure path first
        if let legacy = decodeObject(forKey: key) as? [String: V] {
            return legacy
        }

        // 2) Secure fallback (NSDictionary + NSString keys + valueType)
        if let secure = decodeObject(of: [NSDictionary.self, NSString.self, valueType], forKey: key) as? [String: V] {
            return secure
        }

        // 3) Bridging fallback: rebuild from [String: Any]
        if let anyDict = decodeObject(forKey: key) as? [String: Any] {
            var out: [String: V] = [:]
            for (k, v) in anyDict {
                if let vv = v as? V { out[k] = vv }
            }
            return out.isEmpty ? nil : out
        }

        return nil
    }
    
}
