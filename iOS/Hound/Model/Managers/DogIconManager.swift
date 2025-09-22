//
//  DogIconManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 4/12/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

protocol DogIconDiskStorageManaging {
    @discardableResult
    func persist(_ item: DiskStorageManager.StoredItem, data: Data) throws -> URL
    func retrieve(_ item: DiskStorageManager.StoredItem) throws -> Data
    func remove(_ item: DiskStorageManager.StoredItem) throws
    func fileExists(_ item: DiskStorageManager.StoredItem) throws -> Bool
}

extension DiskStorageManager: DogIconDiskStorageManaging {}

protocol DogIconLegacyStoring {
    func documentDirectoryURL() -> URL?
    func contentsOfDirectory(at url: URL) throws -> [URL]
    func contents(atPath path: String) -> Data?
    func removeItem(at url: URL) throws
}

final class DogIconLegacyStorage: DogIconLegacyStoring {

    private let fileManager: FileManager

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    func documentDirectoryURL() -> URL? {
        return fileManager.urls(for: .documentDirectory, in: .userDomainMask).first
    }

    func contentsOfDirectory(at url: URL) throws -> [URL] {
        return try fileManager.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)
    }

    func contents(atPath path: String) -> Data? {
        return fileManager.contents(atPath: path)
    }

    func removeItem(at url: URL) throws {
        try fileManager.removeItem(at: url)
    }
}

protocol DogIconCaching {
    func cachedIcon(dogUUID: UUID) -> UIImage?
    func cache(icon: UIImage, dogUUID: UUID)
    func removeIcon(dogUUID: UUID)
}

final class DogIconCache: DogIconCaching {
    private var icons: [UUID: UIImage] = [:]

    func cachedIcon(dogUUID: UUID) -> UIImage? {
        icons[dogUUID]
    }

    func cache(icon: UIImage, dogUUID: UUID) {
        icons[dogUUID] = icon
    }

    func removeIcon(dogUUID: UUID) {
        icons.removeValue(forKey: dogUUID)
    }
}

final class DogIconManager: HoundManagerProtocol {

    private enum LocalConstant {
        static let scaledIconPointSize: CGFloat = 300.0
        static let legacyFileNamePrefix = "dog"
        static let legacyFileExtension = "png"
    }

    // MARK: - HoundManagerProtocol

    func initialize() {
        guard didInitialize == false else {
            HoundLogger.general.warning("\(String(describing: type(of: self))).initialize: Attempting to re-invoke initialize")
            return
        }

        didInitialize = true
    }

    static let shared = DogIconManager()

    private var didInitialize = false

    // MARK: - Properties

    /// Present `pickDogIconAlertController` to prompt the user with an action sheet asking if they want to open their camera or choose from their gallery for their dog icon. Set `didSelectDogIconController.delegate` to allow you to receive the dog icon that the user selected.
    let didSelectDogIconController: UIImagePickerController = UIImagePickerController()
    lazy var pickDogIconAlertController: HoundAlertController = {
        let alertController = HoundAlertController(
            title: "Choose Image",
            message: "Your personal dog icons aren't shared with other family members"
        )

        alertController.addAction(HoundAlertController.Action(title: "Camera", style: .default, handler: { [weak self] _ in
            guard let self else { return }
            if UIImagePickerController.isSourceTypeAvailable(UIImagePickerController.SourceType.camera) {
                didSelectDogIconController.sourceType = UIImagePickerController.SourceType.camera
                didSelectDogIconController.allowsEditing = true
                didSelectDogIconController.cameraCaptureMode = .photo
                didSelectDogIconController.cameraDevice = .rear
                PresentationManager.enqueueViewController(didSelectDogIconController)
            }
            else {
                PresentationManager.enqueueBanner(
                    title: Constant.Visual.BannerText.noCameraTitle,
                    subtitle: nil,
                    style: .danger
                )
            }
        }))

        alertController.addAction(HoundAlertController.Action(title: "Gallery", style: .default, handler: { [weak self] _ in
            guard let self else { return }
            didSelectDogIconController.sourceType = UIImagePickerController.SourceType.photoLibrary
            didSelectDogIconController.allowsEditing = true
            PresentationManager.enqueueViewController(didSelectDogIconController)
        }))

        alertController.addAction(HoundAlertController.Action(title: "Cancel", style: .cancel, handler: nil))
        
        return alertController
    }()

    private let diskStorage: DogIconDiskStorageManaging
    private let legacyStorage: DogIconLegacyStoring
    private let cache: DogIconCaching

    init(
        diskStorage: DogIconDiskStorageManaging = DiskStorageManager.shared,
        legacyStorage: DogIconLegacyStoring = DogIconLegacyStorage(),
        cache: DogIconCaching = DogIconCache()
    ) {
        self.diskStorage = diskStorage
        self.legacyStorage = legacyStorage
        self.cache = cache

        migrateLegacyIconsIfNeeded()
    }

    // MARK: - Get Dog Icon

    /// Processes the information returned by the `UIImagePickerController`, attempts to create an image from it. In the process it scales the image to the point size of the `ScaledUiButton` of the dog icon multiplied by the scale factor of the local screen. For Retina displays, the scale factor may be 3.0 or 2.0 and one point can represented by nine or four pixels, respectively. For standard-resolution displays, the scale factor is 1.0 and one point equals one pixel.
    func processDogIcon(info: [UIImagePickerController.InfoKey: Any]) -> UIImage? {
        let image = info[.editedImage] as? UIImage ?? info[.originalImage] as? UIImage

        guard let image else {
            return nil
        }

        let scaledSize = LocalConstant.scaledIconPointSize * UIScreen.main.scale
        let scaledImageSize = CGSize(width: scaledSize, height: scaledSize)
        let renderer = UIGraphicsImageRenderer(size: scaledImageSize)
        let scaledImage = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: scaledImageSize))
        }
        return scaledImage
    }

    // MARK: - Storage of Icons

    /// Attempts to retrieve the dogIcon for the provided dogUUID. If no dogIcon is found, then nil is returned
    func getIcon(dogUUID: UUID) -> UIImage? {
        if let icon = cache.cachedIcon(dogUUID: dogUUID) {
            return icon
        }

        let storedItem = storedItem(for: dogUUID)

        do {
            let data = try diskStorage.retrieve(storedItem)
            guard let icon = UIImage(data: data, scale: UIScreen.main.scale) else {
                return nil
            }
            cache.cache(icon: icon, dogUUID: dogUUID)
            return icon
        }
        catch let storageError as DiskStorageManager.StorageError {
            switch storageError {
            case .dataNotFound(_, _):
                break
            default:
                HoundLogger.general.error(storageError.logMessage(prefix: "\(DogIconManager.self).getIcon"))
            }
        }
        catch {
            HoundLogger.general.error("\(DogIconManager.self).getIcon: Failed to retrieve icon from disk: \(error)")
        }

        return nil
    }

    /// Removes any cached dog icon stored for `dogUUID`, then saves `dogIcon` to persistent storage.
    func addIcon(dogUUID: UUID, dogIcon: UIImage) {
        guard let data = dogIcon.pngData() else {
            HoundLogger.general.error("\(DogIconManager.self).addIcon: Failed to encode icon as PNG")
            return
        }

        let storedItem = storedItem(for: dogUUID)
        let previousIcon = cache.cachedIcon(dogUUID: dogUUID)

        do {
            try diskStorage.persist(storedItem, data: data)
            cache.cache(icon: dogIcon, dogUUID: dogUUID)
        }
        catch let storageError as DiskStorageManager.StorageError {
            HoundLogger.general.error(storageError.logMessage(prefix: "\(DogIconManager.self).addIcon"))
            if let previousIcon {
                cache.cache(icon: previousIcon, dogUUID: dogUUID)
            }
        }
        catch {
            HoundLogger.general.error("\(DogIconManager.self).addIcon: Failed to persist icon to disk: \(error)")
            if let previousIcon {
                cache.cache(icon: previousIcon, dogUUID: dogUUID)
            }
        }
    }

    /// Removes any cached dog icon stored for `dogUUID` and removes the associated file from persistent storage.
    func removeIcon(dogUUID: UUID) {
        let storedItem = storedItem(for: dogUUID)

        do {
            try diskStorage.remove(storedItem)
            cache.removeIcon(dogUUID: dogUUID)
        }
        catch let storageError as DiskStorageManager.StorageError {
            switch storageError {
            case .dataNotFound(_, _):
                break
            default:
                HoundLogger.general.error(storageError.logMessage(prefix: "\(DogIconManager.self).removeIcon"))
            }
        }
        catch {
            HoundLogger.general.error("\(DogIconManager.self).removeIcon: Failed to remove icon from disk: \(error)")
        }
    }

    // MARK: - Private

    private func storedItem(for dogUUID: UUID) -> DiskStorageManager.StoredItem {
        return .dogIconManager(dogUUID: dogUUID)
    }

    private func migrateLegacyIconsIfNeeded() {
        guard let documentsDirectory = legacyStorage.documentDirectoryURL() else {
            return
        }

        let contents: [URL]
        do {
            contents = try legacyStorage.contentsOfDirectory(at: documentsDirectory)
        }
        catch {
            HoundLogger.general.error(
                "\(DogIconManager.self).migrateLegacyIconsIfNeeded: Failed to enumerate legacy directory: \(error)"
            )
            return
        }

        for fileURL in contents {
            migrateLegacyIcon(at: fileURL)
        }
    }

    private func migrateLegacyIcon(at fileURL: URL) {
        let fileName = fileURL.lastPathComponent

        guard fileName.hasPrefix(LocalConstant.legacyFileNamePrefix) else { return }
        guard fileURL.pathExtension.caseInsensitiveCompare(LocalConstant.legacyFileExtension) == .orderedSame else { return }
        guard let dogUUID = legacyDogUUID(from: fileName) else { return }

        let storedItem = storedItem(for: dogUUID)

        if let existing = try? diskStorage.fileExists(storedItem), existing {
            do {
                try legacyStorage.removeItem(at: fileURL)
            }
            catch {
                HoundLogger.general.error(
                    "\(DogIconManager.self).migrateLegacyIcon: Failed to remove legacy icon at \(fileURL): \(error)"
                )
            }
            return
        }

        guard let data = legacyStorage.contents(atPath: fileURL.path) else { return }

        do {
            try diskStorage.persist(storedItem, data: data)
            do {
                try legacyStorage.removeItem(at: fileURL)
            }
            catch {
                HoundLogger.general.error(
                    "\(DogIconManager.self).migrateLegacyIcon: Failed to remove legacy icon at \(fileURL): \(error)"
                )
            }
        }
        catch let storageError as DiskStorageManager.StorageError {
            HoundLogger.general.error(storageError.logMessage(prefix: "\(DogIconManager.self).migrateLegacyIcon"))
        }
        catch {
            HoundLogger.general.error(
                "\(DogIconManager.self).migrateLegacyIcon: Failed to persist migrated icon for dogUUID \(dogUUID): \(error)"
            )
        }
    }

    private func legacyDogUUID(from fileName: String) -> UUID? {
        let prefixLength = LocalConstant.legacyFileNamePrefix.count
        let extensionLength = LocalConstant.legacyFileExtension.count
        let suffixLength = extensionLength + 1

        guard fileName.count > prefixLength + suffixLength else {
            return nil
        }

        let uuidStartIndex = fileName.index(fileName.startIndex, offsetBy: prefixLength)
        let uuidEndIndex = fileName.index(fileName.endIndex, offsetBy: -suffixLength)

        guard uuidStartIndex < uuidEndIndex else {
            return nil
        }

        let uuidString = String(fileName[uuidStartIndex..<uuidEndIndex])
        return UUID(uuidString: uuidString)
    }
}
