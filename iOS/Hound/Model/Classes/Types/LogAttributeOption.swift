//
//  LogAttributeOption.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class LogAttributeOption: NSObject, Comparable, NSSecureCoding {
    // MARK: - Comparable

    static func < (lhs: LogAttributeOption, rhs: LogAttributeOption) -> Bool {
        if lhs.sortOrder != rhs.sortOrder {
            return lhs.sortOrder < rhs.sortOrder
        }
        return lhs.logAttributeOptionId < rhs.logAttributeOptionId
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? LogAttributeOption else { return false }
        return other.logAttributeOptionId == logAttributeOptionId
    }

    // MARK: - NSSecureCoding
    static var supportsSecureCoding: Bool { true }

    required convenience init?(coder aDecoder: NSCoder) {
        guard
            let decodedId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.logAttributeOptionId.rawValue),
            let decodedTypeId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.logAttributeTypeId.rawValue),
            let decodedInternal = aDecoder.decodeOptionalString(forKey: Constant.Key.internalValue.rawValue),
            let decodedReadable = aDecoder.decodeOptionalString(forKey: Constant.Key.readableValue.rawValue),
            let decodedSort = aDecoder.decodeOptionalInteger(forKey: Constant.Key.sortOrder.rawValue)
        else {
            return nil
        }
        self.init(
            logAttributeOptionId: decodedId,
            logAttributeTypeId: decodedTypeId,
            internalValue: decodedInternal,
            readableValue: decodedReadable,
            sortOrder: decodedSort
        )
    }

    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.

        aCoder.encodeRigid(logAttributeOptionId, forKey: Constant.Key.logAttributeOptionId.rawValue)
        aCoder.encodeRigid(logAttributeTypeId, forKey: Constant.Key.logAttributeTypeId.rawValue)
        aCoder.encodeRigid(internalValue, forKey: Constant.Key.internalValue.rawValue)
        aCoder.encodeRigid(readableValue, forKey: Constant.Key.readableValue.rawValue)
        aCoder.encodeRigid(sortOrder, forKey: Constant.Key.sortOrder.rawValue)
    }

    // MARK: - Properties

    private(set) var logAttributeOptionId: Int
    private(set) var logAttributeTypeId: Int
    private(set) var internalValue: String
    private(set) var readableValue: String
    private(set) var sortOrder: Int

    // MARK: - Main

    init(
        logAttributeOptionId: Int,
        logAttributeTypeId: Int,
        internalValue: String,
        readableValue: String,
        sortOrder: Int
    ) {
        self.logAttributeOptionId = logAttributeOptionId
        self.logAttributeTypeId = logAttributeTypeId
        self.internalValue = internalValue
        self.readableValue = readableValue
        self.sortOrder = sortOrder
        super.init()
    }

    convenience init?(fromBody: JSONResponseBody) {
        guard
            let idVal = fromBody[Constant.Key.logAttributeOptionId.rawValue].decodeAsInt(),
            let typeIdVal = fromBody[Constant.Key.logAttributeTypeId.rawValue].decodeAsInt(),
            let internalVal = fromBody[Constant.Key.internalValue.rawValue].decodeAsString(),
            let readableVal = fromBody[Constant.Key.readableValue.rawValue].decodeAsString(),
            let sortOrderVal = fromBody[Constant.Key.sortOrder.rawValue].decodeAsInt()
        else {
            return nil
        }

        self.init(
            logAttributeOptionId: idVal,
            logAttributeTypeId: typeIdVal,
            internalValue: internalVal,
            readableValue: readableVal,
            sortOrder: sortOrderVal
        )
    }

    // MARK: - Functions

    static func find(logAttributeOptionId: Int) -> LogAttributeOption {
        guard let found = GlobalTypes.shared.logAttributeOptions.first(where: { $0.logAttributeOptionId == logAttributeOptionId }) else {
            HoundLogger.general.error("LogAttributeOption.find: No LogAttributeOption found for id \(logAttributeOptionId). Returning default LogAttributeOption.")
            return GlobalTypes.shared.logAttributeOptions[0]
        }
        return found
    }
}
