//
//  NSCoderExtensionTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/13/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import XCTest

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

    func testDecodeOptionalStringDataDateNil() {
        let archiver = NSKeyedArchiver(requiringSecureCoding: false)
        let data = archiver.encodedData
        let unarchiver = try! NSKeyedUnarchiver(forReadingFrom: data)
        unarchiver.requiresSecureCoding = false
        XCTAssertNil(unarchiver.decodeOptionalString(forKey: "string"))
        XCTAssertNil(unarchiver.decodeOptionalData(forKey: "data"))
        XCTAssertNil(unarchiver.decodeOptionalObject(of: Date.self, forKey: "date"))
        unarchiver.finishDecoding()
    }

    func testDecodeOptionalStringDataDateValue() {
        let text = "hound"
        let binary = text.data(using: .utf8)!
        let timestamp = Date(timeIntervalSince1970: 123)
        let archiver = NSKeyedArchiver(requiringSecureCoding: false)
        archiver.encodeRigid(text, forKey: "string")
        archiver.encodeRigid(binary, forKey: "data")
        archiver.encodeRigid(timestamp, forKey: "date")
        let payload = archiver.encodedData
        let unarchiver = try! NSKeyedUnarchiver(forReadingFrom: payload)
        unarchiver.requiresSecureCoding = false
        XCTAssertEqual(unarchiver.decodeOptionalString(forKey: "string"), text)
        XCTAssertEqual(unarchiver.decodeOptionalData(forKey: "data"), binary)
        XCTAssertEqual(unarchiver.decodeOptionalObject(of: Date.self, forKey: "date"), timestamp)
        unarchiver.finishDecoding()
    }

    func testDecodeOptionalObject() {
        let obj = DummyObject(99)
        let archiver = NSKeyedArchiver(requiringSecureCoding: false)
        archiver.encodeRigid(obj, forKey: "good")
        archiver.encode("bad", forKey: "bad")
        let data = archiver.encodedData
        let unarchiver = try! NSKeyedUnarchiver(forReadingFrom: data)
        unarchiver.requiresSecureCoding = false
        XCTAssertEqual(unarchiver.decodeOptionalObject(of: DummyObject.self, forKey: "good")?.value, 99)
        XCTAssertNil(unarchiver.decodeOptionalObject(of: DummyObject.self, forKey: "bad"))
        unarchiver.finishDecoding()
    }

    func testEncodeRigidIfPresentSkipsNil() {
        let archiver = NSKeyedArchiver(requiringSecureCoding: false)
        let optionalInt: Int? = nil
        let optionalObject: DummyObject? = nil
        let optionalArray: [DummyObject]? = nil
        let optionalSet: Set<DummyObject>? = nil
        let optionalDict: [String: DummyObject]? = nil
        archiver.encodeRigidIfPresent(optionalInt, forKey: "int")
        archiver.encodeRigidIfPresent(optionalObject, forKey: "object")
        archiver.encodeRigidIfPresent(optionalArray, forKey: "array")
        archiver.encodeRigidIfPresent(optionalSet, forKey: "set")
        archiver.encodeRigidIfPresent(optionalDict, forKey: "dict")
        let data = archiver.encodedData
        let unarchiver = try! NSKeyedUnarchiver(forReadingFrom: data)
        unarchiver.requiresSecureCoding = false
        XCTAssertNil(unarchiver.decodeOptionalInteger(forKey: "int"))
        XCTAssertNil(unarchiver.decodeOptionalObject(of: DummyObject.self, forKey: "object"))
        XCTAssertNil(unarchiver.decodeOptionalArray(of: DummyObject.self, forKey: "array"))
        XCTAssertNil(unarchiver.decodeOptionalSet(of: DummyObject.self, forKey: "set"))
        XCTAssertNil(unarchiver.decodeOptionalDictionary(of: DummyObject.self, forKey: "dict"))
        unarchiver.finishDecoding()
    }

    func testEncodeRigidIfPresentEncodesValue() {
        let intVal = 11
        let objVal = DummyObject(22)
        let arrVal = [DummyObject(33), DummyObject(44)]
        let setVal: Set<DummyObject> = [DummyObject(55), DummyObject(66)]
        let dictVal = ["k": DummyObject(77)]
        let archiver = NSKeyedArchiver(requiringSecureCoding: false)
        archiver.encodeRigidIfPresent(intVal, forKey: "int")
        archiver.encodeRigidIfPresent(objVal, forKey: "object")
        archiver.encodeRigidIfPresent(arrVal, forKey: "array")
        archiver.encodeRigidIfPresent(setVal, forKey: "set")
        archiver.encodeRigidIfPresent(dictVal, forKey: "dict")
        let data = archiver.encodedData
        let unarchiver = try! NSKeyedUnarchiver(forReadingFrom: data)
        unarchiver.requiresSecureCoding = false
        XCTAssertEqual(unarchiver.decodeOptionalInteger(forKey: "int"), intVal)
        XCTAssertEqual(unarchiver.decodeOptionalObject(of: DummyObject.self, forKey: "object")?.value, objVal.value)
        XCTAssertEqual(unarchiver.decodeOptionalArray(of: DummyObject.self, forKey: "array")?.map { $0.value }, arrVal.map { $0.value })
        let decodedSet = unarchiver.decodeOptionalSet(of: DummyObject.self, forKey: "set")?.map { $0.value }.sorted()
        XCTAssertEqual(decodedSet, setVal.map { $0.value }.sorted())
        XCTAssertEqual(unarchiver.decodeOptionalDictionary(of: DummyObject.self, forKey: "dict")?["k"]?.value, dictVal["k"]?.value)
        unarchiver.finishDecoding()
    }

    func testEncodeRigidRawRepresentable() {
        // TODO this test doesnt work bc Sample doesnt conform to NSCoding
//        enum Sample: Int { case alpha = 1, beta = 2 }
//        let archiver = NSKeyedArchiver(requiringSecureCoding: false)
//        archiver.encodeRigid(Sample.alpha, forKey: "enum")
//        let data = archiver.encodedData
//        let unarchiver = try! NSKeyedUnarchiver(forReadingFrom: data)
//        unarchiver.requiresSecureCoding = false
//        XCTAssertEqual(unarchiver.decodeOptionalInteger(forKey: "enum"), Sample.alpha.rawValue)
//        unarchiver.finishDecoding()
    }

    func testDecodeOptionalStringDataBridging() {
        let nsString: NSString = "bridge"
        let nsData: NSData = "bridge".data(using: .utf8)! as NSData
        let archiver = NSKeyedArchiver(requiringSecureCoding: false)
        archiver.encode(nsString, forKey: "string")
        archiver.encode(nsData, forKey: "data")
        let data = archiver.encodedData
        let unarchiver = try! NSKeyedUnarchiver(forReadingFrom: data)
        unarchiver.requiresSecureCoding = false
        XCTAssertEqual(unarchiver.decodeOptionalString(forKey: "string"), nsString as String)
        XCTAssertEqual(unarchiver.decodeOptionalData(forKey: "data"), nsData as Data)
        unarchiver.finishDecoding()
    }

    func testDecodeOptionalArrayDictionaryBridging() {
        let obj1 = DummyObject(1)
        let obj2 = DummyObject(2)
        let anyArray: [Any] = [obj1, obj2]
        let anyDict: [String: Any] = ["one": obj1, "two": obj2]
        let archiver = NSKeyedArchiver(requiringSecureCoding: false)
        archiver.encode(anyArray, forKey: "array")
        archiver.encode(anyDict, forKey: "dict")
        let data = archiver.encodedData
        let unarchiver = try! NSKeyedUnarchiver(forReadingFrom: data)
        unarchiver.requiresSecureCoding = false
        let arr = unarchiver.decodeOptionalArray(of: DummyObject.self, forKey: "array")
        XCTAssertEqual(arr?.map { $0.value } ?? [], [1, 2])
        let dict = unarchiver.decodeOptionalDictionary(of: DummyObject.self, forKey: "dict")
        XCTAssertEqual(dict?["one"]?.value, 1)
        XCTAssertEqual(dict?["two"]?.value, 2)
        unarchiver.finishDecoding()
    }

    func testCollectionsEncodeDecode() {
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
