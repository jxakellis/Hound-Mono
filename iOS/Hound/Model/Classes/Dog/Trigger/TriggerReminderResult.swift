//
//  TriggerReminderResult.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

final class TriggerReminderResult: NSObject, NSCoding, NSCopying {
    // MARK: - NSCopying

    func copy(with _: NSZone? = nil) -> Any {
        let copy = TriggerReminderResult()
        // IMPORTANT: The setter method for properties may modify values. We want to clone exactly what is stored, so access stored properties directly.
        copy.reminderActionTypeId = reminderActionTypeId
        copy.reminderCustomActionName = reminderCustomActionName

        return copy
    }

    // MARK: - NSCoding

    required convenience init?(coder aDecoder: NSCoder) {
        guard let decodedReminderActionTypeId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.reminderActionTypeId.rawValue) else {
            return nil
        }
        let decodedCustomName = aDecoder.decodeOptionalString(forKey: Constant.Key.reminderCustomActionName.rawValue)
        self.init(reminderActionTypeId: decodedReminderActionTypeId, reminderCustomActionName: decodedCustomName)
    }

    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of errors will happen that results in a completely default dog being decoded.
        aCoder.encodeRigid(reminderActionTypeId, forKey: Constant.Key.reminderActionTypeId.rawValue)
        aCoder.encodeRigid(reminderCustomActionName, forKey: Constant.Key.reminderCustomActionName.rawValue)
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? TriggerReminderResult else {
            return false
        }
        if reminderActionTypeId != other.reminderActionTypeId { return false }
        if reminderCustomActionName != other.reminderCustomActionName { return false }
        return true
    }

    // MARK: - Properties

    private(set) var reminderActionTypeId: Int = Reminder.Default.reminderActionTypeId
    private(set) var reminderCustomActionName: String = "" {
        didSet {
            let sanitizedName = reminderCustomActionName
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .clamped(toLength: Constant.Length.Reminder.customActionName)
            guard sanitizedName != reminderCustomActionName else { return }
            reminderCustomActionName = sanitizedName
        }
    }

    var readableName: String {
        return ReminderActionType.find(reminderActionTypeId: reminderActionTypeId).convertToReadableName(customActionName: reminderCustomActionName, includeMatchingEmoji: true)
    }

    // MARK: - Main

    init(reminderActionTypeId: Int? = nil, reminderCustomActionName: String? = nil) {
        self.reminderActionTypeId = reminderActionTypeId ?? self.reminderActionTypeId
        let sanitizedCustomActionName = reminderCustomActionName?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .clamped(toLength: Constant.Length.Reminder.customActionName)
        self.reminderCustomActionName = sanitizedCustomActionName ?? self.reminderCustomActionName
        super.init()
    }

    convenience init(fromBody: JSONResponseBody, toOverride: TriggerReminderResult?) {
        let reminderActionTypeId = fromBody[Constant.Key.reminderActionTypeId.rawValue].decodeAsInt() ?? toOverride?.reminderActionTypeId
        let reminderCustomActionName = fromBody[Constant.Key.reminderCustomActionName.rawValue].decodeAsString() ?? toOverride?.reminderCustomActionName

        self.init(reminderActionTypeId: reminderActionTypeId, reminderCustomActionName: reminderCustomActionName)
    }

    // MARK: - Functions

    func createBody() -> JSONRequestBody {
        var body: JSONRequestBody = [:]
        body[Constant.Key.reminderActionTypeId.rawValue] = .int(reminderActionTypeId)
        body[Constant.Key.reminderCustomActionName.rawValue] = .string(reminderCustomActionName)
        return body
    }
}
