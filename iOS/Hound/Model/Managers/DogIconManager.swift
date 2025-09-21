//
//  DogIconManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 4/12/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

protocol DogIconStorageCoordinating {
    func iconURL(dogUUID: UUID) -> URL?
    func loadIcon(at url: URL) -> UIImage?
    func save(icon: UIImage, to url: URL) throws
    func removeIcon(at url: URL) throws
}

final class DogIconStorageCoordinator: DogIconStorageCoordinating {

    private enum LocalConstant {
        static let fileNamePrefix = "dog"
        static let fileExtension = "png"
    }

    private let fileManager: FileManager

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    func iconURL(dogUUID: UUID) -> URL? {
        let documentsURLs = fileManager.urls(for: .documentDirectory, in: .userDomainMask)
        guard let documentsURL = documentsURLs.first else {
            return nil
        }

        return documentsURL.appendingPathComponent(
            "\(LocalConstant.fileNamePrefix)\(dogUUID.uuidString).\(LocalConstant.fileExtension)"
        )
    }

    func loadIcon(at url: URL) -> UIImage? {
        UIImage(contentsOfFile: url.path)
    }

    func save(icon: UIImage, to url: URL) throws {
        if let data = icon.pngData() {
            try data.write(to: url)
        }
    }

    func removeIcon(at url: URL) throws {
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
    let didSelectDogIconController: UIImagePickerController
    let pickDogIconAlertController: HoundAlertController

    private let storage: DogIconStorageCoordinating
    private let cache: DogIconCaching

    init(storage: DogIconStorageCoordinating = DogIconStorageCoordinator(), cache: DogIconCaching = DogIconCache()) {
        self.storage = storage
        self.cache = cache

        let imagePickerController = UIImagePickerController()

        let imagePickMethodAlertController = HoundAlertController(
            title: "Choose Image",
            message: "Your personal dog icons aren't shared with other family members"
        )

        imagePickMethodAlertController.addAction(HoundAlertController.Action(title: "Camera", style: .default, handler: { _ in
            if UIImagePickerController.isSourceTypeAvailable(UIImagePickerController.SourceType.camera) {
                imagePickerController.sourceType = UIImagePickerController.SourceType.camera
                imagePickerController.allowsEditing = true
                imagePickerController.cameraCaptureMode = .photo
                imagePickerController.cameraDevice = .rear
                PresentationManager.enqueueViewController(imagePickerController)
            }
            else {
                PresentationManager.enqueueBanner(
                    title: Constant.Visual.BannerText.noCameraTitle,
                    subtitle: nil,
                    style: .danger
                )
            }
        }))

        imagePickMethodAlertController.addAction(HoundAlertController.Action(title: "Gallery", style: .default, handler: { _ in
            imagePickerController.sourceType = UIImagePickerController.SourceType.photoLibrary
            imagePickerController.allowsEditing = true
            PresentationManager.enqueueViewController(imagePickerController)
        }))

        imagePickMethodAlertController.addAction(HoundAlertController.Action(title: "Cancel", style: .cancel, handler: nil))

        didSelectDogIconController = imagePickerController
        pickDogIconAlertController = imagePickMethodAlertController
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

        guard let url = storage.iconURL(dogUUID: dogUUID), let icon = storage.loadIcon(at: url) else {
            return nil
        }

        cache.cache(icon: icon, dogUUID: dogUUID)
        return icon
    }

    /// Removes any cached dog icon stored for `dogUUID`, then saves `dogIcon` to persistent storage.
    func addIcon(dogUUID: UUID, dogIcon: UIImage) {
        removeIcon(dogUUID: dogUUID)

        guard let url = storage.iconURL(dogUUID: dogUUID) else { return }

        do {
            try storage.save(icon: dogIcon, to: url)
            cache.cache(icon: dogIcon, dogUUID: dogUUID)
        }
        catch {
            // failed to add dog icon
        }
    }

    /// Removes any cached dog icon stored for `dogUUID` and removes the associated file from persistent storage.
    func removeIcon(dogUUID: UUID) {
        guard let url = storage.iconURL(dogUUID: dogUUID) else { return }

        do {
            try storage.removeIcon(at: url)
            cache.removeIcon(dogUUID: dogUUID)
        }
        catch {
            // failed to remove dog icon
        }
    }
}
