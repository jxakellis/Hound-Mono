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

    func copy(with _: NSZone? = nil) -> Any {
        // IMPORTANT: The setter method for properties may modify values. We want to clone exactly what is stored, so access stored properties directly.
        let copy = LogAttributeValue(
            attributeValueId: attributeValueId,
            logAttributeTypeId: logAttributeTypeId,
            valueType: valueType,
            logAttributeOptionTypeId: logAttributeOptionTypeId,
            valueText: valueText,
            valueNumber: valueNumber,
            valueBoolean: valueBoolean,
            valueDateTime: valueDateTime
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

        // logAttributeOptionId depreciated after 4.3.0
        let logAttributeOptionTypeId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.logAttributeOptionTypeId.rawValue)
            ?? aDecoder.decodeOptionalInteger(forKey: "logAttributeOptionId")
        let valueText = aDecoder.decodeOptionalString(forKey: Constant.Key.valueText.rawValue)
        let valueNumber = aDecoder.decodeOptionalDouble(forKey: Constant.Key.valueNumber.rawValue)
        let valueBoolean = aDecoder.decodeOptionalBool(forKey: Constant.Key.valueBoolean.rawValue)
        let valueDateTimeString = aDecoder.decodeOptionalString(forKey: Constant.Key.valueDateTime.rawValue)
        let valueDateTime = valueDateTimeString.flatMap { $0.formatISO8601IntoDate() }

        self.init(
            attributeValueId: attributeValueId,
            logAttributeTypeId: logAttributeTypeId,
            valueType: valueType,
            logAttributeOptionTypeId: logAttributeOptionTypeId,
            valueText: valueText,
            valueNumber: valueNumber,
            valueBoolean: valueBoolean,
            valueDateTime: valueDateTime
        )
    }

    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.
        if let attributeValueId {
            aCoder.encodeRigid(attributeValueId, forKey: Constant.Key.attributeValueId.rawValue)
        }
        aCoder.encodeRigid(logAttributeTypeId, forKey: Constant.Key.logAttributeTypeId.rawValue)
        aCoder.encodeRigid(valueType.rawValue, forKey: Constant.Key.valueType.rawValue)
        if let logAttributeOptionTypeId {
            aCoder.encodeRigid(logAttributeOptionTypeId, forKey: Constant.Key.logAttributeOptionTypeId.rawValue)
        }
        if let valueText {
            aCoder.encodeRigid(valueText, forKey: Constant.Key.valueText.rawValue)
        }
        if let valueNumber { aCoder.encodeRigid(valueNumber, forKey: Constant.Key.valueNumber.rawValue) }
        if let valueBoolean { aCoder.encodeRigid(valueBoolean, forKey: Constant.Key.valueBoolean.rawValue) }
        if let valueDateTime { aCoder.encodeRigid(valueDateTime.ISO8601FormatWithFractionalSeconds(), forKey: Constant.Key.valueDateTime.rawValue) }
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? LogAttributeValue else {
            return false
        }
        if attributeValueId != other.attributeValueId { return false }
        if logAttributeTypeId != other.logAttributeTypeId { return false }
        if valueType != other.valueType { return false }
        if logAttributeOptionTypeId != other.logAttributeOptionTypeId { return false }
        if valueText != other.valueText { return false }
        if valueNumber != other.valueNumber { return false }
        if valueBoolean != other.valueBoolean { return false }
        if !Date.areTolerantlyEqual(valueDateTime, other.valueDateTime) { return false }
        return true
    }
    
    func equalsIgnoringId(_ other: LogAttributeValue) -> Bool {
        let copy = self.copy() as? LogAttributeValue
        guard let copy else {
            return false
        }
        copy.attributeValueId = other.attributeValueId
        return copy == other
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
    var logAttributeOptionTypeId: Int?
    var valueText: String?
    var valueNumber: Double?
    var valueBoolean: Bool?
    var valueDateTime: Date?

    // MARK: - Init

    init(
        attributeValueId: Int? = nil,
        logAttributeTypeId: Int,
        valueType: LogAttributeValueType,
        logAttributeOptionTypeId: Int? = nil,
        valueText: String? = nil,
        valueNumber: Double? = nil,
        valueBoolean: Bool? = nil,
        valueDateTime: Date? = nil
    ) {
        self.attributeValueId = attributeValueId
        self.logAttributeTypeId = logAttributeTypeId
        self.valueType = valueType
        self.logAttributeOptionTypeId = logAttributeOptionTypeId
        self.valueText = valueText
        self.valueNumber = valueNumber
        self.valueBoolean = valueBoolean
        self.valueDateTime = valueDateTime
        super.init()
    }

    /// Build from server body
    convenience init?(fromBody: JSONResponseBody) {
        guard
            let typeId = fromBody[Constant.Key.logAttributeTypeId.rawValue].decodeAsInt(),
            let valueTypeRaw = fromBody[Constant.Key.valueType.rawValue].decodeAsString(),
            let valueType = LogAttributeValueType(rawValue: valueTypeRaw)
        else { return nil }

        let attributeValueId = fromBody[Constant.Key.attributeValueId.rawValue].decodeAsInt()
        // logAttributeOptionId depreciated after 4.3.0
        let logAttributeOptionTypeId = fromBody[Constant.Key.logAttributeOptionTypeId.rawValue].decodeAsInt()
            ?? fromBody["logAttributeOptionId"].decodeAsInt()
        let valueText = fromBody[Constant.Key.valueText.rawValue].decodeAsString()
        let valueNumber = fromBody[Constant.Key.valueNumber.rawValue]?.decodeAsDouble()
        let valueBoolean = fromBody[Constant.Key.valueBoolean.rawValue]?.decodeAsBool()
        let valueDateTime = (fromBody[Constant.Key.valueDateTime.rawValue].decodeAsString()).flatMap { $0.formatISO8601IntoDate() }

        self.init(
            attributeValueId: attributeValueId,
            logAttributeTypeId: typeId,
            valueType: valueType,
            logAttributeOptionTypeId: logAttributeOptionTypeId,
            valueText: valueText,
            valueNumber: valueNumber,
            valueBoolean: valueBoolean,
            valueDateTime: valueDateTime
        )
    }
    
    // MARK: - Function
    
    func overrideWithServerMeta(attributeValueId: Int?) {
        self.attributeValueId = attributeValueId
    }

    // MARK: - Request

    func createBody() -> JSONRequestBody {
        var body: JSONRequestBody = [:]
        body[Constant.Key.attributeValueId.rawValue] = .int(attributeValueId)
        body[Constant.Key.logAttributeTypeId.rawValue] = .int(logAttributeTypeId)
        body[Constant.Key.valueType.rawValue] = .string(valueType.rawValue)
        body[Constant.Key.logAttributeOptionTypeId.rawValue] = .int(logAttributeOptionTypeId)
        // logAttributeOptionId depreciated after 4.3.0
        body["logAttributeOptionId"] = .int(logAttributeOptionTypeId)
        body[Constant.Key.valueText.rawValue] = .string(valueText)
        body[Constant.Key.valueNumber.rawValue] = .double(valueNumber)
        body[Constant.Key.valueBoolean.rawValue] = .bool(valueBoolean)
        body[Constant.Key.valueDateTime.rawValue] = .string(valueDateTime?.ISO8601FormatWithFractionalSeconds())
        return body
    }
}
