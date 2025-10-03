//
//  LogActionType.swift
//  Hound
//
//  Created by Jonathan Xakellis on 06/01/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class LogActionType: NSObject, Comparable, NSCoding {
    private enum ColorConstant {
        static let fallbackLightHex = "#8E8E93"
        static let fallbackDarkHex = "#8E8E93"
        static let fallbackColor: UIColor = UIColor { traitCollection in
            let targetHex: String
            switch traitCollection.userInterfaceStyle {
            case .dark:
                targetHex = fallbackDarkHex
            default:
                targetHex = fallbackLightHex
            }
            return UIColor.houndColor(fromHexString: targetHex) ?? UIColor.systemGray2
        }

        enum InterfaceStyleDescription {
            static let light = "light"
            static let dark = "dark"
        }
    }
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

        let decodedLightModeColorHex = aDecoder.decodeOptionalString(forKey: Constant.Key.lightModeColorHex.rawValue)
        let decodedDarkModeColorHex = aDecoder.decodeOptionalString(forKey: Constant.Key.darkModeColorHex.rawValue)

        self.init(
            logActionTypeId: decodedLogActionTypeId,
            internalValue: decodedInternalValue,
            readableValue: decodedReadableValue,
            emoji: decodedEmoji,
            sortOrder: decodedSortOrder,
            allowsCustom: decodedAllowsCustom,
            supportsEndDate: decodedSupportsEndDate,
            lightModeColorHex: decodedLightModeColorHex ?? ColorConstant.fallbackLightHex,
            darkModeColorHex: decodedDarkModeColorHex ?? ColorConstant.fallbackDarkHex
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
        aCoder.encodeRigid(lightModeColorHex, forKey: Constant.Key.lightModeColorHex.rawValue)
        aCoder.encodeRigid(darkModeColorHex, forKey: Constant.Key.darkModeColorHex.rawValue)
    }

    // MARK: - Properties

    private(set) var logActionTypeId: Int
    private(set) var internalValue: String
    private(set) var readableValue: String
    private(set) var emoji: String
    private(set) var sortOrder: Int
    private(set) var allowsCustom: Bool
    private(set) var supportsEndDate: Bool
    private(set) var lightModeColorHex: String
    private(set) var darkModeColorHex: String

    var displayColor: UIColor {
        return cachedDisplayColor
    }

    private lazy var cachedDisplayColor: UIColor = {
        return UIColor.houndDynamicColor(
            lightHex: lightModeColorHex,
            darkHex: darkModeColorHex,
            fallback: ColorConstant.fallbackColor
        )
    }()

    var associatedReminderActionType: ReminderActionType? {
        return GlobalTypes.shared.associatedReminderActionType(logActionTypeId: logActionTypeId)
    }

    var associatedLogUnitTypes: [LogUnitType] {
        return GlobalTypes.shared.associatedLogUnitTypes(
            logActionTypeId: logActionTypeId,
            measurementSystem: UserConfiguration.measurementSystem
        )
    }

    var associatedLogAttributeTypes: [LogAttributeType] {
        return GlobalTypes.shared.associatedLogAttributeTypes(logActionTypeId: logActionTypeId)
    }

    // MARK: - Initialization

    init(
        logActionTypeId: Int,
        internalValue: String,
        readableValue: String,
        emoji: String,
        sortOrder: Int,
        allowsCustom: Bool,
        supportsEndDate: Bool,
        lightModeColorHex: String,
        darkModeColorHex: String
    ) {
        self.logActionTypeId = logActionTypeId
        self.internalValue = internalValue
        self.readableValue = readableValue
        self.emoji = emoji
        self.sortOrder = sortOrder
        self.allowsCustom = allowsCustom
        self.supportsEndDate = supportsEndDate
        self.lightModeColorHex = LogActionType.normalizedColorHex(
            rawHex: lightModeColorHex,
            fallback: ColorConstant.fallbackLightHex,
            logActionTypeId: logActionTypeId,
            interfaceStyleDescription: ColorConstant.InterfaceStyleDescription.light
        )
        self.darkModeColorHex = LogActionType.normalizedColorHex(
            rawHex: darkModeColorHex,
            fallback: ColorConstant.fallbackDarkHex,
            logActionTypeId: logActionTypeId,
            interfaceStyleDescription: ColorConstant.InterfaceStyleDescription.dark
        )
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

        let lightModeColorHexVal = fromBody[Constant.Key.lightModeColorHex.rawValue]?.decodeAsString()
        let darkModeColorHexVal = fromBody[Constant.Key.darkModeColorHex.rawValue]?.decodeAsString()

        self.init(
            logActionTypeId: idVal,
            internalValue: internalVal,
            readableValue: readableVal,
            emoji: emojiVal,
            sortOrder: sortOrderVal,
            allowsCustom: allowsCustomVal,
            supportsEndDate: supportsEndDateVal,
            lightModeColorHex: lightModeColorHexVal ?? ColorConstant.fallbackLightHex,
            darkModeColorHex: darkModeColorHexVal ?? ColorConstant.fallbackDarkHex
        )
    }

    // MARK: - Readable Conversion

    static func find(logActionTypeId: Int) -> LogActionType {
        return GlobalTypes.shared.findLogActionType(logActionTypeId: logActionTypeId)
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

private extension LogActionType {
    static func normalizedColorHex(
        rawHex: String?,
        fallback: String,
        logActionTypeId: Int,
        interfaceStyleDescription: String
    ) -> String {
        guard let rawHex else { return fallback }

        let trimmed = rawHex.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return fallback }

        guard let normalized = normalizedHexString(from: trimmed) else { return fallback }

        guard UIColor.houndColor(fromHexString: normalized) != nil else {
            HoundLogger.Storage.Global.types.warning(
                "LogActionType.normalizedColorHex: Invalid \(interfaceStyleDescription) color '\(trimmed)' for logActionTypeId \(logActionTypeId). Using fallback."
            )
            return fallback
        }

        return normalized
    }

    static func normalizedHexString(from rawHex: String) -> String? {
        var sanitized = rawHex
        if sanitized.hasPrefix("#") {
            sanitized.removeFirst()
        }

        let trimmed = sanitized.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return nil }

        return "#" + trimmed.uppercased()
    }
}
