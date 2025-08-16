//
//  LogAttributeType.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

enum LogAttributeValueType: String {
    case option
    case text
    case number
    case boolean
    case datetime
}

final class LogAttributeType: NSObject, Comparable, NSCoding {
    
    // MARK: - Comparable
    
    static func < (lhs: LogAttributeType, rhs: LogAttributeType) -> Bool {
        if lhs.sortOrder != rhs.sortOrder {
            return lhs.sortOrder < rhs.sortOrder
        }
        return lhs.logAttributeTypeId < rhs.logAttributeTypeId
    }
    
    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? LogAttributeType else { return false }
        return other.logAttributeTypeId == self.logAttributeTypeId
    }
    
    // MARK: - NSCoding
    
    required convenience init?(coder aDecoder: NSCoder) {
        
        guard
            let decodedId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.logAttributeTypeId.rawValue),
            let decodedInternal = aDecoder.decodeOptionalString(forKey: Constant.Key.internalValue.rawValue),
            let decodedReadable = aDecoder.decodeOptionalString(forKey: Constant.Key.readableValue.rawValue),
            let decodedValueTypeString = aDecoder.decodeOptionalString(forKey: Constant.Key.valueType.rawValue),
            let decodedValueType = LogAttributeValueType(rawValue: decodedValueTypeString),
            let decodedSortOrder = aDecoder.decodeOptionalInteger(forKey: Constant.Key.sortOrder.rawValue)
        else {
            return nil
        }
        self.init(
            logAttributeTypeId: decodedId,
            internalValue: decodedInternal,
            readableValue: decodedReadable,
            valueType: decodedValueType,
            sortOrder: decodedSortOrder
        )
    }
    
    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.
        
        aCoder.encodeRigid(logAttributeTypeId, forKey: Constant.Key.logAttributeTypeId.rawValue)
        aCoder.encodeRigid(internalValue, forKey: Constant.Key.internalValue.rawValue)
        aCoder.encodeRigid(readableValue, forKey: Constant.Key.readableValue.rawValue)
        aCoder.encodeRigid(valueType.rawValue, forKey: Constant.Key.valueType.rawValue)
        aCoder.encodeRigid(sortOrder, forKey: Constant.Key.sortOrder.rawValue)
    }
    
    // MARK: - Properties
    
    private(set) var logAttributeTypeId: Int
    private(set) var internalValue: String
    private(set) var readableValue: String
    private(set) var valueType: LogAttributeValueType
    private(set) var sortOrder: Int
    
    var isOptionBased: Bool { valueType == .option }
    
    var associatedOptions: [LogAttributeOption] {
        return GlobalTypes.shared.logAttributeOptions
            .filter { $0.logAttributeTypeId == self.logAttributeTypeId }
            .sorted()
    }
    
    // MARK: - Main
    
    init(
        logAttributeTypeId: Int,
        internalValue: String,
        readableValue: String,
        valueType: LogAttributeValueType,
        sortOrder: Int
    ) {
        self.logAttributeTypeId = logAttributeTypeId
        self.internalValue = internalValue
        self.readableValue = readableValue
        self.valueType = valueType
        self.sortOrder = sortOrder
        super.init()
    }
    
    convenience init?(fromBody: JSONResponseBody) {
        guard
            let idVal = fromBody[Constant.Key.logAttributeTypeId.rawValue] as? Int,
            let internalVal = fromBody[Constant.Key.internalValue.rawValue] as? String,
            let readableVal = fromBody[Constant.Key.readableValue.rawValue] as? String,
            let valueTypeString = fromBody[Constant.Key.valueType.rawValue] as? String,
            let valueTypeVal = LogAttributeValueType(rawValue: valueTypeString),
            let sortOrderVal = fromBody[Constant.Key.sortOrder.rawValue] as? Int
        else {
            return nil
        }
        
        self.init(
            logAttributeTypeId: idVal,
            internalValue: internalVal,
            readableValue: readableVal,
            valueType: valueTypeVal,
            sortOrder: sortOrderVal
        )
    }
    
    // MARK: - Functions
    
    static func find(logAttributeTypeId: Int) -> LogAttributeType {
        guard let found = GlobalTypes.shared.logAttributeTypes.first(where: { $0.logAttributeTypeId == logAttributeTypeId }) else {
            HoundLogger.general.error("LogAttributeType.find: No LogAttributeType found for id \(logAttributeTypeId). Returning default LogAttributeType.")
            return GlobalTypes.shared.logAttributeTypes[0]
        }
        return found
    }
    
}
