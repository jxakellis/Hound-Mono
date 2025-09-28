//
//  DiskStorageManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/21/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import XCTest

private final class DiskStorageFileManagerMock: DiskStorageFileManaging {

    enum MockError: Swift.Error {
        case expected
    }

    enum ContentsOverride {
        case data(Data)
        case missing
    }

    private enum Constant {
        static let applicationSupportDirectoryName = "ApplicationSupport"
        static let cachesDirectoryName = "Caches"
        static let documentsDirectoryName = "Documents"
        static let sharedContainerDirectoryName = "SharedContainer"
        static let temporaryDirectoryName = "Temporary"
    }

    let rootURL: URL
    private let fileManager = FileManager()
    var urlResults: [FileManager.SearchPathDirectory: Result<URL, Swift.Error>] = [:]
    var unavailableSharedContainerIdentifiers: Set<String> = []
    var sharedContainerBaseURL: URL?
    var createDirectoryError: Swift.Error?
    var createDirectoryInvocationCounts: [URL: Int] = [:]
    var removeItemError: Swift.Error?
    var contentsOverride: [String: ContentsOverride] = [:]

    init(rootURL: URL) {
        self.rootURL = rootURL
    }

    var temporaryDirectoryURL: URL {
        let url = rootURL.appendingPathComponent(Constant.temporaryDirectoryName, isDirectory: true)
        try? fileManager.createDirectory(at: url, withIntermediateDirectories: true, attributes: nil)
        return url
    }

    func url(
        for directory: FileManager.SearchPathDirectory,
        in domainMask: FileManager.SearchPathDomainMask,
        appropriateFor url: URL?,
        create shouldCreate: Bool
    ) throws -> URL {
        if let result = urlResults[directory] {
            return try result.get()
        }

        let baseURL = resolvedBaseURL(for: directory)

        if shouldCreate {
            try fileManager.createDirectory(at: baseURL, withIntermediateDirectories: true, attributes: nil)
        }

        return baseURL
    }

    func containerURL(forSecurityApplicationGroupIdentifier identifier: String) -> URL? {
        guard unavailableSharedContainerIdentifiers.contains(identifier) == false else {
            return nil
        }

        let baseURL = sharedContainerBaseURL ?? rootURL.appendingPathComponent(Constant.sharedContainerDirectoryName, isDirectory: true)
        let containerURL = baseURL.appendingPathComponent(identifier, isDirectory: true)
        try? fileManager.createDirectory(at: containerURL, withIntermediateDirectories: true, attributes: nil)
        return containerURL
    }

    func createDirectory(
        at url: URL,
        withIntermediateDirectories createIntermediates: Bool,
        attributes: [FileAttributeKey: Any]?
    ) throws {
        if let createDirectoryError {
            throw createDirectoryError
        }
        let standardizedURL = url.standardizedFileURL
        createDirectoryInvocationCounts[standardizedURL, default: 0] += 1
        try fileManager.createDirectory(at: url, withIntermediateDirectories: createIntermediates, attributes: attributes)
    }

    func removeItem(at url: URL) throws {
        if let removeItemError {
            throw removeItemError
        }
        try fileManager.removeItem(at: url)
    }

    func contents(atPath path: String) -> Data? {
        if let override = contentsOverride[path] {
            switch override {
            case let .data(data):
                return data
            case .missing:
                return nil
            }
        }
        return fileManager.contents(atPath: path)
    }

    func fileExists(atPath path: String, isDirectory: UnsafeMutablePointer<ObjCBool>?) -> Bool {
        return fileManager.fileExists(atPath: path, isDirectory: isDirectory)
    }

    func resolvedBaseURL(for directory: FileManager.SearchPathDirectory) -> URL {
        return rootURL.appendingPathComponent(directoryName(for: directory), isDirectory: true)
    }

    private func directoryName(for directory: FileManager.SearchPathDirectory) -> String {
        switch directory {
        case .applicationSupportDirectory:
            return Constant.applicationSupportDirectoryName
        case .cachesDirectory:
            return Constant.cachesDirectoryName
        case .documentDirectory:
            return Constant.documentsDirectoryName
        default:
            return "Unhandled"
        }
    }
}

private final class DiskStorageUUIDProviderMock: DiskStorageUUIDProviding {

    var uuidStrings: [String]
    private let fallbackIdentifier: String

    init(uuidStrings: [String], fallbackIdentifier: String) {
        self.uuidStrings = uuidStrings
        self.fallbackIdentifier = fallbackIdentifier
    }

    func uuidString() -> String {
        guard uuidStrings.isEmpty == false else {
            return fallbackIdentifier
        }
        return uuidStrings.removeFirst()
    }
}

private struct DiskStorageManagerTestEnvironment {

    let rootURL: URL
    let fileManager: DiskStorageFileManagerMock
    let uuidProvider: DiskStorageUUIDProviderMock
    private let cleanupFileManager = FileManager()

    init(uuidStrings: [String] = DiskStorageManagerTests.TestConstant.uuidSequence) {
        rootURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        fileManager = DiskStorageFileManagerMock(rootURL: rootURL)
        uuidProvider = DiskStorageUUIDProviderMock(uuidStrings: uuidStrings, fallbackIdentifier: DiskStorageManagerTests.TestConstant.fallbackUUID)
        try? cleanupFileManager.createDirectory(at: rootURL, withIntermediateDirectories: true, attributes: nil)
    }

    func makeManager() -> DiskStorageManager {
        return DiskStorageManager(
            dependencies: DiskStorageManagerDependencies(
                fileManager: fileManager,
                uuidProvider: uuidProvider
            )
        )
    }

    func tearDown() {
        try? cleanupFileManager.removeItem(at: rootURL)
    }
}

final class DiskStorageManagerTests: XCTestCase {

    enum TestConstant {
        static let fallbackUUID = "fallback-uuid"
        static let uuidOne = "uuid-one"
        static let uuidTwo = "uuid-two"
        static let uuidThree = "uuid-three"
        static let uuidSequence = [uuidOne, uuidTwo, uuidThree]
        static let fileName = "hound-data.bin"
        static let subdirectoryOne = "Primary"
        static let subdirectoryTwo = "Secondary"
        static let invalidSubdirectory = "."
        static let invalidFileName = ""
        static let singleDotFileName = "."
        static let groupIdentifier = "group.hound.tests"
        static let dataString = "Hound Disk Storage"
        static let prefix = "prefix"
        static let invalidPrefix = "invalid/prefix"
        static let validExtension = "hound"
        static let extensionWithLeadingDot = ".hound"
        static let invalidExtension = "in/valid"
        static let fileNameSeparator = "_"
        static let storageBaseDirectory = "HoundStorage"
        static let dogManagerDirectory = "DogManager"
        static let dogManagerFileName = "dogManager.archive"
        static let dogIconManagerDirectory = "DogIconManager"
        static let dogIconManagerFileExtension = "png"
        static let invalidSubdirectoryWithPathSeparator = "Invalid/Component"
        static let parentDirectorySubdirectory = ".."
        static let invalidFileNameWithSeparator = "invalid/file"
        static let relativeFileName = ".."
        static let sharedContainerSubdirectory = "SharedSubdirectory"
        static let sharedContainerBaseDirectory = "SharedContainerBase"
        static let dogUUIDString = "00000000-0000-0000-0000-000000000321"
        static let dogUUID = UUID(uuidString: dogUUIDString)!
    }

    func testPersistStoresDataAtExpectedURL() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.applicationSupport(
            subdirectories: [TestConstant.subdirectoryOne, TestConstant.subdirectoryTwo],
            fileName: TestConstant.fileName
        )

        let persistedURL = try manager.persist(data: sampleData, to: location)
        let expectedURL = environment.fileManager
            .resolvedBaseURL(for: .applicationSupportDirectory)
            .appendingPathComponent(TestConstant.subdirectoryOne, isDirectory: true)
            .appendingPathComponent(TestConstant.subdirectoryTwo, isDirectory: true)
            .appendingPathComponent(TestConstant.fileName, isDirectory: false)

        XCTAssertEqual(persistedURL, expectedURL)
        let storedData = try Data(contentsOf: expectedURL)
        XCTAssertEqual(storedData, sampleData)
    }

    func testPersistCachesSuccessfulDirectoryCreation() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.applicationSupport(
            subdirectories: [TestConstant.subdirectoryOne],
            fileName: TestConstant.fileName
        )

        try manager.persist(data: sampleData, to: location)
        let updatedData = Data("Updated Hound Disk Storage".utf8)
        try manager.persist(data: updatedData, to: location)

        let directoryURL = try manager.url(for: location).deletingLastPathComponent().standardizedFileURL
        XCTAssertEqual(environment.fileManager.createDirectoryInvocationCounts[directoryURL], 1)
    }

    func testPersistRecreatesDirectoryAfterExternalRemoval() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.applicationSupport(
            subdirectories: [TestConstant.subdirectoryOne],
            fileName: TestConstant.fileName
        )

        let persistedURL = try manager.persist(data: sampleData, to: location)
        let directoryURL = persistedURL.deletingLastPathComponent().standardizedFileURL
        try environment.fileManager.removeItem(at: persistedURL)
        try environment.fileManager.removeItem(at: directoryURL)

        let restoredData = Data("Restored Hound Disk Storage".utf8)
        let restoredURL = try manager.persist(data: restoredData, to: location)
        let storedData = try Data(contentsOf: restoredURL)

        XCTAssertEqual(storedData, restoredData)
        XCTAssertEqual(environment.fileManager.createDirectoryInvocationCounts[directoryURL], 2)
    }

    func testRetrieveReturnsStoredData() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.applicationSupport(
            subdirectories: [TestConstant.subdirectoryOne],
            fileName: TestConstant.fileName
        )
        try manager.persist(data: sampleData, to: location)

        let retrievedData = try manager.retrieve(from: location)

        XCTAssertEqual(retrievedData, sampleData)
    }

    func testRetrieveThrowsWhenDataMissing() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.caches(
            subdirectories: [TestConstant.subdirectoryOne],
            fileName: TestConstant.fileName
        )

        XCTAssertThrowsError(try manager.retrieve(from: location)) { error in
            guard case let DiskStorageManager.StorageError.dataNotFound(url, _) = error else {
                return XCTFail("Unexpected error: \(error)")
            }
            let expectedURL = environment.fileManager
                .resolvedBaseURL(for: .cachesDirectory)
                .appendingPathComponent(TestConstant.subdirectoryOne, isDirectory: true)
                .appendingPathComponent(TestConstant.fileName, isDirectory: false)
            XCTAssertEqual(url, expectedURL)
        }
    }

    func testRetrieveThrowsWhenReadFails() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.caches(
            subdirectories: [TestConstant.subdirectoryOne],
            fileName: TestConstant.fileName
        )
        try manager.persist(data: sampleData, to: location)
        let fileURL = try manager.url(for: location)
        environment.fileManager.contentsOverride[fileURL.path] = .missing

        XCTAssertThrowsError(try manager.retrieve(from: location)) { error in
            guard case DiskStorageManager.StorageError.readFailed = error else {
                return XCTFail("Unexpected error: \(error)")
            }
        }
    }

    func testPersistThrowsWhenWriteFailsDueToExistingDirectory() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.documents(
            subdirectories: [TestConstant.subdirectoryOne],
            fileName: TestConstant.fileName
        )

        let baseURL = environment.fileManager.resolvedBaseURL(for: .documentDirectory)
        let directoryURL = baseURL.appendingPathComponent(TestConstant.subdirectoryOne, isDirectory: true)
        try environment.fileManager.createDirectory(
            at: directoryURL,
            withIntermediateDirectories: true,
            attributes: nil
        )
        let conflictingDirectoryURL = directoryURL.appendingPathComponent(TestConstant.fileName, isDirectory: true)
        try environment.fileManager.createDirectory(
            at: conflictingDirectoryURL,
            withIntermediateDirectories: true,
            attributes: nil
        )

        XCTAssertThrowsError(try manager.persist(data: sampleData, to: location)) { error in
            guard case DiskStorageManager.StorageError.writeFailed = error else {
                return XCTFail("Unexpected error: \(error)")
            }
        }
    }

    func testRemoveDeletesStoredData() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.documents(
            subdirectories: [TestConstant.subdirectoryOne],
            fileName: TestConstant.fileName
        )
        try manager.persist(data: sampleData, to: location)

        try manager.remove(at: location)

        let fileURL = try manager.url(for: location)
        XCTAssertFalse(environment.fileManager.fileExists(atPath: fileURL.path, isDirectory: nil))
    }

    func testRemoveThrowsWhenDataMissing() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.documents(
            subdirectories: [TestConstant.subdirectoryOne],
            fileName: TestConstant.fileName
        )

        XCTAssertThrowsError(try manager.remove(at: location)) { error in
            guard case DiskStorageManager.StorageError.dataNotFound = error else {
                return XCTFail("Unexpected error: \(error)")
            }
        }
    }

    func testRemovePropagatesFileManagerError() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.documents(
            subdirectories: [TestConstant.subdirectoryOne],
            fileName: TestConstant.fileName
        )
        try manager.persist(data: sampleData, to: location)
        environment.fileManager.removeItemError = DiskStorageFileManagerMock.MockError.expected

        XCTAssertThrowsError(try manager.remove(at: location)) { error in
            guard case DiskStorageManager.StorageError.removeFailed = error else {
                return XCTFail("Unexpected error: \(error)")
            }
        }
    }

    func testFileExistsReflectsStoredState() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.documents(
            subdirectories: [TestConstant.subdirectoryOne],
            fileName: TestConstant.fileName
        )

        XCTAssertFalse(try manager.fileExists(at: location))

        try manager.persist(data: sampleData, to: location)
        XCTAssertTrue(try manager.fileExists(at: location))

        try manager.remove(at: location)
        XCTAssertFalse(try manager.fileExists(at: location))
    }

    func testUrlForLocationRemovesEmptySubdirectories() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.applicationSupport(
            subdirectories: [TestConstant.subdirectoryOne, "", TestConstant.subdirectoryTwo],
            fileName: TestConstant.fileName
        )

        let url = try manager.url(for: location)
        let expectedURL = environment.fileManager
            .resolvedBaseURL(for: .applicationSupportDirectory)
            .appendingPathComponent(TestConstant.subdirectoryOne, isDirectory: true)
            .appendingPathComponent(TestConstant.subdirectoryTwo, isDirectory: true)
            .appendingPathComponent(TestConstant.fileName, isDirectory: false)

        XCTAssertEqual(url, expectedURL)
    }

    func testUrlForLocationThrowsOnInvalidSubdirectory() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.applicationSupport(
            subdirectories: [TestConstant.invalidSubdirectory],
            fileName: TestConstant.fileName
        )

        XCTAssertThrowsError(try manager.url(for: location)) { error in
            guard case let DiskStorageManager.StorageError.invalidPathComponent(component, _, _) = error else {
                return XCTFail("Unexpected error: \(error)")
            }
            XCTAssertEqual(component, TestConstant.invalidSubdirectory)
        }
    }

    func testUrlForLocationThrowsOnSubdirectoryContainingPathSeparator() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.documents(
            subdirectories: [TestConstant.invalidSubdirectoryWithPathSeparator],
            fileName: TestConstant.fileName
        )

        XCTAssertThrowsError(try manager.url(for: location)) { error in
            guard case let DiskStorageManager.StorageError.invalidPathComponent(component, _, _) = error else {
                return XCTFail("Unexpected error: \(error)")
            }
            XCTAssertEqual(component, TestConstant.invalidSubdirectoryWithPathSeparator)
        }
    }

    func testUrlForLocationThrowsOnParentDirectorySubdirectory() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.documents(
            subdirectories: [TestConstant.parentDirectorySubdirectory],
            fileName: TestConstant.fileName
        )

        XCTAssertThrowsError(try manager.url(for: location)) { error in
            guard case let DiskStorageManager.StorageError.invalidPathComponent(component, _, _) = error else {
                return XCTFail("Unexpected error: \(error)")
            }
            XCTAssertEqual(component, TestConstant.parentDirectorySubdirectory)
        }
    }

    func testPersistThrowsForInvalidFileName() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.temporary(
            subdirectories: [],
            fileName: TestConstant.invalidFileName
        )

        XCTAssertThrowsError(try manager.persist(data: sampleData, to: location)) { error in
            guard case let DiskStorageManager.StorageError.invalidFileName(fileName, _, _) = error else {
                return XCTFail("Unexpected error: \(error)")
            }
            XCTAssertEqual(fileName, TestConstant.invalidFileName)
        }
    }

    func testUrlForLocationThrowsWhenFileNameContainsPathSeparator() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.caches(
            subdirectories: [],
            fileName: TestConstant.invalidFileNameWithSeparator
        )

        XCTAssertThrowsError(try manager.url(for: location)) { error in
            guard case let DiskStorageManager.StorageError.invalidFileName(fileName, _, _) = error else {
                return XCTFail("Unexpected error: \(error)")
            }
            XCTAssertEqual(fileName, TestConstant.invalidFileNameWithSeparator)
        }
    }

    func testUrlForLocationThrowsWhenFileNameIsRelativeDirectory() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.caches(
            subdirectories: [],
            fileName: TestConstant.relativeFileName
        )

        XCTAssertThrowsError(try manager.url(for: location)) { error in
            guard case let DiskStorageManager.StorageError.invalidFileName(fileName, _, _) = error else {
                return XCTFail("Unexpected error: \(error)")
            }
            XCTAssertEqual(fileName, TestConstant.relativeFileName)
        }
    }

    func testUrlForLocationThrowsWhenFileNameIsSingleDot() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.caches(
            subdirectories: [],
            fileName: TestConstant.singleDotFileName
        )

        XCTAssertThrowsError(try manager.url(for: location)) { error in
            guard case let DiskStorageManager.StorageError.invalidFileName(fileName, _, _) = error else {
                return XCTFail("Unexpected error: \(error)")
            }
            XCTAssertEqual(fileName, TestConstant.singleDotFileName)
        }
    }

    func testCreateUniqueLocationUsesUUIDPrefixAndExtension() throws {
        let environment = DiskStorageManagerTestEnvironment(uuidStrings: [TestConstant.uuidOne])
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()

        let location = manager.createUniqueLocation(
            in: .caches(subdirectories: [TestConstant.subdirectoryOne]),
            prefix: TestConstant.prefix,
            fileExtension: TestConstant.extensionWithLeadingDot
        )
        let url = try manager.url(for: location)
        let expectedFileName = [
            TestConstant.prefix,
            TestConstant.uuidOne
        ].joined(separator: TestConstant.fileNameSeparator) + "." + TestConstant.validExtension

        XCTAssertEqual(url.lastPathComponent, expectedFileName)
    }

    func testCreateUniqueLocationOmitsInvalidPrefixAndExtension() throws {
        let environment = DiskStorageManagerTestEnvironment(uuidStrings: [TestConstant.uuidTwo])
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()

        let location = manager.createUniqueLocation(
            in: .documents(subdirectories: []),
            prefix: TestConstant.invalidPrefix,
            fileExtension: TestConstant.invalidExtension
        )
        let url = try manager.url(for: location)

        XCTAssertEqual(url.lastPathComponent, TestConstant.uuidTwo)
    }

    func testCreateUniqueLocationUsesFallbackIdentifierWhenUUIDsUnavailable() throws {
        let environment = DiskStorageManagerTestEnvironment(uuidStrings: [])
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()

        let location = manager.createUniqueLocation(
            in: .temporary(subdirectories: []),
            prefix: nil,
            fileExtension: nil
        )
        let url = try manager.url(for: location)

        XCTAssertEqual(url.lastPathComponent, TestConstant.fallbackUUID)
    }

    func testCreateUniqueLocationConsumesSequentialUUIDs() throws {
        let environment = DiskStorageManagerTestEnvironment(uuidStrings: [TestConstant.uuidOne, TestConstant.uuidTwo])
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()

        let firstLocation = manager.createUniqueLocation(
            in: .caches(subdirectories: []),
            prefix: nil,
            fileExtension: nil
        )
        let secondLocation = manager.createUniqueLocation(
            in: .caches(subdirectories: []),
            prefix: nil,
            fileExtension: nil
        )

        let firstURL = try manager.url(for: firstLocation)
        let secondURL = try manager.url(for: secondLocation)

        XCTAssertEqual(firstURL.lastPathComponent, TestConstant.uuidOne)
        XCTAssertEqual(secondURL.lastPathComponent, TestConstant.uuidTwo)
        XCTAssertNotEqual(firstURL, secondURL)
    }

    func testUrlForStoredDogManagerItemMatchesExpectedPath() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()

        let url = try manager.url(for: .dogManager)
        let expectedURL = environment.fileManager
            .resolvedBaseURL(for: .applicationSupportDirectory)
            .appendingPathComponent(TestConstant.storageBaseDirectory, isDirectory: true)
            .appendingPathComponent(TestConstant.dogManagerDirectory, isDirectory: true)
            .appendingPathComponent(TestConstant.dogManagerFileName, isDirectory: false)

        XCTAssertEqual(url, expectedURL)
    }

    func testPersistAndRetrieveStoredDogManagerItemRoundTripsData() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()

        try manager.persist(.dogManager, data: sampleData)
        let retrieved = try manager.retrieve(.dogManager)

        XCTAssertEqual(retrieved, sampleData)
    }

    func testUrlForStoredDogIconItemMatchesExpectedPath() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()

        let url = try manager.url(for: .dogIconManager(dogUUID: TestConstant.dogUUID))
        let expectedURL = environment.fileManager
            .resolvedBaseURL(for: .applicationSupportDirectory)
            .appendingPathComponent(TestConstant.storageBaseDirectory, isDirectory: true)
            .appendingPathComponent(TestConstant.dogIconManagerDirectory, isDirectory: true)
            .appendingPathComponent("\(TestConstant.dogUUIDString).\(TestConstant.dogIconManagerFileExtension)", isDirectory: false)

        XCTAssertEqual(url, expectedURL)
    }

    func testRemoveStoredDogManagerItemDeletesData() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()

        try manager.persist(.dogManager, data: sampleData)
        XCTAssertTrue(try manager.fileExists(.dogManager))

        try manager.remove(.dogManager)

        XCTAssertFalse(try manager.fileExists(.dogManager))
    }

    func testUrlForSharedContainerUnavailableThrows() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        environment.fileManager.unavailableSharedContainerIdentifiers.insert(TestConstant.groupIdentifier)
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.sharedContainer(
            groupIdentifier: TestConstant.groupIdentifier,
            subdirectories: [],
            fileName: TestConstant.fileName
        )

        XCTAssertThrowsError(try manager.url(for: location)) { error in
            guard case DiskStorageManager.StorageError.urlUnavailable = error else {
                return XCTFail("Unexpected error: \(error)")
            }
        }
    }

    func testUrlForSharedContainerLocationMatchesExpectedPath() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        environment.fileManager.sharedContainerBaseURL = environment.rootURL
            .appendingPathComponent(TestConstant.sharedContainerBaseDirectory, isDirectory: true)
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.sharedContainer(
            groupIdentifier: TestConstant.groupIdentifier,
            subdirectories: [TestConstant.sharedContainerSubdirectory],
            fileName: TestConstant.fileName
        )

        let url = try manager.url(for: location)
        let expectedURL = environment.fileManager.sharedContainerBaseURL!
            .appendingPathComponent(TestConstant.groupIdentifier, isDirectory: true)
            .appendingPathComponent(TestConstant.sharedContainerSubdirectory, isDirectory: true)
            .appendingPathComponent(TestConstant.fileName, isDirectory: false)

        XCTAssertEqual(url, expectedURL)
    }

    func testUrlForTemporaryLocationUsesTemporaryDirectory() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.temporary(
            subdirectories: [TestConstant.subdirectoryOne],
            fileName: TestConstant.fileName
        )

        let url = try manager.url(for: location)
        let expectedURL = environment.fileManager.temporaryDirectoryURL
            .appendingPathComponent(TestConstant.subdirectoryOne, isDirectory: true)
            .appendingPathComponent(TestConstant.fileName, isDirectory: false)

        XCTAssertEqual(url, expectedURL)
    }

    func testPersistPropagatesDirectoryCreationFailure() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        environment.fileManager.createDirectoryError = DiskStorageFileManagerMock.MockError.expected
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.applicationSupport(
            subdirectories: [TestConstant.subdirectoryOne],
            fileName: TestConstant.fileName
        )

        XCTAssertThrowsError(try manager.persist(data: sampleData, to: location)) { error in
            guard case DiskStorageManager.StorageError.directoryCreationFailed = error else {
                return XCTFail("Unexpected error: \(error)")
            }
        }
    }

    func testUrlUnavailableErrorPropagatesFromFileManager() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        environment.fileManager.urlResults[.applicationSupportDirectory] = .failure(DiskStorageFileManagerMock.MockError.expected)
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.applicationSupport(
            subdirectories: [TestConstant.subdirectoryOne],
            fileName: TestConstant.fileName
        )

        XCTAssertThrowsError(try manager.url(for: location)) { error in
            guard case DiskStorageManager.StorageError.urlUnavailable = error else {
                return XCTFail("Unexpected error: \(error)")
            }
        }
    }

    func testFileExistsPropagatesUrlUnavailableError() throws {
        let environment = DiskStorageManagerTestEnvironment()
        addTeardownBlock { environment.tearDown() }
        environment.fileManager.urlResults[.applicationSupportDirectory] = .failure(DiskStorageFileManagerMock.MockError.expected)
        let manager = environment.makeManager()
        let location = DiskStorageManager.Location.applicationSupport(
            subdirectories: [TestConstant.subdirectoryOne],
            fileName: TestConstant.fileName
        )

        XCTAssertThrowsError(try manager.fileExists(at: location)) { error in
            guard case DiskStorageManager.StorageError.urlUnavailable = error else {
                return XCTFail("Unexpected error: \(error)")
            }
        }
    }

    private var sampleData: Data {
        return Data(TestConstant.dataString.utf8)
    }
}
