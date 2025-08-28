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
    case object(NSSecureCoding & AnyObject) // any NSSecureCoding object (incl. custom classes)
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
    
    func encodeRigid<T: NSSecureCoding & AnyObject>(_ object: T, forKey key: String) {
        encode(object, forKey: key)
    }
    
    func encodeRigid<T: NSSecureCoding & AnyObject>(_ array: [T], forKey key: String) {
        encode(array as NSArray, forKey: key)
    }
    
    func encodeRigid<T: NSSecureCoding & AnyObject & Hashable>(_ set: Set<T>, forKey key: String) {
        encode(Array(set) as NSArray, forKey: key)
    }
    
    func encodeRigid<V: NSSecureCoding & AnyObject>(_ dict: [String: V], forKey key: String) {
        encode(dict as NSDictionary, forKey: key)
    }
}

extension NSCoder {
    func decodeOptionalInteger(forKey key: String) -> Int? {
        return containsValue(forKey: key) ? decodeInteger(forKey: key) : nil
    }
    
    func decodeOptionalBool(forKey key: String) -> Bool? {
        return containsValue(forKey: key) ? decodeBool(forKey: key) : nil
    }
    
    func decodeOptionalDouble(forKey key: String) -> Double? {
        return containsValue(forKey: key) ? decodeDouble(forKey: key) : nil
    }
    
    func decodeOptionalFloat(forKey key: String) -> Float? {
        return containsValue(forKey: key) ? decodeFloat(forKey: key) : nil
    }
    
    func decodeOptionalString(forKey key: String) -> String? {
        guard containsValue(forKey: key) else { return nil }
        return decodeObject(of: [NSString.self], forKey: key) as? String
    }
    
    func decodeOptionalData(forKey key: String) -> Data? {
        guard containsValue(forKey: key) else { return nil }
        return decodeObject(of: NSData.self, forKey: key) as Data?
    }
    
    /// Decodes an optional object that conforms to `NSSecureCoding`.
    func decodeOptionalObject<T: NSSecureCoding & NSObject>(of type: T.Type, forKey key: String) -> T? {
        guard containsValue(forKey: key) else { return nil }
        return decodeObject(of: type, forKey: key)
    }
    
    /// Overload for decoding optional `Date` values.
    ///
    /// `Date` is a struct and does not conform to `NSSecureCoding`, but `NSDate` does.
    /// We decode as `NSDate` and bridge back to `Date`.
    func decodeOptionalObject(of type: Date.Type, forKey key: String) -> Date? {
        containsValue(forKey: key) ? (decodeObject(of: NSDate.self, forKey: key) as Date?) : nil
    }
    
    func decodeOptionalArray<T: NSSecureCoding & NSObject>(of type: T.Type, forKey key: String) -> [T]? {
        guard containsValue(forKey: key) else { return nil }
        return decodeObject(of: [NSArray.self, type], forKey: key) as? [T]
    }
    
    func decodeOptionalSet<T: NSSecureCoding & NSObject & Hashable>(of type: T.Type, forKey key: String) -> Set<T>? {
        guard let array: [T] = decodeOptionalArray(of: type, forKey: key) else { return nil }
        return Set(array)
    }
    
    func decodeOptionalDictionary<V: NSSecureCoding & NSObject>(of valueType: V.Type, forKey key: String) -> [String: V]? {
        guard containsValue(forKey: key) else { return nil }
        return decodeObject(of: [NSDictionary.self, NSString.self, valueType], forKey: key) as? [String: V]
    }
    
}
