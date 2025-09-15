//
//  LogActionType.swift
//  Hound
//
//  Created by Jonathan Xakellis on 06/01/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class LogActionType: NSObject, Comparable, NSCoding {
    // MARK: - Comparable

    static func < (lhs: LogActionType, rhs: LogActionType) -> Bool {
        if lhs.sortOrder != rhs.sortOrder {
            return lhs.sortOrder < rhs.sortOrder
        }
        return lhs.logActionTypeId < rhs.logActionTypeId
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? LogActionType else {
            return false
        }
        return other.logActionTypeId == logActionTypeId
    }

    // MARK: - NSCoding

    required convenience init?(coder aDecoder: NSCoder) {
        guard
            let decodedLogActionTypeId = aDecoder.decodeOptionalInteger(forKey: Constant.Key.logActionTypeId.rawValue),
            let decodedInternalValue = aDecoder.decodeOptionalString(forKey: Constant.Key.internalValue.rawValue),
            let decodedReadableValue = aDecoder.decodeOptionalString(forKey: Constant.Key.readableValue.rawValue),
            let decodedEmoji = aDecoder.decodeOptionalString(forKey: Constant.Key.emoji.rawValue),
            let decodedSortOrder = aDecoder.decodeOptionalInteger(forKey: Constant.Key.sortOrder.rawValue),
            let decodedAllowsCustom = aDecoder.decodeOptionalBool(forKey: Constant.Key.allowsCustom.rawValue),
            let decodedSupportsEndDate = aDecoder.decodeOptionalBool(forKey: Constant.Key.supportsEndDate.rawValue)
        else {
            return nil
        }

        self.init(
            logActionTypeId: decodedLogActionTypeId,
            internalValue: decodedInternalValue,
            readableValue: decodedReadableValue,
            emoji: decodedEmoji,
            sortOrder: decodedSortOrder,
            allowsCustom: decodedAllowsCustom,
            supportsEndDate: decodedSupportsEndDate
        )
    }

    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.

        aCoder.encodeRigid(logActionTypeId, forKey: Constant.Key.logActionTypeId.rawValue)
        aCoder.encodeRigid(internalValue, forKey: Constant.Key.internalValue.rawValue)
        aCoder.encodeRigid(readableValue, forKey: Constant.Key.readableValue.rawValue)
        aCoder.encodeRigid(emoji, forKey: Constant.Key.emoji.rawValue)
        aCoder.encodeRigid(sortOrder, forKey: Constant.Key.sortOrder.rawValue)
        aCoder.encodeRigid(allowsCustom, forKey: Constant.Key.allowsCustom.rawValue)
        aCoder.encodeRigid(supportsEndDate, forKey: Constant.Key.supportsEndDate.rawValue)
    }

    // MARK: - Properties

    private(set) var logActionTypeId: Int
    private(set) var internalValue: String
    private(set) var readableValue: String
    private(set) var emoji: String
    private(set) var sortOrder: Int
    private(set) var allowsCustom: Bool
    private(set) var supportsEndDate: Bool

    var associatedReminderActionType: ReminderActionType? {
        let matchingMappings = GlobalTypes.shared.mappingLogActionTypeReminderActionTypes.filter {
            $0.logActionTypeId == self.logActionTypeId
        }

        let reminderIds = matchingMappings.map { $0.reminderActionTypeId }

        let reminderActionTypes = GlobalTypes.shared.reminderActionTypes.filter {
            reminderIds.contains($0.reminderActionTypeId)
        }

        // should only be 1 reverse mapping
        // not all log actions have an associated reminder action type

        return reminderActionTypes.first
    }

    var associatedLogUnitTypes: [LogUnitType] {
        let matchingMappings = GlobalTypes.shared.mappingLogActionTypeLogUnitTypes.filter {
            $0.logActionTypeId == self.logActionTypeId
        }

        let unitIds = matchingMappings.map { $0.logUnitTypeId }

        var logUnitTypes = GlobalTypes.shared.logUnitTypes.filter {
            unitIds.contains($0.logUnitTypeId)
        }

        logUnitTypes = logUnitTypes.filter { logUnitType in
            switch UserConfiguration.measurementSystem {
            case .imperial:
                return logUnitType.isImperial
            case .metric:
                return logUnitType.isMetric
            case .both:
                return logUnitType.isMetric || logUnitType.isImperial
            }
        }

        return logUnitTypes.sorted()
    }

    var associatedLogAttributeTypes: [LogAttributeType] {
        let matchingMappings = GlobalTypes.shared.mappingLogActionTypeLogAttributeTypes.filter {
            $0.logActionTypeId == self.logActionTypeId
        }

        let attributeIds = matchingMappings.map { $0.logAttributeTypeId }

        let logAttributeTypes = GlobalTypes.shared.logAttributeTypes.filter {
            attributeIds.contains($0.logAttributeTypeId)
        }

        return logAttributeTypes.sorted()
    }

    // MARK: - Initialization

    init(
        logActionTypeId: Int,
        internalValue: String,
        readableValue: String,
        emoji: String,
        sortOrder: Int,
        allowsCustom: Bool,
        supportsEndDate: Bool
    ) {
        self.logActionTypeId = logActionTypeId
        self.internalValue = internalValue
        self.readableValue = readableValue
        self.emoji = emoji
        self.sortOrder = sortOrder
        self.allowsCustom = allowsCustom
        self.supportsEndDate = supportsEndDate
        super.init()
    }

    convenience init?(fromBody: JSONResponseBody) {
        guard
            let idVal = fromBody[Constant.Key.logActionTypeId.rawValue].decodeAsInt(),
            let internalVal = fromBody[Constant.Key.internalValue.rawValue].decodeAsString(),
            let readableVal = fromBody[Constant.Key.readableValue.rawValue].decodeAsString(),
            let emojiVal = fromBody[Constant.Key.emoji.rawValue].decodeAsString(),
            let sortOrderVal = fromBody[Constant.Key.sortOrder.rawValue].decodeAsInt(),
            let allowsCustomVal = fromBody[Constant.Key.allowsCustom.rawValue]?.decodeAsBool(),
            let supportsEndDateVal = fromBody[Constant.Key.supportsEndDate.rawValue]?.decodeAsBool()
        else {
            return nil
        }

        self.init(
            logActionTypeId: idVal,
            internalValue: internalVal,
            readableValue: readableVal,
            emoji: emojiVal,
            sortOrder: sortOrderVal,
            allowsCustom: allowsCustomVal,
            supportsEndDate: supportsEndDateVal
        )
    }

    // MARK: - Readable Conversion

    // TODO for all .find(xxx) methods on all of our different Type files, we should build a caching layer so we don't have to do a linear search every time. this can just be a basic map/dict. i think the caching should live inside GlobalTypes probably? we could also possibly move this find method to globaltypes as well. we should centralize and improve this logic too.
    static func find(logActionTypeId: Int) -> LogActionType {
        guard let found = GlobalTypes.shared.logActionTypes.first(where: { $0.logActionTypeId == logActionTypeId }) else {
            HoundLogger.general.error("LogActionType.find: No LogActionType found for id \(logActionTypeId). Returning default LogActionType.")
            return GlobalTypes.shared.logActionTypes[0]
        }
        return found
    }

    func convertToReadableName(
        customActionName: String?,
        includeMatchingEmoji: Bool = false
    ) -> String {
        var result = ""

        if allowsCustom, let name = customActionName?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty {
            result += name
        }
        else {
            result += readableValue
        }

        if includeMatchingEmoji {
            result += " " + emoji
        }

        return result
    }
}
