//
//  DogIconManagerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/15/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import UIKit
import XCTest

private final class DogIconDiskStorageStub: DogIconDiskStorageManaging {

    enum StubError: Error {
        case persistFailed
        case retrieveFailed
        case removeFailed
    }

    private enum Constant {
        static let directoryPath = "/stub"
    }

    private(set) var persistRequests: [UUID] = []
    private(set) var retrieveRequests: [UUID] = []
    private(set) var removeRequests: [UUID] = []
    private(set) var fileExistsRequests: [UUID] = []

    var storedIcons: [UUID: Data] = [:]
    var persistError: Error?
    var retrieveError: Error?
    var removeError: Error?
    var fileExistsOverrides: [UUID: Bool] = [:]

    @discardableResult
    func persist(_ item: DiskStorageManager.StoredItem, data: Data) throws -> URL {
        let uuid = dogUUID(from: item)
        persistRequests.append(uuid)
        if let persistError {
            throw persistError
        }
        storedIcons[uuid] = data
        return makeURL(for: uuid)
    }

    func retrieve(_ item: DiskStorageManager.StoredItem) throws -> Data {
        let uuid = dogUUID(from: item)
        retrieveRequests.append(uuid)
        if let retrieveError {
            throw retrieveError
        }
        if let data = storedIcons[uuid] {
            return data
        }
        throw DiskStorageManager.StorageError.dataNotFound(
            url: makeURL(for: uuid),
            underlyingError: nil
        )
    }

    func remove(_ item: DiskStorageManager.StoredItem) throws {
        let uuid = dogUUID(from: item)
        removeRequests.append(uuid)
        if let removeError {
            throw removeError
        }
        guard storedIcons.removeValue(forKey: uuid) != nil else {
            throw DiskStorageManager.StorageError.dataNotFound(
                url: makeURL(for: uuid),
                underlyingError: nil
            )
        }
    }

    func fileExists(_ item: DiskStorageManager.StoredItem) throws -> Bool {
        let uuid = dogUUID(from: item)
        fileExistsRequests.append(uuid)
        if let override = fileExistsOverrides[uuid] {
            return override
        }
        return storedIcons[uuid] != nil
    }

    private func dogUUID(from item: DiskStorageManager.StoredItem) -> UUID {
        guard case let .dogIconManager(dogUUID) = item else {
            fatalError("Unsupported stored item: \(item)")
        }
        return dogUUID
    }

    private func makeURL(for uuid: UUID) -> URL {
        return URL(fileURLWithPath: "\(Constant.directoryPath)/\(uuid.uuidString)")
    }
}

private final class DogIconLegacyStorageStub: DogIconLegacyStoring {

    private enum Constant {
        static let fileScheme = "file"
    }

    var documentDirectory: URL?
    var directoryContentsResult: Result<[URL], Error> = .success([])
    var fileContents: [URL: Data] = [:]

    private(set) var removeCalls: [URL] = []
    var removeError: Error?

    func documentDirectoryURL() -> URL? {
        return documentDirectory
    }

    func contentsOfDirectory(at url: URL) throws -> [URL] {
        switch directoryContentsResult {
        case let .success(contents):
            return contents
        case let .failure(error):
            throw error
        }
    }

    func contents(atPath path: String) -> Data? {
        let pathURL: URL
        if let url = URL(string: path), url.scheme == Constant.fileScheme {
            pathURL = url
        }
        else {
            pathURL = URL(fileURLWithPath: path)
        }
        return fileContents[pathURL]
    }

    func removeItem(at url: URL) throws {
        if let removeError {
            throw removeError
        }
        removeCalls.append(url)
        fileContents[url] = nil
    }
}

private final class DogIconCacheStub: DogIconCaching {
    var cached: [UUID: UIImage] = [:]
    private(set) var storeCalls: [(UUID, UIImage)] = []
    private(set) var removeCalls: [UUID] = []
    
    func cachedIcon(dogUUID: UUID) -> UIImage? {
        cached[dogUUID]
    }
    
    func cache(icon: UIImage, dogUUID: UUID) {
        cached[dogUUID] = icon
        storeCalls.append((dogUUID, icon))
    }
    
    func removeIcon(dogUUID: UUID) {
        cached.removeValue(forKey: dogUUID)
        removeCalls.append(dogUUID)
    }
}

final class DogIconManagerTests: XCTestCase {
    
    private enum TestConstant {
        static let testImageSize = CGSize(width: 6.0, height: 6.0)
        static let scaledIconPointSize: CGFloat = 300.0
        static let legacyDirectoryURL = URL(fileURLWithPath: "/stub/legacy")
        static let rectangularTestImageSize = CGSize(width: 12.0, height: 6.0)
        static let rectangularLeftColor: UIColor = .red
        static let rectangularRightColor: UIColor = .blue
    }

    func testProcessDogIconPrefersEditedImageWhenAvailable() {
        let manager = DogIconManager()
        let editedImage = makeTestImage(color: .blue)
        let originalImage = makeTestImage(color: .green)

        guard let expectedImage = manager.processDogIcon(info: [.editedImage: editedImage]) else {
            return XCTFail("Expected edited image to be processed")
        }

        guard let processedImage = manager.processDogIcon(
            info: [
                .editedImage: editedImage,
                .originalImage: originalImage,
            ]
        ) else {
            return XCTFail("Expected processed image when edited image present")
        }

        XCTAssertEqual(processedImage.pngData(), expectedImage.pngData())

        let expectedDimension = TestConstant.scaledIconPointSize * UIScreen.main.scale
        XCTAssertEqual(Double(processedImage.size.width), Double(expectedDimension), accuracy: 0.5)
        XCTAssertEqual(Double(processedImage.size.height), Double(expectedDimension), accuracy: 0.5)
        XCTAssertEqual(processedImage.scale, UIScreen.main.scale)
    }

    func testProcessDogIconFallsBackToOriginalImageWhenEditedMissing() {
        let manager = DogIconManager()
        let originalImage = makeTestImage(color: .red)

        guard let processedImage = manager.processDogIcon(info: [.originalImage: originalImage]) else {
            return XCTFail("Expected processed image when original image present")
        }

        let expectedDimension = TestConstant.scaledIconPointSize * UIScreen.main.scale
        XCTAssertEqual(Double(processedImage.size.width), Double(expectedDimension), accuracy: 0.5)
        XCTAssertEqual(Double(processedImage.size.height), Double(expectedDimension), accuracy: 0.5)
        XCTAssertEqual(processedImage.scale, UIScreen.main.scale)
    }

    func testProcessDogIconCropsRectangularImageToSquareWithoutDistortion() {
        let manager = DogIconManager()
        let rectangularImage = makeRectangularTestImage(
            size: TestConstant.rectangularTestImageSize,
            leftColor: TestConstant.rectangularLeftColor,
            rightColor: TestConstant.rectangularRightColor
        )

        guard let processedImage = manager.processDogIcon(info: [.originalImage: rectangularImage]) else {
            return XCTFail("Expected processed image for rectangular source image")
        }

        guard let expectedImage = makeExpectedSquareIcon(from: rectangularImage) else {
            return XCTFail("Expected to build comparison image for rectangular source image")
        }

        XCTAssertEqual(processedImage.pngData(), expectedImage.pngData())
    }

    func testProcessDogIconReturnsNilWhenNoImagesProvided() {
        let manager = DogIconManager()
        XCTAssertNil(manager.processDogIcon(info: [:]))
    }

    func testGetIconReturnsCachedIconWhenAvailable() {
        let dogUUID = UUID()
        let cachedImage = makeTestImage(color: .blue)

        let storage = DogIconDiskStorageStub()
        let cache = DogIconCacheStub()
        cache.cached[dogUUID] = cachedImage

        let manager = DogIconManager(
            diskStorage: storage,
            legacyStorage: DogIconLegacyStorageStub(),
            cache: cache
        )

        let icon = manager.getIcon(dogUUID: dogUUID)

        XCTAssertTrue(icon === cachedImage)
        XCTAssertTrue(storage.retrieveRequests.isEmpty)
        XCTAssertTrue(cache.storeCalls.isEmpty)
    }

    func testGetIconLoadsFromStorageWhenCacheMisses() {
        let dogUUID = UUID()
        let storedImage = makeTestImage(color: .green)

        let storage = DogIconDiskStorageStub()
        storage.storedIcons[dogUUID] = storedImage.pngData()
        let cache = DogIconCacheStub()

        let manager = DogIconManager(
            diskStorage: storage,
            legacyStorage: DogIconLegacyStorageStub(),
            cache: cache
        )

        let icon = manager.getIcon(dogUUID: dogUUID)

        XCTAssertEqual(storage.retrieveRequests, [dogUUID])
        XCTAssertEqual(cache.storeCalls.count, 1)
        XCTAssertEqual(cache.cached[dogUUID]?.pngData(), storedImage.pngData())
        XCTAssertEqual(icon?.pngData(), storedImage.pngData())
    }

    func testGetIconReturnsNilWhenStorageDataMissing() {
        let dogUUID = UUID()

        let storage = DogIconDiskStorageStub()
        let cache = DogIconCacheStub()

        let manager = DogIconManager(
            diskStorage: storage,
            legacyStorage: DogIconLegacyStorageStub(),
            cache: cache
        )

        let icon = manager.getIcon(dogUUID: dogUUID)

        XCTAssertNil(icon)
        XCTAssertEqual(storage.retrieveRequests, [dogUUID])
        XCTAssertTrue(cache.storeCalls.isEmpty)
        XCTAssertTrue(cache.cached.isEmpty)
    }

    func testGetIconReturnsNilWhenStorageLoadFails() {
        let dogUUID = UUID()

        let storage = DogIconDiskStorageStub()
        storage.retrieveError = DogIconDiskStorageStub.StubError.retrieveFailed
        let cache = DogIconCacheStub()

        let manager = DogIconManager(
            diskStorage: storage,
            legacyStorage: DogIconLegacyStorageStub(),
            cache: cache
        )
        let icon = manager.getIcon(dogUUID: dogUUID)

        XCTAssertNil(icon)
        XCTAssertEqual(storage.retrieveRequests, [dogUUID])
        XCTAssertTrue(cache.storeCalls.isEmpty)
    }

    func testGetIconReturnsNilWhenStoredDataIsInvalid() {
        let dogUUID = UUID()

        let storage = DogIconDiskStorageStub()
        storage.storedIcons[dogUUID] = Data([0x00])
        let cache = DogIconCacheStub()

        let manager = DogIconManager(
            diskStorage: storage,
            legacyStorage: DogIconLegacyStorageStub(),
            cache: cache
        )

        let icon = manager.getIcon(dogUUID: dogUUID)

        XCTAssertNil(icon)
        XCTAssertEqual(storage.retrieveRequests, [dogUUID])
        XCTAssertTrue(cache.storeCalls.isEmpty)
        XCTAssertNil(cache.cached[dogUUID])
    }
    
    func testAddIconSavesToStorageAndCachesResult() {
        let dogUUID = UUID()
        let newIcon = makeTestImage(color: .red)
        
        let storage = DogIconDiskStorageStub()
        let cache = DogIconCacheStub()

        let manager = DogIconManager(
            diskStorage: storage,
            legacyStorage: DogIconLegacyStorageStub(),
            cache: cache
        )
        manager.addIcon(dogUUID: dogUUID, dogIcon: newIcon)

        XCTAssertEqual(storage.persistRequests, [dogUUID])
        XCTAssertTrue(storage.removeRequests.isEmpty)
        XCTAssertTrue(cache.removeCalls.isEmpty)
        XCTAssertEqual(cache.storeCalls.count, 1)
        XCTAssertEqual(cache.cached[dogUUID]?.pngData(), newIcon.pngData())
        XCTAssertEqual(storage.storedIcons[dogUUID], newIcon.pngData())
    }

    func testAddIconRestoresPreviousCacheWhenPersistenceFails() {
        let dogUUID = UUID()
        let existingIcon = makeTestImage(color: .brown)
        let newIcon = makeTestImage(color: .cyan)

        let storage = DogIconDiskStorageStub()
        storage.persistError = DogIconDiskStorageStub.StubError.persistFailed
        storage.storedIcons[dogUUID] = existingIcon.pngData()
        let cache = DogIconCacheStub()
        cache.cached[dogUUID] = existingIcon

        let manager = DogIconManager(
            diskStorage: storage,
            legacyStorage: DogIconLegacyStorageStub(),
            cache: cache
        )
        manager.addIcon(dogUUID: dogUUID, dogIcon: newIcon)

        XCTAssertEqual(storage.persistRequests, [dogUUID])
        XCTAssertTrue(storage.removeRequests.isEmpty)
        XCTAssertTrue(cache.removeCalls.isEmpty)
        XCTAssertEqual(cache.storeCalls.count, 1)
        XCTAssertEqual(cache.storeCalls.first?.0, dogUUID)
        XCTAssertEqual(cache.storeCalls.first?.1.pngData(), existingIcon.pngData())
        XCTAssertEqual(cache.cached[dogUUID]?.pngData(), existingIcon.pngData())
        XCTAssertEqual(storage.storedIcons[dogUUID], existingIcon.pngData())
    }

    func testAddIconDoesNotCacheWhenStorageSaveFailsWithoutExistingIcon() {
        let dogUUID = UUID()
        let newIcon = makeTestImage(color: .yellow)

        let storage = DogIconDiskStorageStub()
        storage.persistError = DogIconDiskStorageStub.StubError.persistFailed
        let cache = DogIconCacheStub()

        let manager = DogIconManager(
            diskStorage: storage,
            legacyStorage: DogIconLegacyStorageStub(),
            cache: cache
        )
        manager.addIcon(dogUUID: dogUUID, dogIcon: newIcon)

        XCTAssertEqual(storage.persistRequests, [dogUUID])
        XCTAssertTrue(storage.removeRequests.isEmpty)
        XCTAssertTrue(cache.removeCalls.isEmpty)
        XCTAssertTrue(cache.storeCalls.isEmpty)
        XCTAssertNil(cache.cached[dogUUID])
        XCTAssertNil(storage.storedIcons[dogUUID])
    }

    func testAddIconDoesNotPersistWhenPNGEncodingFails() {
        let dogUUID = UUID()
        let storage = DogIconDiskStorageStub()
        let cache = DogIconCacheStub()

        let manager = DogIconManager(
            diskStorage: storage,
            legacyStorage: DogIconLegacyStorageStub(),
            cache: cache
        )

        let imageWithNoPNGRepresentation = UIImage()

        manager.addIcon(dogUUID: dogUUID, dogIcon: imageWithNoPNGRepresentation)

        XCTAssertTrue(storage.persistRequests.isEmpty)
        XCTAssertTrue(cache.storeCalls.isEmpty)
        XCTAssertNil(cache.cached[dogUUID])
        XCTAssertNil(storage.storedIcons[dogUUID])
    }

    func testRemoveIconClearsCacheWhenStorageRemovalSucceeds() {
        let dogUUID = UUID()
        let icon = makeTestImage(color: .purple)

        let storage = DogIconDiskStorageStub()
        storage.storedIcons[dogUUID] = icon.pngData()
        let cache = DogIconCacheStub()
        cache.cached[dogUUID] = icon

        let manager = DogIconManager(
            diskStorage: storage,
            legacyStorage: DogIconLegacyStorageStub(),
            cache: cache
        )
        manager.removeIcon(dogUUID: dogUUID)

        XCTAssertEqual(storage.removeRequests, [dogUUID])
        XCTAssertEqual(cache.removeCalls, [dogUUID])
        XCTAssertNil(cache.cached[dogUUID])
        XCTAssertNil(storage.storedIcons[dogUUID])
    }

    func testRemoveIconDoesNotClearCacheWhenStorageRemovalFails() {
        let dogUUID = UUID()
        let icon = makeTestImage(color: .orange)

        let storage = DogIconDiskStorageStub()
        storage.storedIcons[dogUUID] = icon.pngData()
        storage.removeError = DogIconDiskStorageStub.StubError.removeFailed
        let cache = DogIconCacheStub()
        cache.cached[dogUUID] = icon

        let manager = DogIconManager(
            diskStorage: storage,
            legacyStorage: DogIconLegacyStorageStub(),
            cache: cache
        )
        manager.removeIcon(dogUUID: dogUUID)

        XCTAssertEqual(storage.removeRequests, [dogUUID])
        XCTAssertTrue(cache.removeCalls.isEmpty)
        XCTAssertNotNil(cache.cached[dogUUID])
        XCTAssertNotNil(storage.storedIcons[dogUUID])
    }

    func testRemoveIconDoesNothingWhenIconMissingOnDisk() {
        let dogUUID = UUID()
        let icon = makeTestImage(color: .black)

        let storage = DogIconDiskStorageStub()
        storage.fileExistsOverrides[dogUUID] = false
        storage.storedIcons = [:]
        let cache = DogIconCacheStub()
        cache.cached[dogUUID] = icon

        let manager = DogIconManager(
            diskStorage: storage,
            legacyStorage: DogIconLegacyStorageStub(),
            cache: cache
        )
        manager.removeIcon(dogUUID: dogUUID)

        XCTAssertEqual(storage.removeRequests, [dogUUID])
        XCTAssertTrue(cache.removeCalls.isEmpty)
        XCTAssertNotNil(cache.cached[dogUUID])
        XCTAssertTrue(storage.storedIcons.isEmpty)
    }

    func testInitializationMigratesLegacyIconWhenPresent() throws {
        let dogUUID = UUID()
        let legacyFileURL = TestConstant.legacyDirectoryURL.appendingPathComponent("dog\(dogUUID.uuidString).png")
        let legacyStorage = DogIconLegacyStorageStub()
        legacyStorage.documentDirectory = TestConstant.legacyDirectoryURL
        legacyStorage.directoryContentsResult = .success([legacyFileURL])
        let sourceImage = makeTestImage(color: .cyan)
        guard let sourceData = sourceImage.pngData() else {
            return XCTFail("Expected PNG data for source image")
        }
        legacyStorage.fileContents[legacyFileURL] = sourceData

        let storage = DogIconDiskStorageStub()
        storage.fileExistsOverrides[dogUUID] = false

        _ = DogIconManager(
            diskStorage: storage,
            legacyStorage: legacyStorage,
            cache: DogIconCacheStub()
        )

        XCTAssertEqual(storage.fileExistsRequests, [dogUUID])
        XCTAssertEqual(storage.persistRequests, [dogUUID])
        XCTAssertEqual(storage.storedIcons[dogUUID], sourceData)
        XCTAssertEqual(legacyStorage.removeCalls, [legacyFileURL])
        XCTAssertNil(legacyStorage.fileContents[legacyFileURL])
    }

    func testInitializationRemovesLegacyIconWhenAlreadyMigrated() {
        let dogUUID = UUID()
        let legacyFileURL = TestConstant.legacyDirectoryURL.appendingPathComponent("dog\(dogUUID.uuidString).png")
        let legacyStorage = DogIconLegacyStorageStub()
        legacyStorage.documentDirectory = TestConstant.legacyDirectoryURL
        legacyStorage.directoryContentsResult = .success([legacyFileURL])
        legacyStorage.fileContents[legacyFileURL] = Data([0x01])

        let storage = DogIconDiskStorageStub()
        storage.fileExistsOverrides[dogUUID] = true

        _ = DogIconManager(
            diskStorage: storage,
            legacyStorage: legacyStorage,
            cache: DogIconCacheStub()
        )

        XCTAssertEqual(storage.fileExistsRequests, [dogUUID])
        XCTAssertTrue(storage.persistRequests.isEmpty)
        XCTAssertEqual(legacyStorage.removeCalls, [legacyFileURL])
    }

    func testInitializationSkipsInvalidLegacyFileNames() {
        let invalidFileURL = TestConstant.legacyDirectoryURL.appendingPathComponent("invalid.png")
        let legacyStorage = DogIconLegacyStorageStub()
        legacyStorage.documentDirectory = TestConstant.legacyDirectoryURL
        legacyStorage.directoryContentsResult = .success([invalidFileURL])
        legacyStorage.fileContents[invalidFileURL] = Data([0x02])

        let storage = DogIconDiskStorageStub()

        _ = DogIconManager(
            diskStorage: storage,
            legacyStorage: legacyStorage,
            cache: DogIconCacheStub()
        )

        XCTAssertTrue(storage.fileExistsRequests.isEmpty)
        XCTAssertTrue(storage.persistRequests.isEmpty)
        XCTAssertTrue(legacyStorage.removeCalls.isEmpty)
        XCTAssertNotNil(legacyStorage.fileContents[invalidFileURL])
    }

    func testInitializationSkipsMigrationWhenDocumentDirectoryMissing() {
        let legacyStorage = DogIconLegacyStorageStub()
        legacyStorage.documentDirectory = nil

        let storage = DogIconDiskStorageStub()

        _ = DogIconManager(
            diskStorage: storage,
            legacyStorage: legacyStorage,
            cache: DogIconCacheStub()
        )

        XCTAssertTrue(storage.fileExistsRequests.isEmpty)
        XCTAssertTrue(storage.persistRequests.isEmpty)
        XCTAssertTrue(storage.removeRequests.isEmpty)
    }

    func testInitializationSkipsMigrationWhenDirectoryEnumerationFails() {
        enum TestError: Error {
            case enumerationFailed
        }

        let legacyStorage = DogIconLegacyStorageStub()
        legacyStorage.documentDirectory = TestConstant.legacyDirectoryURL
        legacyStorage.directoryContentsResult = .failure(TestError.enumerationFailed)

        let storage = DogIconDiskStorageStub()

        _ = DogIconManager(
            diskStorage: storage,
            legacyStorage: legacyStorage,
            cache: DogIconCacheStub()
        )

        XCTAssertTrue(storage.fileExistsRequests.isEmpty)
        XCTAssertTrue(storage.persistRequests.isEmpty)
        XCTAssertTrue(storage.removeRequests.isEmpty)
        XCTAssertTrue(legacyStorage.removeCalls.isEmpty)
    }

    func testInitializationMigratesLegacyIconRegardlessOfFileExtensionCase() throws {
        let dogUUID = UUID()
        let legacyFileURL = TestConstant.legacyDirectoryURL.appendingPathComponent("dog\(dogUUID.uuidString).PNG")
        let legacyStorage = DogIconLegacyStorageStub()
        legacyStorage.documentDirectory = TestConstant.legacyDirectoryURL
        legacyStorage.directoryContentsResult = .success([legacyFileURL])
        let sourceImage = makeTestImage(color: .systemPink)
        guard let sourceData = sourceImage.pngData() else {
            return XCTFail("Expected PNG data for source image")
        }
        legacyStorage.fileContents[legacyFileURL] = sourceData

        let storage = DogIconDiskStorageStub()
        storage.fileExistsOverrides[dogUUID] = false

        _ = DogIconManager(
            diskStorage: storage,
            legacyStorage: legacyStorage,
            cache: DogIconCacheStub()
        )

        XCTAssertEqual(storage.fileExistsRequests, [dogUUID])
        XCTAssertEqual(storage.persistRequests, [dogUUID])
        XCTAssertEqual(storage.storedIcons[dogUUID], sourceData)
        XCTAssertEqual(legacyStorage.removeCalls, [legacyFileURL])
        XCTAssertNil(legacyStorage.fileContents[legacyFileURL])
    }

    private func makeTestImage(color: UIColor) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: TestConstant.testImageSize)
        return renderer.image { context in
            color.setFill()
            context.fill(CGRect(origin: .zero, size: TestConstant.testImageSize))
        }
    }

    private func makeRectangularTestImage(size: CGSize, leftColor: UIColor, rightColor: UIColor) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let halfWidth = size.width / 2.0
            leftColor.setFill()
            context.fill(CGRect(origin: .zero, size: CGSize(width: halfWidth, height: size.height)))
            rightColor.setFill()
            context.fill(
                CGRect(
                    origin: CGPoint(x: halfWidth, y: .zero),
                    size: CGSize(width: size.width - halfWidth, height: size.height)
                )
            )
        }
    }

    private func makeExpectedSquareIcon(from image: UIImage) -> UIImage? {
        guard let cgImage = image.cgImage else {
            return nil
        }

        let imageWidth = CGFloat(cgImage.width)
        let imageHeight = CGFloat(cgImage.height)
        let squareLength = min(imageWidth, imageHeight)
        let cropRect = CGRect(
            x: (imageWidth - squareLength) / 2.0,
            y: (imageHeight - squareLength) / 2.0,
            width: squareLength,
            height: squareLength
        )

        guard let croppedCGImage = cgImage.cropping(to: cropRect) else {
            return nil
        }

        let croppedImage = UIImage(
            cgImage: croppedCGImage,
            scale: image.scale,
            orientation: image.imageOrientation
        )

        let scaledSize = TestConstant.scaledIconPointSize * UIScreen.main.scale
        let scaledImageSize = CGSize(width: scaledSize, height: scaledSize)
        let renderer = UIGraphicsImageRenderer(size: scaledImageSize)
        return renderer.image { _ in
            croppedImage.draw(in: CGRect(origin: .zero, size: scaledImageSize))
        }
    }
}
