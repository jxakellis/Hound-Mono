//
//  UIImageExtension.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/30/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

extension UIImage {
    func isEqualToImage(image: UIImage) -> Bool {
        let data1 = pngData()
        let data2 = image.pngData()
        return data1 == data2
    }
}
