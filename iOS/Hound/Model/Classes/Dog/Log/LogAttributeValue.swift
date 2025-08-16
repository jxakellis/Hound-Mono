//
//  LogAttributeValue.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

/// Mirrors dogLogAttributeValue. Holds exactly one value matching its attribute type's valueType.
final class LogAttributeValue: NSObject, NSCoding, NSCopying, Comparable {

    // MARK: - NSCopying

    func copy(with zone: NSZone? = nil) -> Any {
        let copy = LogAttributeValue(
            attributeValueId: self.attributeValueId,
            logAttributeTypeId: self.logAttributeTypeId,
            valueType: self.valueType,
            logAttributeOptionId: self.logAttributeOptionId,
            valueText: self.valueText,
            valueNumber: self.valueNumber,
            valueBoolean: self.valueBoolean,
            valueDateTime: self.valueDateTime
        )
        return copy
    }

    // MARK: - NSCoding

    required convenience init?(coder aDecoder: NSCoder) {
        let attributeValueId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.attributeValueId.rawValue)
        guard
            let logAttributeTypeId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.logAttributeTypeId.rawValue),
            let valueTypeRaw = aDecoder.decodeOptionalString(forKey: Constant.Key.valueType.rawValue),
            let valueType = LogAttributeValueType(rawValue: valueTypeRaw)
        else { return nil }

        let logAttributeOptionId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.logAttributeOptionId.rawValue)
        let valueText = aDecoder.decodeOptionalString(forKey: Constant.Key.valueText.rawValue)
        let valueNumber = aDecoder.decodeOptionalDouble(forKey: Constant.Key.valueNumber.rawValue)
        let valueBoolean = aDecoder.decodeOptionalBool(forKey: Constant.Key.valueBoolean.rawValue)
        let valueDateTimeString = aDecoder.decodeOptionalString(forKey: Constant.Key.valueDateTime.rawValue)
        let valueDateTime = valueDateTimeString.flatMap { $0.formatISO8601IntoDate() }

        self.init(
            attributeValueId: attributeValueId,
            logAttributeTypeId: logAttributeTypeId,
            valueType: valueType,
            logAttributeOptionId: logAttributeOptionId,
            valueText: valueText,
            valueNumber: valueNumber,
            valueBoolean: valueBoolean,
            valueDateTime: valueDateTime
        )
    }

    func encode(with aCoder: NSCoder) {
        if let attributeValueId = attributeValueId {
            aCoder.encodeRigid(attributeValueId, forKey: Constant.Key.attributeValueId.rawValue)
        }
        aCoder.encodeRigid(logAttributeTypeId, forKey: Constant.Key.logAttributeTypeId.rawValue)
        aCoder.encodeRigid(valueType.rawValue, forKey: Constant.Key.valueType.rawValue)
        if let logAttributeOptionId = logAttributeOptionId {
            aCoder.encodeRigid(logAttributeOptionId, forKey: Constant.Key.logAttributeOptionId.rawValue)
        }
        if let valueText = valueText {
            aCoder.encodeRigid(valueText, forKey: Constant.Key.valueText.rawValue)
        }
        if let valueNumber = valueNumber { aCoder.encodeRigid(valueNumber, forKey: Constant.Key.valueNumber.rawValue) }
        if let valueBoolean = valueBoolean { aCoder.encodeRigid(valueBoolean, forKey: Constant.Key.valueBoolean.rawValue) }
        if let valueDateTime = valueDateTime { aCoder.encodeRigid(valueDateTime.ISO8601FormatWithFractionalSeconds(), forKey: Constant.Key.valueDateTime.rawValue) }
       
    }
    
    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? LogAttributeValue else {
            return false
        }
        if self.attributeValueId != other.attributeValueId { return false }
        if self.logAttributeTypeId != other.logAttributeTypeId { return false }
        if self.valueType != other.valueType { return false }
        if self.logAttributeOptionId != other.logAttributeOptionId { return false }
        if self.valueText != other.valueText { return false }
        if self.valueNumber != other.valueNumber { return false }
        if self.valueBoolean != other.valueBoolean { return false }
        if self.valueDateTime != other.valueDateTime { return false }
        return true
    }
    
    // MARK: - Comparable

    static func < (lhs: LogAttributeValue, rhs: LogAttributeValue) -> Bool {
        let left = LogAttributeType.find(logAttributeTypeId: lhs.logAttributeTypeId)
        let right = LogAttributeType.find(logAttributeTypeId: rhs.logAttributeTypeId)
        let leftOrder = left.sortOrder
        let rightOrder = right.sortOrder
        if leftOrder != rightOrder { return leftOrder < rightOrder }
        return (lhs.attributeValueId ?? .max) < (rhs.attributeValueId ?? .max)
    }

    // MARK: - Properties

    private(set) var attributeValueId: Int?
    private(set) var logAttributeTypeId: Int
    private(set) var valueType: LogAttributeValueType

    // One of these must be populated according to valueType
    var logAttributeOptionId: Int?
    var valueText: String?
    var valueNumber: Double?
    var valueBoolean: Bool?
    var valueDateTime: Date?

    // MARK: - Init

    init(
        attributeValueId: Int? = nil,
        logAttributeTypeId: Int,
        valueType: LogAttributeValueType,
        logAttributeOptionId: Int? = nil,
        valueText: String? = nil,
        valueNumber: Double? = nil,
        valueBoolean: Bool? = nil,
        valueDateTime: Date? = nil
    ) {
        self.attributeValueId = attributeValueId
        self.logAttributeTypeId = logAttributeTypeId
        self.valueType = valueType
        self.logAttributeOptionId = logAttributeOptionId
        self.valueText = valueText
        self.valueNumber = valueNumber
        self.valueBoolean = valueBoolean
        self.valueDateTime = valueDateTime
        super.init()
    }

    /// Build from server body
    convenience init?(fromBody: JSONResponseBody) {
        guard
            let typeId = fromBody[Constant.Key.logAttributeTypeId.rawValue] as? Int,
            let valueTypeRaw = fromBody[Constant.Key.valueType.rawValue] as? String,
            let valueType = LogAttributeValueType(rawValue: valueTypeRaw)
        else { return nil }

        let attributeValueId = fromBody[Constant.Key.attributeValueId.rawValue] as? Int
        let logAttributeOptionId = fromBody[Constant.Key.logAttributeOptionId.rawValue] as? Int
        let valueText = fromBody[Constant.Key.valueText.rawValue] as? String
        let valueNumber = fromBody[Constant.Key.valueNumber.rawValue] as? Double
        let valueBoolean = fromBody[Constant.Key.valueBoolean.rawValue] as? Bool
        let valueDateTime = (fromBody[Constant.Key.valueDateTime.rawValue] as? String).flatMap { $0.formatISO8601IntoDate() }

        self.init(
            attributeValueId: attributeValueId,
            logAttributeTypeId: typeId,
            valueType: valueType,
            logAttributeOptionId: logAttributeOptionId,
            valueText: valueText,
            valueNumber: valueNumber,
            valueBoolean: valueBoolean,
            valueDateTime: valueDateTime
        )
    }

    // MARK: - Request

    func createBody() -> JSONRequestBody {
        var dict: JSONRequestBody = [:]
        dict[Constant.Key.attributeValueId.rawValue] = .int(attributeValueId)
        dict[Constant.Key.logAttributeTypeId.rawValue] = .int(logAttributeTypeId)
        dict[Constant.Key.valueType.rawValue] = .string(valueType.rawValue)
        dict[Constant.Key.logAttributeOptionId.rawValue] = .int(logAttributeOptionId)
        dict[Constant.Key.valueText.rawValue] = .string(valueText)
        dict[Constant.Key.valueNumber.rawValue] = .double(valueNumber)
        dict[Constant.Key.valueBoolean.rawValue] = .bool(valueBoolean)
        dict[Constant.Key.valueDateTime.rawValue] = .string(valueDateTime?.ISO8601FormatWithFractionalSeconds())
        return dict
    }
}
