//
//  DateExtension.swift
//  Hound
//
//  Created by Jonathan Xakellis on 12/8/20.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

enum HoundDateFormat {
    case formatStyle(date: Date.FormatStyle.DateStyle, time: Date.FormatStyle.TimeStyle)
    case template(String)
    
    /// Returns a formatted string for the supplied date based on the style, in the given time zone.
    func string(from date: Date, displayTimeZone: TimeZone) -> String {
        let baseLocale = Locale.autoupdatingCurrent
        let localeIdentifier: String = {
            if UserConfiguration.is24HourTime {
                return baseLocale.identifier + "-u-hc-h23"
            }
            else {
                return baseLocale.identifier + "-u-hc-h12"
            }
        }()
        let locale = Locale(identifier: localeIdentifier)
        
        switch self {
        case let .formatStyle(dateStyle, timeStyle):
            var style = Date.FormatStyle(date: dateStyle, time: timeStyle, timeZone: displayTimeZone)
            style = style.locale(locale)
            return date.formatted(style)
        case let .template(template):
            let formatter = DateFormatter()
            formatter.locale = locale
            formatter.setLocalizedDateFormatFromTemplate(template)
            formatter.timeZone = displayTimeZone
            return formatter.string(from: date)
        }
    }
}

// KEEP THIS THE SAME AS THE BACKEND
// Accept small discrepancies when comparing dates to avoid false mismatches when the server / database truncates sub-second values.
private let DATE_EQUALITY_TOLERANCE: TimeInterval = 1.0

extension Date {
    func ISO8601FormatWithFractionalSeconds() -> String {
        ISO8601Format(Date.ISO8601FormatStyle(dateSeparator: .dash, dateTimeSeparator: .standard, timeSeparator: .colon, includingFractionalSeconds: true))
    }

    /// Formats the date into a YYYY-MM-DD string using the provided time zone.
    func ISO8601FormatDateOnly(timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .iso8601)
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: self)
    }
    
    func houndFormatted(_ format: HoundDateFormat, displayTimeZone: TimeZone) -> String {
        format.string(from: self, displayTimeZone: displayTimeZone)
    }
    
    /// Returns a rounded version of targetDate depending on roundingInterval, e.g. targetDate 18:41:51 -> rounded 18:42:00 for RI of 10 but for a RI of 5 rounded 18:41:50
    static func roundDate(targetDate: Date, roundingInterval: Double, roundingMethod: FloatingPointRoundingRule) -> Date {
        let rounded = Date(timeIntervalSinceReferenceDate: (targetDate.timeIntervalSinceReferenceDate / roundingInterval).rounded(roundingMethod) * roundingInterval)
        return rounded
    }
    
    /// Returns true if two dates are within a tolerance of each other.
    func isTolerantEqual(to other: Date, tolerance: TimeInterval = DATE_EQUALITY_TOLERANCE) -> Bool {
        return abs(timeIntervalSince(other)) <= tolerance
    }
    
    /// Compares two optional dates and returns true if they are both nil or
    /// if their non-nil values are within the supplied tolerance.
    static func areTolerantlyEqual(_ lhs: Date?, _ rhs: Date?, tolerance: TimeInterval = DATE_EQUALITY_TOLERANCE) -> Bool {
        switch (lhs, rhs) {
        case (nil, nil):
            return true
        case let (lhs?, rhs?):
            return lhs.isTolerantEqual(to: rhs, tolerance: tolerance)
        default:
            return false
        }
    }
}
