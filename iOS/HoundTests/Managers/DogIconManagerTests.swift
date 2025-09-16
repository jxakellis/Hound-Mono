//
//  DogIconStorageStub.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/15/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//


@testable import Hound
import UIKit
import XCTest

private final class DogIconStorageStub: DogIconStorageCoordinating {

    enum StubError: Error {
        case removeFailed
        case saveFailed
    }

    private(set) var requestedURLs: [UUID: URL] = [:]
    private(set) var loadRequests: [UUID] = []
    private(set) var saveRequests: [UUID] = []
    private(set) var removeRequests: [UUID] = []

    var storedIcons: [UUID: UIImage] = [:]
    var shouldReturnURL: Bool = true
    var saveError: Error?
    var removeError: Error?

    func iconURL(dogUUID: UUID) -> URL? {
        guard shouldReturnURL else { return nil }
        let url = URL(fileURLWithPath: "/dog/\(dogUUID.uuidString).png")
        requestedURLs[dogUUID] = url
        return url
    }

    func loadIcon(at url: URL) -> UIImage? {
        guard let dogUUID = requestedURLs.first(where: { $0.value == url })?.key else {
            return nil
        }
        loadRequests.append(dogUUID)
        return storedIcons[dogUUID]
    }

    func save(icon: UIImage, to url: URL) throws {
        guard let dogUUID = requestedURLs.first(where: { $0.value == url })?.key else {
            return
        }
        saveRequests.append(dogUUID)
        if let error = saveError {
            throw error
        }
        storedIcons[dogUUID] = icon
    }

    func removeIcon(at url: URL) throws {
        guard let dogUUID = requestedURLs.first(where: { $0.value == url })?.key else {
            return
        }
        removeRequests.append(dogUUID)
        if let error = removeError {
            throw error
        }
        storedIcons.removeValue(forKey: dogUUID)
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

    private enum Constant {
        static let testImageSize = CGSize(width: 6.0, height: 6.0)
    }

    func testGetIconReturnsCachedIconWhenAvailable() {
        let dogUUID = UUID()
        let cachedImage = makeTestImage(color: .blue)

        let storage = DogIconStorageStub()
        let cache = DogIconCacheStub()
        cache.cached[dogUUID] = cachedImage

        let manager = DogIconManager(storage: storage, cache: cache)

        let icon = manager.getIcon(dogUUID: dogUUID)

        XCTAssertTrue(icon === cachedImage)
        XCTAssertTrue(storage.loadRequests.isEmpty)
        XCTAssertTrue(cache.storeCalls.isEmpty)
    }

    func testGetIconLoadsFromStorageWhenCacheMisses() {
        let dogUUID = UUID()
        let storedImage = makeTestImage(color: .green)

        let storage = DogIconStorageStub()
        storage.storedIcons[dogUUID] = storedImage
        let cache = DogIconCacheStub()

        let manager = DogIconManager(storage: storage, cache: cache)

        let icon = manager.getIcon(dogUUID: dogUUID)

        XCTAssertEqual(storage.loadRequests, [dogUUID])
        XCTAssertEqual(cache.storeCalls.count, 1)
        XCTAssertEqual(cache.cached[dogUUID]?.pngData(), storedImage.pngData())
        XCTAssertEqual(icon?.pngData(), storedImage.pngData())
    }

    func testAddIconSavesToStorageAndCachesResult() {
        let dogUUID = UUID()
        let newIcon = makeTestImage(color: .red)

        let storage = DogIconStorageStub()
        let cache = DogIconCacheStub()

        let manager = DogIconManager(storage: storage, cache: cache)
        manager.addIcon(dogUUID: dogUUID, dogIcon: newIcon)

        XCTAssertEqual(storage.removeRequests, [dogUUID])
        XCTAssertEqual(storage.saveRequests, [dogUUID])
        XCTAssertEqual(cache.removeCalls, [dogUUID])
        XCTAssertEqual(cache.storeCalls.count, 1)
        XCTAssertEqual(cache.cached[dogUUID]?.pngData(), newIcon.pngData())
        XCTAssertEqual(storage.storedIcons[dogUUID]?.pngData(), newIcon.pngData())
    }

    func testRemoveIconClearsCacheWhenStorageRemovalSucceeds() {
        let dogUUID = UUID()
        let icon = makeTestImage(color: .purple)

        let storage = DogIconStorageStub()
        storage.storedIcons[dogUUID] = icon
        let cache = DogIconCacheStub()
        cache.cached[dogUUID] = icon

        let manager = DogIconManager(storage: storage, cache: cache)
        manager.removeIcon(dogUUID: dogUUID)

        XCTAssertEqual(storage.removeRequests, [dogUUID])
        XCTAssertEqual(cache.removeCalls, [dogUUID])
        XCTAssertNil(cache.cached[dogUUID])
        XCTAssertNil(storage.storedIcons[dogUUID])
    }

    func testRemoveIconDoesNotClearCacheWhenStorageRemovalFails() {
        let dogUUID = UUID()
        let icon = makeTestImage(color: .orange)

        let storage = DogIconStorageStub()
        storage.storedIcons[dogUUID] = icon
        storage.removeError = DogIconStorageStub.StubError.removeFailed
        let cache = DogIconCacheStub()
        cache.cached[dogUUID] = icon

        let manager = DogIconManager(storage: storage, cache: cache)
        manager.removeIcon(dogUUID: dogUUID)

        XCTAssertEqual(storage.removeRequests, [dogUUID])
        XCTAssertTrue(cache.removeCalls.isEmpty)
        XCTAssertNotNil(cache.cached[dogUUID])
        XCTAssertNotNil(storage.storedIcons[dogUUID])
    }

    private func makeTestImage(color: UIColor) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: Constant.testImageSize)
        return renderer.image { context in
            color.setFill()
            context.fill(CGRect(origin: .zero, size: Constant.testImageSize))
        }
    }
}