//
//  OneTimeComponents.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/4/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

final class OneTimeComponents: NSObject, NSCoding, NSCopying {
    // MARK: - NSCopying

    func copy(with _: NSZone? = nil) -> Any {
        let copy = OneTimeComponents()
        // IMPORTANT: The setter method for properties may modify values. We want to clone exactly what is stored, so access stored properties directly.
        copy.oneTimeDate = oneTimeDate
        return copy
    }

    // MARK: - NSCoding

    required convenience init?(coder aDecoder: NSCoder) {
        let oneTimeDate = aDecoder.decodeOptionalObject(of: Date.self, forKey: Constant.Key.oneTimeDate.rawValue)

        self.init(oneTimeDate: oneTimeDate)
    }

    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.

        aCoder.encodeRigid(oneTimeDate, forKey: Constant.Key.oneTimeDate.rawValue)
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? OneTimeComponents else {
            return false
        }
        return Date.areTolerantlyEqual(oneTimeDate, other.oneTimeDate)
    }

    // MARK: - Properties

    func readableDayOfYear(displayTimeZone: TimeZone? = nil) -> String {
        let tz = displayTimeZone ?? UserConfiguration.timeZone
        let calendar = Calendar.fromZone(tz)
        let dateYear = calendar.component(.year, from: oneTimeDate)
        let currentYear = calendar.component(.year, from: Date())

        // January 25 OR January 25, 2023
        let template = dateYear == currentYear ? "MMMMd" : "MMMMdyyyy"
        return oneTimeDate.houndFormatted(.template(template), displayTimeZone: tz)
    }

    func readableTimeOfDay(displayTimeZone: TimeZone? = nil) -> String {
        let tz = displayTimeZone ?? UserConfiguration.timeZone
        // 7:53 AM
        return oneTimeDate.houndFormatted(.formatStyle(date: .omitted, time: .shortened), displayTimeZone: tz)
    }

    func readableRecurrance(displayTimeZone: TimeZone? = nil) -> String {
        return readableDayOfYear(displayTimeZone: displayTimeZone).appending(" at \(readableTimeOfDay(displayTimeZone: displayTimeZone))")
    }

    /// The Date that the alarm should fire
    var oneTimeDate: Date = .init()

    // MARK: - Main

    override init() {
        super.init()
    }

    convenience init(oneTimeDate: Date? = nil) {
        self.init()
        self.oneTimeDate = oneTimeDate ?? Date()
    }

    convenience init(fromBody: JSONResponseBody, toOverride: OneTimeComponents?) {
        let oneTimeDate: Date? = (fromBody[Constant.Key.oneTimeDate.rawValue].decodeAsString())?.formatISO8601IntoDate() ?? toOverride?.oneTimeDate

        self.init(oneTimeDate: oneTimeDate)
    }

    // MARK: - Request

    func createBody() -> JSONRequestBody {
        var body: JSONRequestBody = [:]
        body[Constant.Key.oneTimeDate.rawValue] = .string(oneTimeDate.ISO8601FormatWithFractionalSeconds())
        return body
    }
}
