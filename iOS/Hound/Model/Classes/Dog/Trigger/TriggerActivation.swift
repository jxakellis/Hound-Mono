//
//  TriggerActivation.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/8/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

final class TriggerActivation: NSObject, NSCoding, NSCopying, Comparable {
    // MARK: - NSCopying

    func copy(with _: NSZone? = nil) -> Any {
        let copy = TriggerActivation()
        // IMPORTANT: The setter method for properties may modify values. We want to clone exactly what is stored, so access stored properties directly.
        copy.activationDate = activationDate

        return copy
    }

    // MARK: - NSCoding

    required convenience init?(coder aDecoder: NSCoder) {
        let activationDate = aDecoder.decodeOptionalObject(of: Date.self, forKey: Constant.Key.activationDate.rawValue)
        self.init(activationDate: activationDate)
    }

    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of errors will happen that results in a completely default dog being decoded.
        aCoder.encodeRigid(activationDate, forKey: Constant.Key.activationDate.rawValue)
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? TriggerActivation else {
            return false
        }
        return Date.areTolerantlyEqual(other.activationDate, activationDate)
    }
    
    // MARK: - Comparable
    
    static func < (lhs: TriggerActivation, rhs: TriggerActivation) -> Bool {
        return lhs.activationDate < rhs.activationDate
    }

    // MARK: - Properties

    private(set) var activationDate: Date

    // MARK: - Main

    init(activationDate: Date? = nil) {
        self.activationDate = activationDate ?? Date()
        super.init()
    }

    convenience init(fromBody: JSONResponseBody, toOverride: TriggerActivation?) {
        let activationDate = (fromBody[Constant.Key.activationDate.rawValue].decodeAsString())?.formatISO8601IntoDate() ?? toOverride?.activationDate

        self.init(activationDate: activationDate)
    }

    // MARK: - Functions

    func createBody() -> JSONRequestBody {
        var body: JSONRequestBody = [:]
        body[Constant.Key.activationDate.rawValue] = .string(activationDate.ISO8601FormatWithFractionalSeconds())
        return body
    }
}
