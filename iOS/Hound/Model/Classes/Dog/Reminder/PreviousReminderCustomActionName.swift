//
//  PreviousReminderCustomActionName.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/6/24.
//  Copyright © 2024 Jonathan Xakellis. All rights reserved.
//

import Foundation

class PreviousReminderCustomActionName: NSObject, NSSecureCoding {
    // MARK: - NSSecureCoding
    static var supportsSecureCoding: Bool { true }

    required convenience init?(coder aDecoder: NSCoder) {
        guard
            let decodedReminderActionTypeId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.reminderActionTypeId.rawValue),
            let decodedReminderCustomActionName = aDecoder.decodeOptionalString(forKey: Constant.Key.reminderCustomActionName.rawValue)
        else {
            return nil
        }
        self.init(reminderActionTypeId: decodedReminderActionTypeId, reminderCustomActionName: decodedReminderCustomActionName)
    }

    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.

        aCoder.encodeRigid(reminderActionTypeId, forKey: Constant.Key.reminderActionTypeId.rawValue)
        aCoder.encodeRigid(reminderCustomActionName, forKey: Constant.Key.reminderCustomActionName.rawValue)
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? PreviousReminderCustomActionName else {
            return false
        }
        return other.reminderActionTypeId == reminderActionTypeId && other.reminderCustomActionName == reminderCustomActionName
    }

    // MARK: - Properties

    private(set) var reminderActionTypeId: Int
    private(set) var reminderCustomActionName: String

    static let maxStored = 3

    // MARK: - Main

    init(reminderActionTypeId: Int, reminderCustomActionName: String) {
        self.reminderActionTypeId = reminderActionTypeId
        self.reminderCustomActionName = reminderCustomActionName
        super.init()
    }
}
