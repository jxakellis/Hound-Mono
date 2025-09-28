//
//  HoundFetchingAlertController.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class HoundFetchingAlertController: HoundAlertController {

    // MARK: - Elements

    private let spinner: UIActivityIndicatorView = {
        let v = UIActivityIndicatorView(style: .large)
        v.hidesWhenStopped = true
        return v
    }()

    // MARK: - Init

    init() {
        super.init(title: "Fetching Information", message: nil)
        addView(spinner)
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        spinner.startAnimating()
    }
}

// MARK: - PresentationQueueExclusive

extension HoundFetchingAlertController: PresentationQueueExclusive {}
