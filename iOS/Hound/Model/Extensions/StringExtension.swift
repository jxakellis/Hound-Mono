//
//  StringExtension.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/5/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

extension String {
    static func convert(hour: Int, minute: Int, displayTimeZone: TimeZone = UserConfiguration.timeZone) -> String {
        // Build a date with the hour/minute (date is arbitrary, e.g., Jan 1, 2000)
        var components = DateComponents()
        components.year = 2000
        components.month = 1
        components.day = 1
        components.hour = hour
        components.minute = minute
        // Create the date in the display TZ so formatting aligns regardless of device settings
        let calendar = Calendar.fromZone(displayTimeZone)
        guard let date = calendar.date(from: components) else {
            return "\(hour):\(String(format: "%02d", minute))"
        }

        return date.houndFormatted(.formatStyle(date: .omitted, time: .shortened), displayTimeZone: displayTimeZone)
    }

    /// Only works if the label it is being used on has a single line of text OR has its paragraphs predefined with \n (s).
    func bounding(font: UIFont, height: CGFloat? = nil, width: CGFloat? = nil) -> CGSize {
        let attributedString = NSAttributedString(string: self, attributes: [.font: font])

        let greatestFiniteMagnitudeBounding = attributedString.boundingRect(with:
            CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude), options: .usesLineFragmentOrigin, context: nil)
        let boundHeight = height ?? greatestFiniteMagnitudeBounding.height
        let boundWidth = width ?? greatestFiniteMagnitudeBounding.width

        return CGSize(width: boundWidth, height: boundHeight)
    }

    /// Takes an ISO8601 string from the Hound server then attempts to create a Date
    func formatISO8601IntoDate() -> Date? {
        // from client
        // 2023-04-06T21:03:15Z
        // from server
        // 2023-04-12T20:40:00.000Z
        let formatterWithMilliseconds = Foundation.ISO8601DateFormatter()
        formatterWithMilliseconds.formatOptions = [.withFractionalSeconds, .withDashSeparatorInDate, .withColonSeparatorInTime, .withFullDate, .withTime]

        let formatterWithoutMilliseconds = Foundation.ISO8601DateFormatter()
        formatterWithoutMilliseconds.formatOptions = [.withDashSeparatorInDate, .withColonSeparatorInTime, .withFullDate, .withTime]

        return formatterWithMilliseconds.date(from: self) ?? formatterWithoutMilliseconds.date(from: self)
    }

    /// Attempts to create a Date from a YYYY-MM-DD string without applying timezone conversion.
    func formatYYYYMMDDIntoDate(using calendar: Calendar = .houndUTC) -> Date? {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: self)
    }

    /// If string contains a , or a ",  replaces all occurances of double-quotes with a pair of double quotes then encloses field in double quotes
    func formatIntoCSV() -> String {
        var string = self

        // The string only needs to be modified if it contains double-quotes or commas
        guard string.contains("\"") || string.contains(",") else {
            return string
        }

        // Literal double-quote characters in a CSV are typically represented by a pair of double-quotes.
        string = string.replacingOccurrences(of: "\"", with: "\"\"")

        // To encode a field containing a comma or double-quotes, we must enclose the field in double quotes.
        string = "\"" + string + "\""

        return string
    }

    func csvEscaped(delimiter: Character = ",", quote: Character = "\"") -> String {
        var s = self

        // Double any embedded quotes
        if s.contains(quote) {
            let q = String(quote)
            s = s.replacingOccurrences(of: q, with: q + q)
        }

        // Decide whether quoting is required
        let needsQuotes =
            s.contains(delimiter) ||
            s.contains(quote) ||
            s.contains("\n") ||
            s.contains("\r") ||
            s.hasPrefix(" ") ||
            s.hasSuffix(" ")

        return needsQuotes ? "\(quote)\(s)\(quote)" : s
    }

    func hasText() -> Bool {
        return trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }

    /// Helper to replace all kinds of non-breaking/narrow spaces with regular spaces
    func normalizeSpaces() -> String {
        replacingOccurrences(of: "\u{202F}", with: " ").replacingOccurrences(of: "\u{00A0}", with: " ")
    }

    /// Returns the string truncated to `length` characters if it exceeds that length.
    func clamped(toLength length: Int) -> String {
        guard length >= 0 else { return self }
        guard count > length else { return self }
        return String(prefix(length))
    }
}
