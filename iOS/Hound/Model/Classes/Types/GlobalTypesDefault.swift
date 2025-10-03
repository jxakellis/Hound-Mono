//
//  GlobalTypesDefault.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/11/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

/**
 Update GlobalTypesDefault.swift (the iOS fallback) to be in sync with dump-types-developmentHound.sql (the server source).

 Task
 - Treat the SQL dump as the single source of truth for “global types.” Read both files, parse the SQL, and update the Swift fallback so it mirrors the SQL exactly.

 Transformations
 - The order that which entries appear in the INSERT INTO statement is the same order which they should the GlobalTypesDefault arrays
 — Convert SQL tinyint(1)/bit to Swift Bool when the existing Swift field is Bool; otherwise keep the existing Swift type.
 — Keep date/time values as they currently appear in Swift (e.g., String vs Date); if the Swift model uses Strings, format ISO-8601 if needed.
 — Preserve Unicode as-is (including emojis).
 — If SQL has a column that doesn’t exist in the Swift entity, leave a brief comment in all capitals on every line where that field would be (e.g., // NEW XXX (the column name) IGNORED).

 Code edit scope and style
 — Only modify the data returned by defaultGlobalTypes()
 — Preserve existing Swift formatting
 — Keep arrays/dictionaries ordered as they are in the INSERT INTO statement

 Notes
 — Never generate or alter SQL. Only reflect it in Swift.
 */

extension GlobalTypes {
    static func defaultGlobalTypes() -> GlobalTypes {
        let logActionTypes = [
            LogActionType(logActionTypeId: 1, internalValue: "feed", readableValue: "Feed", emoji: "🍗", sortOrder: 30, allowsCustom: false, supportsEndDate: false, lightModeColorHex: "#FF9500", darkModeColorHex: "#FF9F0A"),
            LogActionType(logActionTypeId: 2, internalValue: "water", readableValue: "Fresh Water", emoji: "🚰", sortOrder: 40, allowsCustom: false, supportsEndDate: false, lightModeColorHex: "#007AFF", darkModeColorHex: "#0A84FF"),
            LogActionType(logActionTypeId: 3, internalValue: "treat", readableValue: "Treat", emoji: "🦴", sortOrder: 45, allowsCustom: false, supportsEndDate: false, lightModeColorHex: "#FF2D55", darkModeColorHex: "#FF375F"),
            LogActionType(logActionTypeId: 4, internalValue: "pee", readableValue: "Pee", emoji: "💦", sortOrder: 5, allowsCustom: false, supportsEndDate: false, lightModeColorHex: "#5AC8FA", darkModeColorHex: "#64D2FF"),
            LogActionType(logActionTypeId: 5, internalValue: "poo", readableValue: "Poo", emoji: "💩", sortOrder: 10, allowsCustom: false, supportsEndDate: false, lightModeColorHex: "#A2845E", darkModeColorHex: "#AC8E68"),
            LogActionType(logActionTypeId: 6, internalValue: "both", readableValue: "Pee & Poo", emoji: "🧻", sortOrder: 15, allowsCustom: false, supportsEndDate: false, lightModeColorHex: "#AF52DE", darkModeColorHex: "#BF5AF2"),
            LogActionType(logActionTypeId: 7, internalValue: "neither", readableValue: "Didn't Go Potty", emoji: "🚫", sortOrder: 20, allowsCustom: false, supportsEndDate: false, lightModeColorHex: "#AEAEB2", darkModeColorHex: "#636366"),
            LogActionType(logActionTypeId: 8, internalValue: "accident", readableValue: "Accident", emoji: "🚨", sortOrder: 25, allowsCustom: false, supportsEndDate: false, lightModeColorHex: "#FF3B30", darkModeColorHex: "#FF453A"),
            LogActionType(logActionTypeId: 9, internalValue: "walk", readableValue: "Walk", emoji: "🦮", sortOrder: 55, allowsCustom: false, supportsEndDate: true, lightModeColorHex: "#34C759", darkModeColorHex: "#30D158"),
            LogActionType(logActionTypeId: 10, internalValue: "brush", readableValue: "Brush", emoji: "💈", sortOrder: 85, allowsCustom: false, supportsEndDate: false, lightModeColorHex: "#FFCC00", darkModeColorHex: "#FFD60A"),
            LogActionType(logActionTypeId: 11, internalValue: "bathe", readableValue: "Bathe", emoji: "🛁", sortOrder: 90, allowsCustom: false, supportsEndDate: false, lightModeColorHex: "#00C7BE", darkModeColorHex: "#66D4CF"),
            LogActionType(logActionTypeId: 12, internalValue: "medicine", readableValue: "Medicine", emoji: "💊", sortOrder: 60, allowsCustom: true, supportsEndDate: false, lightModeColorHex: "#5856D6", darkModeColorHex: "#5E5CE6"),
            LogActionType(logActionTypeId: 13, internalValue: "vaccine", readableValue: "Vaccine", emoji: "💉", sortOrder: 62, allowsCustom: true, supportsEndDate: true, lightModeColorHex: "#32ADE6", darkModeColorHex: "#40C8E0"),
            LogActionType(logActionTypeId: 14, internalValue: "weight", readableValue: "Weight", emoji: "⚖️", sortOrder: 95, allowsCustom: false, supportsEndDate: true, lightModeColorHex: "#ACB5FD", darkModeColorHex: "#5B67D4"),
            LogActionType(logActionTypeId: 15, internalValue: "wakeUp", readableValue: "Wake Up", emoji: "☀️", sortOrder: 75, allowsCustom: false, supportsEndDate: false, lightModeColorHex: "#FF9E80", darkModeColorHex: "#FF8A65"),
            LogActionType(logActionTypeId: 16, internalValue: "sleep", readableValue: "Sleep", emoji: "💤", sortOrder: 70, allowsCustom: false, supportsEndDate: true, lightModeColorHex: "#4A4E9A", darkModeColorHex: "#2D2F6C"),
            LogActionType(logActionTypeId: 17, internalValue: "crate", readableValue: "Crate", emoji: "🏡", sortOrder: 66, allowsCustom: false, supportsEndDate: true, lightModeColorHex: "#8D8B64", darkModeColorHex: "#6E6C48"),
            LogActionType(logActionTypeId: 18, internalValue: "trainingSession", readableValue: "Training Session", emoji: "🎓", sortOrder: 80, allowsCustom: true, supportsEndDate: true, lightModeColorHex: "#274690", darkModeColorHex: "#1B2A4A"),
            LogActionType(logActionTypeId: 19, internalValue: "doctor", readableValue: "Doctor Visit", emoji: "🩺", sortOrder: 64, allowsCustom: true, supportsEndDate: true, lightModeColorHex: "#E95A86", darkModeColorHex: "#C23A66"),
            LogActionType(logActionTypeId: 20, internalValue: "custom", readableValue: "Custom", emoji: "📝", sortOrder: 105, allowsCustom: true, supportsEndDate: true, lightModeColorHex: "#8E8E93", darkModeColorHex: "#8E8E93"),
            LogActionType(logActionTypeId: 22, internalValue: "temperature", readableValue: "Temperature", emoji: "🌡️", sortOrder: 100, allowsCustom: false, supportsEndDate: false, lightModeColorHex: "#FF6B6B", darkModeColorHex: "#E63946")
        ]
        let logUnitTypes = [
            LogUnitType(logUnitTypeId: 1, unitSymbol: "mg", readableValue: "milligram", isImperial: false, isMetric: true, isUnitMass: true, isUnitVolume: false, isUnitLength: false, isUnitTemperature: false, sortOrder: 1, supportsPlural: true),
            LogUnitType(logUnitTypeId: 2, unitSymbol: "g", readableValue: "gram", isImperial: false, isMetric: true, isUnitMass: true, isUnitVolume: false, isUnitLength: false, isUnitTemperature: false, sortOrder: 2, supportsPlural: true),
            LogUnitType(logUnitTypeId: 3, unitSymbol: "oz", readableValue: "ounce", isImperial: true, isMetric: false, isUnitMass: true, isUnitVolume: false, isUnitLength: false, isUnitTemperature: false, sortOrder: 3, supportsPlural: true),
            LogUnitType(logUnitTypeId: 4, unitSymbol: "lb", readableValue: "pound", isImperial: true, isMetric: false, isUnitMass: true, isUnitVolume: false, isUnitLength: false, isUnitTemperature: false, sortOrder: 4, supportsPlural: true),
            LogUnitType(logUnitTypeId: 5, unitSymbol: "kg", readableValue: "kilogram", isImperial: false, isMetric: true, isUnitMass: true, isUnitVolume: false, isUnitLength: false, isUnitTemperature: false, sortOrder: 5, supportsPlural: true),
            LogUnitType(logUnitTypeId: 6, unitSymbol: "mL", readableValue: "milliliter", isImperial: false, isMetric: true, isUnitMass: false, isUnitVolume: true, isUnitLength: false, isUnitTemperature: false, sortOrder: 6, supportsPlural: true),
            LogUnitType(logUnitTypeId: 7, unitSymbol: "tsp", readableValue: "teaspoon", isImperial: true, isMetric: false, isUnitMass: false, isUnitVolume: true, isUnitLength: false, isUnitTemperature: false, sortOrder: 7, supportsPlural: true),
            LogUnitType(logUnitTypeId: 8, unitSymbol: "tbsp", readableValue: "tablespoon", isImperial: true, isMetric: false, isUnitMass: false, isUnitVolume: true, isUnitLength: false, isUnitTemperature: false, sortOrder: 8, supportsPlural: true),
            LogUnitType(logUnitTypeId: 9, unitSymbol: "fl oz", readableValue: "fluid ounce", isImperial: true, isMetric: false, isUnitMass: false, isUnitVolume: true, isUnitLength: false, isUnitTemperature: false, sortOrder: 9, supportsPlural: true),
            LogUnitType(logUnitTypeId: 10, unitSymbol: "cup", readableValue: "cup", isImperial: true, isMetric: false, isUnitMass: false, isUnitVolume: true, isUnitLength: false, isUnitTemperature: false, sortOrder: 10, supportsPlural: true),
            LogUnitType(logUnitTypeId: 11, unitSymbol: "L", readableValue: "liter", isImperial: false, isMetric: true, isUnitMass: false, isUnitVolume: true, isUnitLength: false, isUnitTemperature: false, sortOrder: 11, supportsPlural: true),
            LogUnitType(logUnitTypeId: 12, unitSymbol: "km", readableValue: "kilometer", isImperial: false, isMetric: true, isUnitMass: false, isUnitVolume: false, isUnitLength: true, isUnitTemperature: false, sortOrder: 12, supportsPlural: true),
            LogUnitType(logUnitTypeId: 13, unitSymbol: "mi", readableValue: "mile", isImperial: true, isMetric: false, isUnitMass: false, isUnitVolume: false, isUnitLength: true, isUnitTemperature: false, sortOrder: 13, supportsPlural: true),
            LogUnitType(logUnitTypeId: 14, unitSymbol: "pill", readableValue: "pill", isImperial: true, isMetric: true, isUnitMass: false, isUnitVolume: false, isUnitLength: false, isUnitTemperature: false, sortOrder: 14, supportsPlural: true),
            LogUnitType(logUnitTypeId: 15, unitSymbol: "treat", readableValue: "treat", isImperial: true, isMetric: true, isUnitMass: false, isUnitVolume: false, isUnitLength: false, isUnitTemperature: false, sortOrder: 15, supportsPlural: true),
            LogUnitType(logUnitTypeId: 16, unitSymbol: "calorie", readableValue: "calorie", isImperial: true, isMetric: true, isUnitMass: false, isUnitVolume: false, isUnitLength: false, isUnitTemperature: false, sortOrder: 16, supportsPlural: true),
            LogUnitType(logUnitTypeId: 17, unitSymbol: "°F", readableValue: "°F", isImperial: true, isMetric: false, isUnitMass: false, isUnitVolume: false, isUnitLength: false, isUnitTemperature: true, sortOrder: 17, supportsPlural: false),
            LogUnitType(logUnitTypeId: 18, unitSymbol: "°C", readableValue: "°C", isImperial: false, isMetric: true, isUnitMass: false, isUnitVolume: false, isUnitLength: false, isUnitTemperature: true, sortOrder: 18, supportsPlural: false)
        ]
        let reminderActionTypes = [
            ReminderActionType(reminderActionTypeId: 1, internalValue: "feed", readableValue: "Feed", emoji: "🍗", sortOrder: 5, allowsCustom: false),
            ReminderActionType(reminderActionTypeId: 2, internalValue: "water", readableValue: "Fresh Water", emoji: "🚰", sortOrder: 10, allowsCustom: false),
            ReminderActionType(reminderActionTypeId: 3, internalValue: "potty", readableValue: "Potty", emoji: "🚽", sortOrder: 15, allowsCustom: false),
            ReminderActionType(reminderActionTypeId: 4, internalValue: "walk", readableValue: "Walk", emoji: "🦮", sortOrder: 20, allowsCustom: false),
            ReminderActionType(reminderActionTypeId: 5, internalValue: "brush", readableValue: "Brush", emoji: "💈", sortOrder: 25, allowsCustom: false),
            ReminderActionType(reminderActionTypeId: 6, internalValue: "bathe", readableValue: "Bathe", emoji: "🛁", sortOrder: 28, allowsCustom: false),
            ReminderActionType(reminderActionTypeId: 7, internalValue: "medicine", readableValue: "Medicine", emoji: "💊", sortOrder: 30, allowsCustom: true),
            ReminderActionType(reminderActionTypeId: 8, internalValue: "sleep", readableValue: "Sleep", emoji: "💤", sortOrder: 35, allowsCustom: false),
            ReminderActionType(reminderActionTypeId: 9, internalValue: "trainingSession", readableValue: "Training Session", emoji: "🎓", sortOrder: 40, allowsCustom: true),
            ReminderActionType(reminderActionTypeId: 10, internalValue: "doctor", readableValue: "Doctor Visit", emoji: "🩺", sortOrder: 45, allowsCustom: true),
            ReminderActionType(reminderActionTypeId: 11, internalValue: "custom", readableValue: "Custom", emoji: "📝", sortOrder: 50, allowsCustom: true)
        ]
        let mappingLogActionTypeLogUnitTypes = [
            MappingLogActionTypeLogUnitType(mappingId: 1, logActionTypeId: 1, logUnitTypeId: 2),
            MappingLogActionTypeLogUnitType(mappingId: 2, logActionTypeId: 1, logUnitTypeId: 3),
            MappingLogActionTypeLogUnitType(mappingId: 3, logActionTypeId: 1, logUnitTypeId: 4),
            MappingLogActionTypeLogUnitType(mappingId: 4, logActionTypeId: 1, logUnitTypeId: 5),
            MappingLogActionTypeLogUnitType(mappingId: 5, logActionTypeId: 1, logUnitTypeId: 10),
            MappingLogActionTypeLogUnitType(mappingId: 6, logActionTypeId: 1, logUnitTypeId: 16),
            MappingLogActionTypeLogUnitType(mappingId: 7, logActionTypeId: 2, logUnitTypeId: 6),
            MappingLogActionTypeLogUnitType(mappingId: 8, logActionTypeId: 2, logUnitTypeId: 9),
            MappingLogActionTypeLogUnitType(mappingId: 9, logActionTypeId: 2, logUnitTypeId: 10),
            MappingLogActionTypeLogUnitType(mappingId: 10, logActionTypeId: 2, logUnitTypeId: 11),
            MappingLogActionTypeLogUnitType(mappingId: 11, logActionTypeId: 3, logUnitTypeId: 15),
            MappingLogActionTypeLogUnitType(mappingId: 12, logActionTypeId: 3, logUnitTypeId: 16),
            MappingLogActionTypeLogUnitType(mappingId: 13, logActionTypeId: 9, logUnitTypeId: 12),
            MappingLogActionTypeLogUnitType(mappingId: 14, logActionTypeId: 9, logUnitTypeId: 13),
            MappingLogActionTypeLogUnitType(mappingId: 15, logActionTypeId: 12, logUnitTypeId: 1),
            MappingLogActionTypeLogUnitType(mappingId: 16, logActionTypeId: 12, logUnitTypeId: 6),
            MappingLogActionTypeLogUnitType(mappingId: 17, logActionTypeId: 12, logUnitTypeId: 7),
            MappingLogActionTypeLogUnitType(mappingId: 18, logActionTypeId: 12, logUnitTypeId: 8),
            MappingLogActionTypeLogUnitType(mappingId: 19, logActionTypeId: 12, logUnitTypeId: 14),
            MappingLogActionTypeLogUnitType(mappingId: 20, logActionTypeId: 14, logUnitTypeId: 2),
            MappingLogActionTypeLogUnitType(mappingId: 21, logActionTypeId: 14, logUnitTypeId: 3),
            MappingLogActionTypeLogUnitType(mappingId: 22, logActionTypeId: 14, logUnitTypeId: 4),
            MappingLogActionTypeLogUnitType(mappingId: 23, logActionTypeId: 14, logUnitTypeId: 5),
            MappingLogActionTypeLogUnitType(mappingId: 24, logActionTypeId: 20, logUnitTypeId: 1),
            MappingLogActionTypeLogUnitType(mappingId: 25, logActionTypeId: 20, logUnitTypeId: 2),
            MappingLogActionTypeLogUnitType(mappingId: 26, logActionTypeId: 20, logUnitTypeId: 3),
            MappingLogActionTypeLogUnitType(mappingId: 27, logActionTypeId: 20, logUnitTypeId: 4),
            MappingLogActionTypeLogUnitType(mappingId: 28, logActionTypeId: 20, logUnitTypeId: 5),
            MappingLogActionTypeLogUnitType(mappingId: 29, logActionTypeId: 20, logUnitTypeId: 6),
            MappingLogActionTypeLogUnitType(mappingId: 30, logActionTypeId: 20, logUnitTypeId: 7),
            MappingLogActionTypeLogUnitType(mappingId: 31, logActionTypeId: 20, logUnitTypeId: 8),
            MappingLogActionTypeLogUnitType(mappingId: 32, logActionTypeId: 20, logUnitTypeId: 9),
            MappingLogActionTypeLogUnitType(mappingId: 33, logActionTypeId: 20, logUnitTypeId: 10),
            MappingLogActionTypeLogUnitType(mappingId: 34, logActionTypeId: 20, logUnitTypeId: 11),
            MappingLogActionTypeLogUnitType(mappingId: 35, logActionTypeId: 20, logUnitTypeId: 12),
            MappingLogActionTypeLogUnitType(mappingId: 36, logActionTypeId: 20, logUnitTypeId: 13),
            MappingLogActionTypeLogUnitType(mappingId: 37, logActionTypeId: 20, logUnitTypeId: 14),
            MappingLogActionTypeLogUnitType(mappingId: 38, logActionTypeId: 20, logUnitTypeId: 15),
            MappingLogActionTypeLogUnitType(mappingId: 39, logActionTypeId: 20, logUnitTypeId: 16),
            MappingLogActionTypeLogUnitType(mappingId: 40, logActionTypeId: 20, logUnitTypeId: 17),
            MappingLogActionTypeLogUnitType(mappingId: 41, logActionTypeId: 20, logUnitTypeId: 18),
            MappingLogActionTypeLogUnitType(mappingId: 42, logActionTypeId: 22, logUnitTypeId: 17),
            MappingLogActionTypeLogUnitType(mappingId: 43, logActionTypeId: 22, logUnitTypeId: 18)
        ]
        let mappingLogActionTypeLogAttributeTypes = [
            MappingLogActionTypeLogAttributeType(mappingId: 1, logActionTypeId: 1, logAttributeTypeId: 2),
            MappingLogActionTypeLogAttributeType(mappingId: 2, logActionTypeId: 1, logAttributeTypeId: 6),
            MappingLogActionTypeLogAttributeType(mappingId: 13, logActionTypeId: 4, logAttributeTypeId: 9),
            MappingLogActionTypeLogAttributeType(mappingId: 3, logActionTypeId: 5, logAttributeTypeId: 1),
            MappingLogActionTypeLogAttributeType(mappingId: 4, logActionTypeId: 6, logAttributeTypeId: 1),
            MappingLogActionTypeLogAttributeType(mappingId: 14, logActionTypeId: 6, logAttributeTypeId: 9),
            MappingLogActionTypeLogAttributeType(mappingId: 12, logActionTypeId: 8, logAttributeTypeId: 8),
            MappingLogActionTypeLogAttributeType(mappingId: 5, logActionTypeId: 12, logAttributeTypeId: 5),
            MappingLogActionTypeLogAttributeType(mappingId: 6, logActionTypeId: 13, logAttributeTypeId: 4),
            MappingLogActionTypeLogAttributeType(mappingId: 7, logActionTypeId: 18, logAttributeTypeId: 3),
            MappingLogActionTypeLogAttributeType(mappingId: 8, logActionTypeId: 18, logAttributeTypeId: 7),
            MappingLogActionTypeLogAttributeType(mappingId: 9, logActionTypeId: 19, logAttributeTypeId: 4),
            MappingLogActionTypeLogAttributeType(mappingId: 10, logActionTypeId: 19, logAttributeTypeId: 5)
        ]
        let mappingLogActionTypeReminderActionTypes = [
            MappingLogActionTypeReminderActionType(mappingId: 1, logActionTypeId: 1, reminderActionTypeId: 1),
            MappingLogActionTypeReminderActionType(mappingId: 2, logActionTypeId: 2, reminderActionTypeId: 2),
            MappingLogActionTypeReminderActionType(mappingId: 6, logActionTypeId: 4, reminderActionTypeId: 3),
            MappingLogActionTypeReminderActionType(mappingId: 7, logActionTypeId: 5, reminderActionTypeId: 3),
            MappingLogActionTypeReminderActionType(mappingId: 4, logActionTypeId: 6, reminderActionTypeId: 3),
            MappingLogActionTypeReminderActionType(mappingId: 5, logActionTypeId: 7, reminderActionTypeId: 3),
            MappingLogActionTypeReminderActionType(mappingId: 3, logActionTypeId: 8, reminderActionTypeId: 3),
            MappingLogActionTypeReminderActionType(mappingId: 15, logActionTypeId: 9, reminderActionTypeId: 4),
            MappingLogActionTypeReminderActionType(mappingId: 9, logActionTypeId: 10, reminderActionTypeId: 5),
            MappingLogActionTypeReminderActionType(mappingId: 8, logActionTypeId: 11, reminderActionTypeId: 6),
            MappingLogActionTypeReminderActionType(mappingId: 12, logActionTypeId: 12, reminderActionTypeId: 7),
            MappingLogActionTypeReminderActionType(mappingId: 13, logActionTypeId: 16, reminderActionTypeId: 8),
            MappingLogActionTypeReminderActionType(mappingId: 14, logActionTypeId: 18, reminderActionTypeId: 9),
            MappingLogActionTypeReminderActionType(mappingId: 11, logActionTypeId: 19, reminderActionTypeId: 10),
            MappingLogActionTypeReminderActionType(mappingId: 10, logActionTypeId: 20, reminderActionTypeId: 11)
        ]
        let logAttributeOptionTypes = [
            LogAttributeOptionType(logAttributeOptionTypeId: 1, logAttributeTypeId: 1, internalValue: "watery", readableValue: "Watery", sortOrder: 10),
            LogAttributeOptionType(logAttributeOptionTypeId: 2, logAttributeTypeId: 1, internalValue: "loose", readableValue: "Loose", sortOrder: 20),
            LogAttributeOptionType(logAttributeOptionTypeId: 3, logAttributeTypeId: 1, internalValue: "normal", readableValue: "Normal", sortOrder: 30),
            LogAttributeOptionType(logAttributeOptionTypeId: 4, logAttributeTypeId: 1, internalValue: "firm", readableValue: "Firm", sortOrder: 40),
            LogAttributeOptionType(logAttributeOptionTypeId: 5, logAttributeTypeId: 1, internalValue: "hard", readableValue: "Hard/Constipated", sortOrder: 50),
            LogAttributeOptionType(logAttributeOptionTypeId: 6, logAttributeTypeId: 2, internalValue: "dry", readableValue: "Dry", sortOrder: 10),
            LogAttributeOptionType(logAttributeOptionTypeId: 7, logAttributeTypeId: 2, internalValue: "wet", readableValue: "Wet", sortOrder: 20),
            LogAttributeOptionType(logAttributeOptionTypeId: 8, logAttributeTypeId: 2, internalValue: "fresh", readableValue: "Fresh", sortOrder: 30),
            LogAttributeOptionType(logAttributeOptionTypeId: 9, logAttributeTypeId: 2, internalValue: "raw", readableValue: "Raw", sortOrder: 40),
            LogAttributeOptionType(logAttributeOptionTypeId: 10, logAttributeTypeId: 2, internalValue: "homeCooked", readableValue: "Home-cooked", sortOrder: 50),
            LogAttributeOptionType(logAttributeOptionTypeId: 11, logAttributeTypeId: 4, internalValue: "adenovirus", readableValue: "Adenovirus (CAV-2 / Hepatitis)", sortOrder: 10),
            LogAttributeOptionType(logAttributeOptionTypeId: 12, logAttributeTypeId: 4, internalValue: "bordetella", readableValue: "Bordetella (Kennel Cough)", sortOrder: 20),
            LogAttributeOptionType(logAttributeOptionTypeId: 13, logAttributeTypeId: 4, internalValue: "influenzaH3N2", readableValue: "Canine Influenza (H3N2)", sortOrder: 30),
            LogAttributeOptionType(logAttributeOptionTypeId: 14, logAttributeTypeId: 4, internalValue: "influenzaH3N8", readableValue: "Canine Influenza (H3N8)", sortOrder: 40),
            LogAttributeOptionType(logAttributeOptionTypeId: 15, logAttributeTypeId: 4, internalValue: "influenzaBivalent", readableValue: "Canine Influenza (H3N2/H3N8) - Bivalent", sortOrder: 50),
            LogAttributeOptionType(logAttributeOptionTypeId: 16, logAttributeTypeId: 4, internalValue: "dappCombo", readableValue: "DAPP (Distemper/Adenovirus/Parvo/Parainfluenza)", sortOrder: 60),
            LogAttributeOptionType(logAttributeOptionTypeId: 17, logAttributeTypeId: 4, internalValue: "dappLeptoCombo", readableValue: "DA2PP + Leptospirosis (5-in-1 / 6-in-1)", sortOrder: 70),
            LogAttributeOptionType(logAttributeOptionTypeId: 18, logAttributeTypeId: 4, internalValue: "distemper", readableValue: "Distemper (CDV)", sortOrder: 80),
            LogAttributeOptionType(logAttributeOptionTypeId: 19, logAttributeTypeId: 4, internalValue: "kennelCoughCombo", readableValue: "Kennel Cough combo (Bordetella + Parainfluenza ± CAV-2)", sortOrder: 90),
            LogAttributeOptionType(logAttributeOptionTypeId: 20, logAttributeTypeId: 4, internalValue: "leptospirosis", readableValue: "Leptospirosis", sortOrder: 100),
            LogAttributeOptionType(logAttributeOptionTypeId: 21, logAttributeTypeId: 4, internalValue: "lyme", readableValue: "Lyme (Borrelia)", sortOrder: 110),
            LogAttributeOptionType(logAttributeOptionTypeId: 22, logAttributeTypeId: 4, internalValue: "parainfluenza", readableValue: "Parainfluenza (CPiV)", sortOrder: 120),
            LogAttributeOptionType(logAttributeOptionTypeId: 23, logAttributeTypeId: 4, internalValue: "parvovirus", readableValue: "Parvovirus (CPV)", sortOrder: 130),
            LogAttributeOptionType(logAttributeOptionTypeId: 24, logAttributeTypeId: 4, internalValue: "rabies", readableValue: "Rabies", sortOrder: 140),
            LogAttributeOptionType(logAttributeOptionTypeId: 25, logAttributeTypeId: 4, internalValue: "rattlesnakeCrotalusAtrox", readableValue: "Rattlesnake (Crotalus atrox) toxoid", sortOrder: 150),
            LogAttributeOptionType(logAttributeOptionTypeId: 26, logAttributeTypeId: 5, internalValue: "afoxolaner", readableValue: "Afoxolaner (NexGard)", sortOrder: 10),
            LogAttributeOptionType(logAttributeOptionTypeId: 27, logAttributeTypeId: 5, internalValue: "amoxicillinClavulanate", readableValue: "Amoxicillin/Clavulanate (Clavamox)", sortOrder: 20),
            LogAttributeOptionType(logAttributeOptionTypeId: 28, logAttributeTypeId: 5, internalValue: "benazepril", readableValue: "Benazepril", sortOrder: 30),
            LogAttributeOptionType(logAttributeOptionTypeId: 29, logAttributeTypeId: 5, internalValue: "carprofen", readableValue: "Carprofen (Rimadyl)", sortOrder: 40),
            LogAttributeOptionType(logAttributeOptionTypeId: 30, logAttributeTypeId: 5, internalValue: "cefpodoxime", readableValue: "Cefpodoxime", sortOrder: 50),
            LogAttributeOptionType(logAttributeOptionTypeId: 31, logAttributeTypeId: 5, internalValue: "cephalexin", readableValue: "Cephalexin", sortOrder: 60),
            LogAttributeOptionType(logAttributeOptionTypeId: 32, logAttributeTypeId: 5, internalValue: "claro", readableValue: "Claro (ear)", sortOrder: 70),
            LogAttributeOptionType(logAttributeOptionTypeId: 33, logAttributeTypeId: 5, internalValue: "clindamycin", readableValue: "Clindamycin", sortOrder: 80),
            LogAttributeOptionType(logAttributeOptionTypeId: 34, logAttributeTypeId: 5, internalValue: "cyclosporineOphthalmic", readableValue: "Cyclosporine Ophthalmic (Optimmune)", sortOrder: 90),
            LogAttributeOptionType(logAttributeOptionTypeId: 35, logAttributeTypeId: 5, internalValue: "deracoxib", readableValue: "Deracoxib (Deramaxx)", sortOrder: 100),
            LogAttributeOptionType(logAttributeOptionTypeId: 36, logAttributeTypeId: 5, internalValue: "doxycycline", readableValue: "Doxycycline", sortOrder: 110),
            LogAttributeOptionType(logAttributeOptionTypeId: 37, logAttributeTypeId: 5, internalValue: "enalapril", readableValue: "Enalapril", sortOrder: 120),
            LogAttributeOptionType(logAttributeOptionTypeId: 38, logAttributeTypeId: 5, internalValue: "enrofloxacin", readableValue: "Enrofloxacin (Baytril)", sortOrder: 130),
            LogAttributeOptionType(logAttributeOptionTypeId: 39, logAttributeTypeId: 5, internalValue: "famotidine", readableValue: "Famotidine (Pepcid)", sortOrder: 140),
            LogAttributeOptionType(logAttributeOptionTypeId: 40, logAttributeTypeId: 5, internalValue: "fenbendazole", readableValue: "Fenbendazole", sortOrder: 150),
            LogAttributeOptionType(logAttributeOptionTypeId: 41, logAttributeTypeId: 5, internalValue: "firocoxib", readableValue: "Firocoxib (Previcox)", sortOrder: 160),
            LogAttributeOptionType(logAttributeOptionTypeId: 42, logAttributeTypeId: 5, internalValue: "fluralaner", readableValue: "Fluralaner (Bravecto)", sortOrder: 170),
            LogAttributeOptionType(logAttributeOptionTypeId: 43, logAttributeTypeId: 5, internalValue: "fluoxetine", readableValue: "Fluoxetine (Prozac)", sortOrder: 180),
            LogAttributeOptionType(logAttributeOptionTypeId: 44, logAttributeTypeId: 5, internalValue: "furosemide", readableValue: "Furosemide (Lasix)", sortOrder: 190),
            LogAttributeOptionType(logAttributeOptionTypeId: 45, logAttributeTypeId: 5, internalValue: "gabapentin", readableValue: "Gabapentin", sortOrder: 200),
            LogAttributeOptionType(logAttributeOptionTypeId: 46, logAttributeTypeId: 5, internalValue: "grapiprant", readableValue: "Grapiprant (Galliprant)", sortOrder: 210),
            LogAttributeOptionType(logAttributeOptionTypeId: 47, logAttributeTypeId: 5, internalValue: "insulinNPH", readableValue: "Insulin (NPH)", sortOrder: 220),
            LogAttributeOptionType(logAttributeOptionTypeId: 48, logAttributeTypeId: 5, internalValue: "insulinVetsulin", readableValue: "Insulin (Vetsulin/Lente)", sortOrder: 230),
            LogAttributeOptionType(logAttributeOptionTypeId: 49, logAttributeTypeId: 5, internalValue: "ivermectin", readableValue: "Ivermectin", sortOrder: 240),
            LogAttributeOptionType(logAttributeOptionTypeId: 50, logAttributeTypeId: 5, internalValue: "levetiracetam", readableValue: "Levetiracetam (Keppra)", sortOrder: 250),
            LogAttributeOptionType(logAttributeOptionTypeId: 51, logAttributeTypeId: 5, internalValue: "levothyroxine", readableValue: "Levothyroxine", sortOrder: 260),
            LogAttributeOptionType(logAttributeOptionTypeId: 52, logAttributeTypeId: 5, internalValue: "lokivetmab", readableValue: "Lokivetmab (Cytopoint)", sortOrder: 270),
            LogAttributeOptionType(logAttributeOptionTypeId: 53, logAttributeTypeId: 5, internalValue: "lotilaner", readableValue: "Lotilaner (Credelio)", sortOrder: 280),
            LogAttributeOptionType(logAttributeOptionTypeId: 54, logAttributeTypeId: 5, internalValue: "maropitant", readableValue: "Maropitant (Cerenia)", sortOrder: 290),
            LogAttributeOptionType(logAttributeOptionTypeId: 55, logAttributeTypeId: 5, internalValue: "meloxicam", readableValue: "Meloxicam (Metacam)", sortOrder: 300),
            LogAttributeOptionType(logAttributeOptionTypeId: 56, logAttributeTypeId: 5, internalValue: "metoclopramide", readableValue: "Metoclopramide", sortOrder: 310),
            LogAttributeOptionType(logAttributeOptionTypeId: 57, logAttributeTypeId: 5, internalValue: "metronidazole", readableValue: "Metronidazole", sortOrder: 320),
            LogAttributeOptionType(logAttributeOptionTypeId: 58, logAttributeTypeId: 5, internalValue: "milbemycinOxime", readableValue: "Milbemycin Oxime (Interceptor)", sortOrder: 330),
            LogAttributeOptionType(logAttributeOptionTypeId: 59, logAttributeTypeId: 5, internalValue: "mometamax", readableValue: "Mometamax (ear)", sortOrder: 340),
            LogAttributeOptionType(logAttributeOptionTypeId: 60, logAttributeTypeId: 5, internalValue: "moxidectin", readableValue: "Moxidectin", sortOrder: 350),
            LogAttributeOptionType(logAttributeOptionTypeId: 61, logAttributeTypeId: 5, internalValue: "oclacitinib", readableValue: "Oclacitinib (Apoquel)", sortOrder: 360),
            LogAttributeOptionType(logAttributeOptionTypeId: 62, logAttributeTypeId: 5, internalValue: "omeprazole", readableValue: "Omeprazole", sortOrder: 370),
            LogAttributeOptionType(logAttributeOptionTypeId: 63, logAttributeTypeId: 5, internalValue: "ondansetron", readableValue: "Ondansetron", sortOrder: 380),
            LogAttributeOptionType(logAttributeOptionTypeId: 64, logAttributeTypeId: 5, internalValue: "osurnia", readableValue: "Osurnia (ear)", sortOrder: 390),
            LogAttributeOptionType(logAttributeOptionTypeId: 65, logAttributeTypeId: 5, internalValue: "phenobarbital", readableValue: "Phenobarbital", sortOrder: 400),
            LogAttributeOptionType(logAttributeOptionTypeId: 66, logAttributeTypeId: 5, internalValue: "pimobendan", readableValue: "Pimobendan (Vetmedin)", sortOrder: 410),
            LogAttributeOptionType(logAttributeOptionTypeId: 67, logAttributeTypeId: 5, internalValue: "potassiumBromide", readableValue: "Potassium Bromide", sortOrder: 420),
            LogAttributeOptionType(logAttributeOptionTypeId: 68, logAttributeTypeId: 5, internalValue: "praziquantel", readableValue: "Praziquantel", sortOrder: 430),
            LogAttributeOptionType(logAttributeOptionTypeId: 69, logAttributeTypeId: 5, internalValue: "pyrantelPamoate", readableValue: "Pyrantel Pamoate", sortOrder: 440),
            LogAttributeOptionType(logAttributeOptionTypeId: 70, logAttributeTypeId: 5, internalValue: "sarolaner", readableValue: "Sarolaner (Simparica)", sortOrder: 450),
            LogAttributeOptionType(logAttributeOptionTypeId: 71, logAttributeTypeId: 5, internalValue: "selamectin", readableValue: "Selamectin (Revolution)", sortOrder: 460),
            LogAttributeOptionType(logAttributeOptionTypeId: 72, logAttributeTypeId: 5, internalValue: "spinosad", readableValue: "Spinosad (Comfortis)", sortOrder: 470),
            LogAttributeOptionType(logAttributeOptionTypeId: 73, logAttributeTypeId: 5, internalValue: "spironolactone", readableValue: "Spironolactone", sortOrder: 480),
            LogAttributeOptionType(logAttributeOptionTypeId: 74, logAttributeTypeId: 5, internalValue: "sucralfate", readableValue: "Sucralfate", sortOrder: 490),
            LogAttributeOptionType(logAttributeOptionTypeId: 75, logAttributeTypeId: 5, internalValue: "trazodone", readableValue: "Trazodone", sortOrder: 500),
            LogAttributeOptionType(logAttributeOptionTypeId: 76, logAttributeTypeId: 5, internalValue: "trimethoprimSulfamethoxazole", readableValue: "Trimethoprim-Sulfamethoxazole", sortOrder: 510),
            LogAttributeOptionType(logAttributeOptionTypeId: 77, logAttributeTypeId: 6, internalValue: "ateAll", readableValue: "Ate all", sortOrder: 10),
            LogAttributeOptionType(logAttributeOptionTypeId: 78, logAttributeTypeId: 6, internalValue: "ateMost", readableValue: "Ate most (~75%)", sortOrder: 20),
            LogAttributeOptionType(logAttributeOptionTypeId: 79, logAttributeTypeId: 6, internalValue: "ateSome", readableValue: "Ate some (25–50%)", sortOrder: 30),
            LogAttributeOptionType(logAttributeOptionTypeId: 80, logAttributeTypeId: 6, internalValue: "pickedAt", readableValue: "Picked at (<25%)", sortOrder: 40),
            LogAttributeOptionType(logAttributeOptionTypeId: 81, logAttributeTypeId: 6, internalValue: "refused", readableValue: "Didn't Eat", sortOrder: 50),
            LogAttributeOptionType(logAttributeOptionTypeId: 82, logAttributeTypeId: 7, internalValue: "great", readableValue: "Great", sortOrder: 10),
            LogAttributeOptionType(logAttributeOptionTypeId: 83, logAttributeTypeId: 7, internalValue: "good", readableValue: "Good", sortOrder: 20),
            LogAttributeOptionType(logAttributeOptionTypeId: 84, logAttributeTypeId: 7, internalValue: "someProgress", readableValue: "Some progress", sortOrder: 30),
            LogAttributeOptionType(logAttributeOptionTypeId: 85, logAttributeTypeId: 7, internalValue: "struggled", readableValue: "Struggled", sortOrder: 40),
            LogAttributeOptionType(logAttributeOptionTypeId: 86, logAttributeTypeId: 7, internalValue: "refused", readableValue: "Didn't Eat", sortOrder: 50),
            LogAttributeOptionType(logAttributeOptionTypeId: 87, logAttributeTypeId: 8, internalValue: "pee", readableValue: "Pee", sortOrder: 10),
            LogAttributeOptionType(logAttributeOptionTypeId: 88, logAttributeTypeId: 8, internalValue: "poo", readableValue: "Poo", sortOrder: 20),
            LogAttributeOptionType(logAttributeOptionTypeId: 89, logAttributeTypeId: 8, internalValue: "peeAndPoo", readableValue: "Pee & Poo", sortOrder: 30),
            LogAttributeOptionType(logAttributeOptionTypeId: 90, logAttributeTypeId: 8, internalValue: "vomit", readableValue: "Throw Up", sortOrder: 40),
            LogAttributeOptionType(logAttributeOptionTypeId: 91, logAttributeTypeId: 8, internalValue: "other", readableValue: "Other", sortOrder: 50),
            LogAttributeOptionType(logAttributeOptionTypeId: 92, logAttributeTypeId: 9, internalValue: "clear", readableValue: "Clear", sortOrder: 10),
            LogAttributeOptionType(logAttributeOptionTypeId: 93, logAttributeTypeId: 9, internalValue: "paleYellow", readableValue: "Pale Yellow", sortOrder: 20),
            LogAttributeOptionType(logAttributeOptionTypeId: 94, logAttributeTypeId: 9, internalValue: "darkYellow", readableValue: "Dark Yellow", sortOrder: 30),
            LogAttributeOptionType(logAttributeOptionTypeId: 95, logAttributeTypeId: 9, internalValue: "orange", readableValue: "Orange", sortOrder: 40),
            LogAttributeOptionType(logAttributeOptionTypeId: 96, logAttributeTypeId: 9, internalValue: "pinkRed", readableValue: "Pink or Red", sortOrder: 50),
            LogAttributeOptionType(logAttributeOptionTypeId: 97, logAttributeTypeId: 9, internalValue: "brown", readableValue: "Brown", sortOrder: 60),
            LogAttributeOptionType(logAttributeOptionTypeId: 98, logAttributeTypeId: 9, internalValue: "cloudy", readableValue: "Cloudy", sortOrder: 70)
        ]
        let logAttributeTypes = [
            LogAttributeType(logAttributeTypeId: 1, internalValue: "stoolQuality", readableValue: "Stool Quality", valueType: .option, sortOrder: 10),
            LogAttributeType(logAttributeTypeId: 2, internalValue: "foodType", readableValue: "Food Type", valueType: .option, sortOrder: 20),
            LogAttributeType(logAttributeTypeId: 3, internalValue: "trainingSkill", readableValue: "Training Skill", valueType: .text, sortOrder: 30),
            LogAttributeType(logAttributeTypeId: 4, internalValue: "vaccineType", readableValue: "Vaccine Type", valueType: .option, sortOrder: 40),
            LogAttributeType(logAttributeTypeId: 5, internalValue: "medicineName", readableValue: "Medicine Type", valueType: .option, sortOrder: 50),
            LogAttributeType(logAttributeTypeId: 6, internalValue: "appetiteAmount", readableValue: "Appetite", valueType: .option, sortOrder: 15),
            LogAttributeType(logAttributeTypeId: 7, internalValue: "trainingOutcome", readableValue: "Outcome", valueType: .option, sortOrder: 130),
            LogAttributeType(logAttributeTypeId: 8, internalValue: "accidentType", readableValue: "Type", valueType: .option, sortOrder: 12),
            LogAttributeType(logAttributeTypeId: 9, internalValue: "urine", readableValue: "Urine Color", valueType: .option, sortOrder: 14)
        ]
        let dogContactTypes = [
            DogContactType(contactTypeId: 1, internalValue: "insurance", readableValue: "Insurance", emoji: "🛡️", sortOrder: 10, policyNumberEnabled: true, addressEnabled: true, phoneEnabled: true, emailEnabled: true, websiteEnabled: true, notesEnabled: true),
            DogContactType(contactTypeId: 2, internalValue: "vet", readableValue: "Vet", emoji: "🩺", sortOrder: 5, policyNumberEnabled: false, addressEnabled: true, phoneEnabled: true, emailEnabled: true, websiteEnabled: true, notesEnabled: true),
            DogContactType(contactTypeId: 3, internalValue: "groomer", readableValue: "Groomer", emoji: "💈", sortOrder: 15, policyNumberEnabled: false, addressEnabled: true, phoneEnabled: true, emailEnabled: true, websiteEnabled: true, notesEnabled: true),
            DogContactType(contactTypeId: 4, internalValue: "sitter", readableValue: "Sitter", emoji: "🛋️", sortOrder: 20, policyNumberEnabled: false, addressEnabled: true, phoneEnabled: true, emailEnabled: true, websiteEnabled: false, notesEnabled: true),
            DogContactType(contactTypeId: 5, internalValue: "walker", readableValue: "Walker", emoji: "🦮", sortOrder: 25, policyNumberEnabled: false, addressEnabled: false, phoneEnabled: true, emailEnabled: true, websiteEnabled: false, notesEnabled: true),
            DogContactType(contactTypeId: 6, internalValue: "other", readableValue: "Other", emoji: "📁", sortOrder: 30, policyNumberEnabled: false, addressEnabled: true, phoneEnabled: true, emailEnabled: true, websiteEnabled: false, notesEnabled: true)
        ]
        return GlobalTypes(
            logActionTypes: logActionTypes,
            reminderActionTypes: reminderActionTypes,
            mappingLogActionTypeReminderActionTypes: mappingLogActionTypeReminderActionTypes,
            logUnitTypes: logUnitTypes,
            mappingLogActionTypeLogUnitTypes: mappingLogActionTypeLogUnitTypes,
            logAttributeTypes: logAttributeTypes,
            logAttributeOptionTypes: logAttributeOptionTypes,
            mappingLogActionTypeLogAttributeTypes: mappingLogActionTypeLogAttributeTypes,
            dogContactTypes: dogContactTypes
        )
    }
}
