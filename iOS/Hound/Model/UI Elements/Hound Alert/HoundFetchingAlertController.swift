//
//  HoundFetchingAlertController.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class FetchingInformationAlertController: HoundAlertController {

    // MARK: - Elements

    private let spinner: UIActivityIndicatorView = {
        let v = UIActivityIndicatorView(style: .medium)
        v.translatesAutoresizingMaskIntoConstraints = false
        v.hidesWhenStopped = true
        return v
    }()

    // MARK: - Init

    init() {
        super.init(title: "Fetching Information...", message: nil, preferredStyle: .alert)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        fatalError("NIB/Storyboard is not supported")
    }

    // MARK: - Setup

    override func setupGeneratedViews() {
        super.setupGeneratedViews()
        spinner.startAnimating()
    }

    override func addSubViews() {
        super.addSubViews()
        view.addSubview(spinner)
    }

    override func setupConstraints() {
        super.setupConstraints()
        
        view.snp.makeConstraints { make in
            make.height.equalTo(90)
        }
        
        spinner.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.bottom.equalToSuperview().inset(20)
        }
    }
}
