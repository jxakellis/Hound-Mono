//
//  TriggerLogReaction.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

final class TriggerLogReaction: NSObject, NSCoding, NSCopying, Comparable {
    // MARK: - NSCopying

    func copy(with _: NSZone? = nil) -> Any {
        let copy = TriggerLogReaction()
        // IMPORTANT: The setter method for properties may modify values. We want to clone exactly what is stored, so access stored properties directly.
        copy.logActionTypeId = logActionTypeId
        copy.logCustomActionName = logCustomActionName

        return copy
    }

    // MARK: - NSCoding

    required convenience init?(coder aDecoder: NSCoder) {
        guard let decodedLogActionTypeId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.logActionTypeId.rawValue) else {
            return nil
        }
        let decodedCustomName = aDecoder.decodeOptionalString(forKey: Constant.Key.logCustomActionName.rawValue)
        self.init(logActionTypeId: decodedLogActionTypeId, logCustomActionName: decodedCustomName)
    }

    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of errors will happen that results in a completely default dog being decoded.
        aCoder.encodeRigid(logActionTypeId, forKey: Constant.Key.logActionTypeId.rawValue)
        aCoder.encodeRigid(logCustomActionName, forKey: Constant.Key.logCustomActionName.rawValue)
    }
    
    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? TriggerLogReaction else {
            return false
        }
        if logActionTypeId != other.logActionTypeId { return false }
        if logCustomActionName != other.logCustomActionName { return false }
        return true
    }
    
    // MARK: - Comparable
    
    static func < (lhs: TriggerLogReaction, rhs: TriggerLogReaction) -> Bool {
        let lhsType = LogActionType.find(logActionTypeId: lhs.logActionTypeId)
        let rhsType = LogActionType.find(logActionTypeId: rhs.logActionTypeId)
        let lhsOrder = lhsType.sortOrder
        let rhsOrder = rhsType.sortOrder

        if lhsOrder != rhsOrder { return lhsOrder < rhsOrder }
        if lhs.logActionTypeId != rhs.logActionTypeId { return lhs.logActionTypeId < rhs.logActionTypeId }

        return lhs.logCustomActionName.localizedCaseInsensitiveCompare(rhs.logCustomActionName) == .orderedAscending
    }
    
    // MARK: - Properties

    private(set) var logActionTypeId: Int = Log.Default.logActionTypeId
    private(set) var logCustomActionName: String = "" {
        didSet {
            let sanitizedName = logCustomActionName
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .clamped(toLength: Constant.Length.Log.customActionName)
            guard sanitizedName != logCustomActionName else { return }
            logCustomActionName = sanitizedName
        }
    }

    // MARK: - Main

    init(logActionTypeId: Int? = nil, logCustomActionName: String? = nil) {
        self.logActionTypeId = logActionTypeId ?? self.logActionTypeId
        let sanitizedCustomActionName = logCustomActionName?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .clamped(toLength: Constant.Length.Log.customActionName)
        self.logCustomActionName = sanitizedCustomActionName ?? self.logCustomActionName
        super.init()
    }

    convenience init(fromBody: JSONResponseBody, toOverride: TriggerLogReaction?) {
        let logActionTypeId = fromBody[Constant.Key.logActionTypeId.rawValue].decodeAsInt() ?? toOverride?.logActionTypeId
        let logCustomActionName = fromBody[Constant.Key.logCustomActionName.rawValue].decodeAsString() ?? toOverride?.logCustomActionName

        self.init(logActionTypeId: logActionTypeId, logCustomActionName: logCustomActionName)
    }

    // MARK: - Functions

    func readableName(includeMatchingEmoji: Bool) -> String {
        return LogActionType.find(logActionTypeId: logActionTypeId).convertToReadableName(customActionName: logCustomActionName, includeMatchingEmoji: includeMatchingEmoji)
    }

    func createBody() -> JSONRequestBody {
        var body: JSONRequestBody = [:]
        body[Constant.Key.logActionTypeId.rawValue] = .int(logActionTypeId)
        body[Constant.Key.logCustomActionName.rawValue] = .string(logCustomActionName)
        return body
    }
}
