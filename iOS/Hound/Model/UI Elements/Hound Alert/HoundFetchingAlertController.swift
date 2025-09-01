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
        let v = UIActivityIndicatorView(style: .medium)
        v.hidesWhenStopped = true
        return v
    }()

    // MARK: - Init

    init() {
        super.init(title: "Fetching Information", message: nil)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        fatalError("NIB/Storyboard is not supported")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        // TODO BUG this spinner is never added before views have already been constructed
        addView(spinner)
        spinner.startAnimating()
    }
}
