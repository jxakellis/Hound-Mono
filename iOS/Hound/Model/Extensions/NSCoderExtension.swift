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
    case object(NSCoding & AnyObject)           // any NSCoding object (incl. custom classes)
    case array([RigidValue])                    // homogeneous or mixed
    case dict([String: RigidValue])             // string-keyed dictionaries
    
    fileprivate func toFoundation() -> Any {
        switch self {
        case .int(let v):       return NSNumber(value: v)
        case .bool(let v):      return NSNumber(value: v)
        case .double(let v):    return NSNumber(value: v)
        case .float(let v):     return NSNumber(value: v)
        case .string(let v):    return v as NSString
        case .data(let v):      return v as NSData
        case .date(let v):      return v as NSDate
        case .object(let o):    return o
        case .array(let a):     return a.map { $0.toFoundation() } as NSArray
        case .dict(let d):      return d.mapValues { $0.toFoundation() } as NSDictionary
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
        return decodeOptionalObject(forKey: key)
    }
    
    func decodeOptionalObject<T>(forKey key: String) -> T? {
        return containsValue(forKey: key) ? decodeObject(forKey: key) as? T : nil
    }
}
