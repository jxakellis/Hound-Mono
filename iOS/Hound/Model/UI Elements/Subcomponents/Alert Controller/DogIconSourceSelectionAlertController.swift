//
//  Untitled.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/23/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class DogIconSourceSelectionAlertController: HoundAlertController {
    
    private enum LocalConstant {
        static let title = "Choose Image"
        static let message = "Your personal pet icons aren't shared with other family members"
        static let cameraActionTitle = "Camera"
        static let photoLibraryActionTitle = "Gallery"
        static let cancelActionTitle = "Cancel"
    }
    
    private let imagePickerController: UIImagePickerController
    
    init(imagePickerController: UIImagePickerController) {
        self.imagePickerController = imagePickerController
        super.init(title: LocalConstant.title, message: LocalConstant.message)
        configureActions()
    }
    
    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }
    
    private func configureActions() {
        addAction(
            HoundAlertController.Action(title: LocalConstant.cameraActionTitle, style: .default) { [weak self] _ in
                self?.presentCamera()
            }
        )
        
        addAction(
            HoundAlertController.Action(title: LocalConstant.photoLibraryActionTitle, style: .default) { [weak self] _ in
                self?.presentPhotoLibrary()
            }
        )
        
        addAction(HoundAlertController.Action(title: LocalConstant.cancelActionTitle, style: .cancel, handler: nil))
    }
    
    private func presentCamera() {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            PresentationManager.enqueueBanner(
                title: Constant.Visual.BannerText.noCameraTitle,
                subtitle: nil,
                style: .danger
            )
            return
        }
        
        imagePickerController.sourceType = .camera
        imagePickerController.allowsEditing = true
        imagePickerController.cameraCaptureMode = .photo
        imagePickerController.cameraDevice = .rear
        PresentationManager.enqueueViewController(imagePickerController)
    }
    
    private func presentPhotoLibrary() {
        imagePickerController.sourceType = .photoLibrary
        imagePickerController.allowsEditing = true
        PresentationManager.enqueueViewController(imagePickerController)
    }
}

// MARK: - PresentationQueueExclusive

extension UIImagePickerController: PresentationQueueExclusive {}
