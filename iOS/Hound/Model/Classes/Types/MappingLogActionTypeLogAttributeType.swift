//
//  MappingLogActionTypeLogAttributeType.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class MappingLogActionTypeLogAttributeType: NSObject, Comparable, NSSecureCoding {
    // MARK: - Comparable

    static func < (lhs: MappingLogActionTypeLogAttributeType, rhs: MappingLogActionTypeLogAttributeType) -> Bool {
        return lhs.mappingId < rhs.mappingId
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? MappingLogActionTypeLogAttributeType else { return false }
        return other.mappingId == mappingId
    }

    // MARK: - NSSecureCoding
    static var supportsSecureCoding: Bool { true }

    required convenience init?(coder aDecoder: NSCoder) {
        guard
            let decodedMappingId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.mappingId.rawValue),
            let decodedLogActionTypeId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.logActionTypeId.rawValue),
            let decodedLogAttributeTypeId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.logAttributeTypeId.rawValue)
        else {
            return nil
        }
        self.init(
            mappingId: decodedMappingId,
            logActionTypeId: decodedLogActionTypeId,
            logAttributeTypeId: decodedLogAttributeTypeId
        )
    }

    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.

        aCoder.encodeRigid(mappingId, forKey: Constant.Key.mappingId.rawValue)
        aCoder.encodeRigid(logActionTypeId, forKey: Constant.Key.logActionTypeId.rawValue)
        aCoder.encodeRigid(logAttributeTypeId, forKey: Constant.Key.logAttributeTypeId.rawValue)
    }

    // MARK: - Properties

    private(set) var mappingId: Int
    private(set) var logActionTypeId: Int
    private(set) var logAttributeTypeId: Int

    // MARK: - Main

    init(
        mappingId: Int,
        logActionTypeId: Int,
        logAttributeTypeId: Int
    ) {
        self.mappingId = mappingId
        self.logActionTypeId = logActionTypeId
        self.logAttributeTypeId = logAttributeTypeId
        super.init()
    }

    convenience init?(fromBody: JSONResponseBody) {
        guard
            let mappingIdVal = fromBody[Constant.Key.mappingId.rawValue].decodeAsInt(),
            let logActionTypeIdVal = fromBody[Constant.Key.logActionTypeId.rawValue].decodeAsInt(),
            let logAttributeTypeIdVal = fromBody[Constant.Key.logAttributeTypeId.rawValue].decodeAsInt()
        else {
            return nil
        }

        self.init(
            mappingId: mappingIdVal,
            logActionTypeId: logActionTypeIdVal,
            logAttributeTypeId: logAttributeTypeIdVal
        )
    }
}
