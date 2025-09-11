//
//  SnoozeComponents.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/4/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

final class SnoozeComponents: NSObject, NSCoding, NSCopying {
    // MARK: - NSCopying

    func copy(with _: NSZone? = nil) -> Any {
        let copy = SnoozeComponents()
        // IMPORTANT: The setter method for properties may modify values. We want to clone exactly what is stored, so access stored properties directly.
        copy.executionInterval = executionInterval
        return copy
    }

    // MARK: - NSCoding

    required convenience init?(coder aDecoder: NSCoder) {
        let executionInterval = aDecoder.decodeOptionalDouble(forKey: Constant.Key.snoozeExecutionInterval.rawValue)

        self.init(executionInterval: executionInterval)
    }

    func encode(with aCoder: NSCoder) {
        // IMPORTANT ENCODING INFORMATION. DO NOT ENCODE NIL FOR PRIMATIVE TYPES. If encoding a data type which requires a decoding function other than decodeObject (e.g. decodeObject, decodeDouble...), the value that you encode CANNOT be nil. If nil is encoded, then one of these custom decoding functions trys to decode it, a cascade of erros will happen that results in a completely default dog being decoded.

        aCoder.encodeRigid(executionInterval, forKey: Constant.Key.snoozeExecutionInterval.rawValue)
    }

    override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? SnoozeComponents else {
            return false
        }
        return executionInterval == other.executionInterval
    }

    // MARK: - Properties

    /// <= 0.0 means snooze is disabled
    private(set) var executionInterval: Double = 0.0
    var isSnoozing: Bool {
        return executionInterval > 0.0
    }

    @discardableResult
    func changeExecutionInterval(_ newExecutionInterval: Double) -> Bool {
        guard newExecutionInterval >= 0.0 else {
            return false
        }

        executionInterval = newExecutionInterval
        return true
    }

    // MARK: - Main

    override init() {
        super.init()
    }

    convenience init(executionInterval: Double? = nil) {
        self.init()

        self.executionInterval = executionInterval ?? self.executionInterval
    }

    convenience init(fromBody: JSONResponseBody, toOverride: SnoozeComponents?) {
        let snoozeExecutionInterval: Double? = fromBody[Constant.Key.snoozeExecutionInterval.rawValue]?.decodeAsDouble() ?? toOverride?.executionInterval

        self.init(executionInterval: snoozeExecutionInterval)
    }

    // MARK: - Request

    func createBody() -> JSONRequestBody {
        var body: JSONRequestBody = [:]
        body[Constant.Key.snoozeExecutionInterval.rawValue] = .double(executionInterval)
        return body
    }
}
