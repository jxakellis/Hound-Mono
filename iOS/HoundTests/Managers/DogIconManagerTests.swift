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
    
    private enum LocalConstant {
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

        let expectedDimension = LocalConstant.scaledIconPointSize * UIScreen.main.scale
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

        let expectedDimension = LocalConstant.scaledIconPointSize * UIScreen.main.scale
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
    
    func testGetIconReturnsNilWhenStorageURLUnavailable() {
        let dogUUID = UUID()

        let storage = DogIconStorageStub()
        storage.shouldReturnURL = false
        let cache = DogIconCacheStub()
        
        let manager = DogIconManager(storage: storage, cache: cache)
        
        let icon = manager.getIcon(dogUUID: dogUUID)
        
        XCTAssertNil(icon)
        XCTAssertTrue(storage.requestedURLs.isEmpty)
        XCTAssertTrue(storage.loadRequests.isEmpty)
        XCTAssertTrue(cache.storeCalls.isEmpty)
        XCTAssertTrue(cache.cached.isEmpty)
    }

    func testGetIconReturnsNilWhenStorageLoadFails() {
        let dogUUID = UUID()

        let storage = DogIconStorageStub()
        let cache = DogIconCacheStub()

        let manager = DogIconManager(storage: storage, cache: cache)
        let icon = manager.getIcon(dogUUID: dogUUID)

        XCTAssertNil(icon)
        XCTAssertEqual(storage.loadRequests, [dogUUID])
        XCTAssertTrue(cache.storeCalls.isEmpty)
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
    
    func testAddIconDoesNothingWhenStorageURLUnavailable() {
        let dogUUID = UUID()
        let existingIcon = makeTestImage(color: .brown)
        let newIcon = makeTestImage(color: .cyan)
        
        let storage = DogIconStorageStub()
        storage.shouldReturnURL = false
        storage.storedIcons[dogUUID] = existingIcon
        let cache = DogIconCacheStub()
        cache.cached[dogUUID] = existingIcon
        
        let manager = DogIconManager(storage: storage, cache: cache)
        manager.addIcon(dogUUID: dogUUID, dogIcon: newIcon)
        
        XCTAssertTrue(storage.removeRequests.isEmpty)
        XCTAssertTrue(storage.saveRequests.isEmpty)
        XCTAssertTrue(cache.removeCalls.isEmpty)
        XCTAssertTrue(cache.storeCalls.isEmpty)
        XCTAssertEqual(cache.cached[dogUUID]?.pngData(), existingIcon.pngData())
        XCTAssertEqual(storage.storedIcons[dogUUID]?.pngData(), existingIcon.pngData())
    }
    
    func testAddIconDoesNotCacheWhenStorageSaveFails() {
        let dogUUID = UUID()
        let existingIcon = makeTestImage(color: .magenta)
        let newIcon = makeTestImage(color: .yellow)
        
        let storage = DogIconStorageStub()
        storage.storedIcons[dogUUID] = existingIcon
        storage.saveError = DogIconStorageStub.StubError.saveFailed
        let cache = DogIconCacheStub()
        cache.cached[dogUUID] = existingIcon
        
        let manager = DogIconManager(storage: storage, cache: cache)
        manager.addIcon(dogUUID: dogUUID, dogIcon: newIcon)
        
        XCTAssertEqual(storage.removeRequests, [dogUUID])
        XCTAssertEqual(storage.saveRequests, [dogUUID])
        XCTAssertEqual(cache.removeCalls, [dogUUID])
        XCTAssertTrue(cache.storeCalls.isEmpty)
        XCTAssertNil(cache.cached[dogUUID])
        XCTAssertNil(storage.storedIcons[dogUUID])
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
    
    func testRemoveIconDoesNothingWhenStorageURLUnavailable() {
        let dogUUID = UUID()
        let icon = makeTestImage(color: .black)
        
        let storage = DogIconStorageStub()
        storage.shouldReturnURL = false
        storage.storedIcons[dogUUID] = icon
        let cache = DogIconCacheStub()
        cache.cached[dogUUID] = icon
        
        let manager = DogIconManager(storage: storage, cache: cache)
        manager.removeIcon(dogUUID: dogUUID)
        
        XCTAssertTrue(storage.removeRequests.isEmpty)
        XCTAssertTrue(cache.removeCalls.isEmpty)
        XCTAssertNotNil(cache.cached[dogUUID])
        XCTAssertNotNil(storage.storedIcons[dogUUID])
    }
    
    private func makeTestImage(color: UIColor) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: LocalConstant.testImageSize)
        return renderer.image { context in
            color.setFill()
            context.fill(CGRect(origin: .zero, size: LocalConstant.testImageSize))
        }
    }
}
