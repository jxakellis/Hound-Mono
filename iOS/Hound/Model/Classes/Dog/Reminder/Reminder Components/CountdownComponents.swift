//
//  CountdownComponents.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/4/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

final class CountdownComponents: NSObject, NSCoding, NSCopying {
    enum Default {
        static let executionInterval: Double = 60 * 60 * 2
    }

    // MARK: - NSCopying

    func copy(with _: NSZone? = nil) -> Any {
        let copy = CountdownComponents()
        // IMPORTANT: The setter method for properties may modify values. We want to clone exactly what is stored, so access stored properties directly.
        copy.executionInterval = executionInterval
        return copy
    }

    // MARK: - NSCoding

    required convenience init?(coder aDecoder: NSCoder) {
        let executionInterval = aDecoder.decodeOptionalDouble(forKey: Constant.Key.countdownExecutionInterval.rawValue)
        self.init(executionInterval: executionInterval)
    }

    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.
        aCoder.encodeRigid(executionInterval, forKey: Constant.Key.countdownExecutionInterval.rawValue)
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? CountdownComponents else {
            return false
        }
        return executionInterval == other.executionInterval
    }

    // MARK: - Properties

    var readableTimeOfDay: String {
        return executionInterval.readable(capitalizeWords: true, abbreviationLevel: .long)
    }

    var readableRecurrance: String {
        return "Every \(readableTimeOfDay)"
    }

    /// Interval at which a countdown should be last for reminder
    var executionInterval: Double = Default.executionInterval

    // MARK: - Main

    override init() {
        super.init()
    }

    init(executionInterval: Double? = nil) {
        super.init()
        self.executionInterval = executionInterval ?? self.executionInterval
    }

    convenience init(fromBody: JSONResponseBody, toOverride: CountdownComponents?) {
        let countdownExecutionInterval: Double? = fromBody[Constant.Key.countdownExecutionInterval.rawValue]?.decodeAsDouble() ?? toOverride?.executionInterval

        self.init(executionInterval: countdownExecutionInterval)
    }

    // MARK: - Request

    func createBody() -> JSONRequestBody {
        var body: JSONRequestBody = [:]
        body[Constant.Key.countdownExecutionInterval.rawValue] = .double(executionInterval)
        return body
    }
}
