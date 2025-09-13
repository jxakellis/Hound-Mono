//
//  NSCoderExtensionTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/13/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import XCTest

final class NSCoderExtensionTests: XCTestCase {
    func testDecodeOptionalPrimitiveReturnsNilWhenNilEncoded() {
        let archiver = NSKeyedArchiver(requiringSecureCoding: false)
        let data = archiver.encodedData
        let unarchiver = try! NSKeyedUnarchiver(forReadingFrom: data)
        unarchiver.requiresSecureCoding = false
        XCTAssertNil(unarchiver.decodeOptionalInteger(forKey: "int"))
        XCTAssertNil(unarchiver.decodeOptionalBool(forKey: "bool"))
        XCTAssertNil(unarchiver.decodeOptionalDouble(forKey: "double"))
        XCTAssertNil(unarchiver.decodeOptionalFloat(forKey: "float"))
        unarchiver.finishDecoding()
    }

    func testDecodeOptionalPrimitiveReturnsValue() {
        let archiver = NSKeyedArchiver(requiringSecureCoding: false)
        archiver.encodeRigid(42, forKey: "int")
        archiver.encodeRigid(true, forKey: "bool")
        archiver.encodeRigid(3.14, forKey: "double")
        archiver.encodeRigid(Float(1.5), forKey: "float")
        let data = archiver.encodedData
        let unarchiver = try! NSKeyedUnarchiver(forReadingFrom: data)
        unarchiver.requiresSecureCoding = false
        XCTAssertEqual(unarchiver.decodeOptionalInteger(forKey: "int"), 42)
        XCTAssertEqual(unarchiver.decodeOptionalBool(forKey: "bool"), true)
        XCTAssertEqual(unarchiver.decodeOptionalDouble(forKey: "double") ?? -1.0, 3.14, accuracy: 0.0001)
        XCTAssertEqual(unarchiver.decodeOptionalFloat(forKey: "float")  ?? -1.0, 1.5, accuracy: 0.0001)
        unarchiver.finishDecoding()
    }
}
