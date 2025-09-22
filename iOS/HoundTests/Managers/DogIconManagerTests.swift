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
        case removeFailed
    }

    private(set) var persistRequests: [UUID] = []
    private(set) var retrieveRequests: [UUID] = []
    private(set) var removeRequests: [UUID] = []
    private(set) var fileExistsRequests: [UUID] = []

    var storedIcons: [UUID: Data] = [:]
    var persistError: Error?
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
        return URL(fileURLWithPath: "/stub/\(uuid.uuidString)")
    }

    func retrieve(_ item: DiskStorageManager.StoredItem) throws -> Data {
        let uuid = dogUUID(from: item)
        retrieveRequests.append(uuid)
        if let data = storedIcons[uuid] {
            return data
        }
        throw DiskStorageManager.StorageError.dataNotFound(
            url: URL(fileURLWithPath: "/stub/\(uuid.uuidString)"),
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
                url: URL(fileURLWithPath: "/stub/\(uuid.uuidString)"),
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
        guard case let .dogIconManagerIcon(dogUUID) = item else {
            fatalError("Unsupported stored item: \(item)")
        }
        return dogUUID
    }
}

private final class DogIconLegacyStorageStub: DogIconLegacyStoring {
    func documentDirectoryURL() -> URL? {
        return nil
    }

    func contentsOfDirectory(at url: URL) throws -> [URL] {
        return []
    }

    func contents(atPath path: String) -> Data? {
        return nil
    }

    func removeItem(at url: URL) throws {}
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
        XCTAssertTrue(cache.storeCalls.isEmpty)
        XCTAssertEqual(cache.cached[dogUUID]?.pngData(), existingIcon.pngData())
        XCTAssertEqual(storage.storedIcons[dogUUID], existingIcon.pngData())
    }

    func testAddIconDoesNotCacheWhenStorageSaveFails() {
        let dogUUID = UUID()
        let existingIcon = makeTestImage(color: .magenta)
        let newIcon = makeTestImage(color: .yellow)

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
        XCTAssertTrue(cache.storeCalls.isEmpty)
        XCTAssertEqual(cache.cached[dogUUID]?.pngData(), existingIcon.pngData())
        XCTAssertEqual(storage.storedIcons[dogUUID], existingIcon.pngData())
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
    
    private func makeTestImage(color: UIColor) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: TestConstant.testImageSize)
        return renderer.image { context in
            color.setFill()
            context.fill(CGRect(origin: .zero, size: TestConstant.testImageSize))
        }
    }
}
