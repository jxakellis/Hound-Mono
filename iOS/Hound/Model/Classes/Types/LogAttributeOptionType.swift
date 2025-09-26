//
//  LogAttributeOptionType.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class LogAttributeOptionType: NSObject, Comparable, NSCoding {
    // MARK: - Comparable

    static func < (lhs: LogAttributeOptionType, rhs: LogAttributeOptionType) -> Bool {
        if lhs.sortOrder != rhs.sortOrder {
            return lhs.sortOrder < rhs.sortOrder
        }
        return lhs.logAttributeOptionTypeId < rhs.logAttributeOptionTypeId
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? LogAttributeOptionType else { return false }
        return other.logAttributeOptionTypeId == logAttributeOptionTypeId
    }

    // MARK: - NSCoding

    required convenience init?(coder aDecoder: NSCoder) {
        // logAttributeOptionId depreciated after 4.3.0
        let decodedOptionTypeId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.logAttributeOptionTypeId.rawValue)
            ?? aDecoder.decodeOptionalInteger(forKey: "logAttributeOptionId")
        guard
            let logAttributeOptionTypeId = decodedOptionTypeId,
            let decodedTypeId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.logAttributeTypeId.rawValue),
            let decodedInternal = aDecoder.decodeOptionalString(forKey: Constant.Key.internalValue.rawValue),
            let decodedReadable = aDecoder.decodeOptionalString(forKey: Constant.Key.readableValue.rawValue),
            let decodedSort = aDecoder.decodeOptionalInteger(forKey: Constant.Key.sortOrder.rawValue)
        else {
            return nil
        }
        self.init(
            logAttributeOptionTypeId: logAttributeOptionTypeId,
            logAttributeTypeId: decodedTypeId,
            internalValue: decodedInternal,
            readableValue: decodedReadable,
            sortOrder: decodedSort
        )
    }

    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of errors will happen that results in a completely default dog being decoded.

        aCoder.encodeRigid(logAttributeOptionTypeId, forKey: Constant.Key.logAttributeOptionTypeId.rawValue)
        aCoder.encodeRigid(logAttributeTypeId, forKey: Constant.Key.logAttributeTypeId.rawValue)
        aCoder.encodeRigid(internalValue, forKey: Constant.Key.internalValue.rawValue)
        aCoder.encodeRigid(readableValue, forKey: Constant.Key.readableValue.rawValue)
        aCoder.encodeRigid(sortOrder, forKey: Constant.Key.sortOrder.rawValue)
    }

    // MARK: - Properties

    private(set) var logAttributeOptionTypeId: Int
    private(set) var logAttributeTypeId: Int
    private(set) var internalValue: String
    private(set) var readableValue: String
    private(set) var sortOrder: Int

    // MARK: - Main

    init(
        logAttributeOptionTypeId: Int,
        logAttributeTypeId: Int,
        internalValue: String,
        readableValue: String,
        sortOrder: Int
    ) {
        self.logAttributeOptionTypeId = logAttributeOptionTypeId
        self.logAttributeTypeId = logAttributeTypeId
        self.internalValue = internalValue
        self.readableValue = readableValue
        self.sortOrder = sortOrder
        super.init()
    }

    convenience init?(fromBody: JSONResponseBody) {
        // logAttributeOptionId depreciated after 4.3.0
        let decodedOptionTypeId = fromBody[Constant.Key.logAttributeOptionTypeId.rawValue].decodeAsInt()
            ?? fromBody["logAttributeOptionId"].decodeAsInt()
        guard
            let idVal = decodedOptionTypeId,
            let typeIdVal = fromBody[Constant.Key.logAttributeTypeId.rawValue].decodeAsInt(),
            let internalVal = fromBody[Constant.Key.internalValue.rawValue].decodeAsString(),
            let readableVal = fromBody[Constant.Key.readableValue.rawValue].decodeAsString(),
            let sortOrderVal = fromBody[Constant.Key.sortOrder.rawValue].decodeAsInt()
        else {
            return nil
        }

        self.init(
            logAttributeOptionTypeId: idVal,
            logAttributeTypeId: typeIdVal,
            internalValue: internalVal,
            readableValue: readableVal,
            sortOrder: sortOrderVal
        )
    }

    // MARK: - Functions

    static func find(logAttributeOptionTypeId: Int) -> LogAttributeOptionType {
        return GlobalTypes.shared.findLogAttributeOptionType(logAttributeOptionTypeId: logAttributeOptionTypeId)
    }
}
