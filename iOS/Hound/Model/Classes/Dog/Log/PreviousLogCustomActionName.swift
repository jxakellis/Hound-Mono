//
//  PreviousLogCustomActionName.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/6/24.
//  Copyright © 2024 Jonathan Xakellis. All rights reserved.
//

import Foundation

class PreviousLogCustomActionName: NSObject, NSSecureCoding {
    // MARK: - NSSecureCoding
    static var supportsSecureCoding: Bool { true }

    required convenience init?(coder aDecoder: NSCoder) {
        guard
            let decodedLogActionTypeId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.logActionTypeId.rawValue),
            let decodedLogCustomActionName = aDecoder.decodeOptionalString(forKey: Constant.Key.logCustomActionName.rawValue)
        else {
            return nil
        }
        self.init(logActionTypeId: decodedLogActionTypeId, logCustomActionName: decodedLogCustomActionName)
    }

    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.

        aCoder.encodeRigid(logActionTypeId, forKey: Constant.Key.logActionTypeId.rawValue)
        aCoder.encodeRigid(logCustomActionName, forKey: Constant.Key.logCustomActionName.rawValue)
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? PreviousLogCustomActionName else {
            return false
        }
        return other.logActionTypeId == logActionTypeId && other.logCustomActionName == logCustomActionName
    }

    // MARK: - Properties

    private(set) var logActionTypeId: Int
    private(set) var logCustomActionName: String

    static let maxStored = 3

    // MARK: - Main

    init(logActionTypeId: Int, logCustomActionName: String) {
        self.logActionTypeId = logActionTypeId
        self.logCustomActionName = logCustomActionName
        super.init()
    }
}
