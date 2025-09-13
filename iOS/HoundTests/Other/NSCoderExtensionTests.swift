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

    func testNilValueDoesNotCorruptStream() {
        let archiver = NSKeyedArchiver(requiringSecureCoding: false)
        archiver.encode(nil, forKey: "bad")
        archiver.encodeRigid(7, forKey: "good")
        let data = archiver.encodedData
        let unarchiver = try! NSKeyedUnarchiver(forReadingFrom: data)
        unarchiver.requiresSecureCoding = false
        XCTAssertNil(unarchiver.decodeOptionalInteger(forKey: "bad"))
        XCTAssertEqual(unarchiver.decodeOptionalInteger(forKey: "good"), 7)
        unarchiver.finishDecoding()
    }

    func testMismatchedTypeReturnsNil() {
        let archiver = NSKeyedArchiver(requiringSecureCoding: false)
        archiver.encode("hello", forKey: "int")
        archiver.encodeRigid(9, forKey: "other")
        let data = archiver.encodedData
        let unarchiver = try! NSKeyedUnarchiver(forReadingFrom: data)
        unarchiver.requiresSecureCoding = false
        XCTAssertNil(unarchiver.decodeOptionalInteger(forKey: "int"))
        XCTAssertEqual(unarchiver.decodeOptionalInteger(forKey: "other"), 9)
        unarchiver.finishDecoding()
    }

    func testCollectionsEncodeDecode() {
        @objc(HNDummyObject)
        final class DummyObject: NSObject, NSCoding {
            let value: Int

            init(_ v: Int) {
                self.value = v
                super.init()
            }

            required init?(coder aDecoder: NSCoder) {
                self.value = aDecoder.decodeOptionalInteger(forKey: "value") ?? -1
                super.init()
            }

            func encode(with aCoder: NSCoder) {
                aCoder.encodeRigid(value, forKey: "value")
            }
        }

        let obj1 = DummyObject(1)
        let obj2 = DummyObject(2)

        let archiver = NSKeyedArchiver(requiringSecureCoding: false)
        archiver.encodeRigid([obj1, obj2], forKey: "array")
        archiver.encodeRigid(Set([obj1, obj2]), forKey: "set")
        archiver.encodeRigid(["one": obj1, "two": obj2], forKey: "dict")
        let data = archiver.encodedData

        let unarchiver = try! NSKeyedUnarchiver(forReadingFrom: data)
        unarchiver.requiresSecureCoding = false

        let decodedArray = unarchiver.decodeOptionalArray(of: DummyObject.self, forKey: "array")
        XCTAssertEqual(decodedArray?.map { $0.value } ?? [], [1, 2])

        let decodedSet = unarchiver.decodeOptionalSet(of: DummyObject.self, forKey: "set")
        XCTAssertEqual(decodedSet?.map { $0.value }.sorted() ?? [], [1, 2])

        let decodedDict = unarchiver.decodeOptionalDictionary(of: DummyObject.self, forKey: "dict")
        XCTAssertEqual(decodedDict?["one"]?.value, 1)
        XCTAssertEqual(decodedDict?["two"]?.value, 2)

        unarchiver.finishDecoding()
    }
}
