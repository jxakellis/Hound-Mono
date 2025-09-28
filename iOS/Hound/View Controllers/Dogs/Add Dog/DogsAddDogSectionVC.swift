//
//  DogsAddDogSectionVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/11/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class DogsAddDogSectionVC: HoundScrollViewController {
    // MARK: - Elements

    private lazy var pageHeaderView: HoundPageSheetHeaderView = {
        let view = HoundPageSheetHeaderView(huggingPriority: 330, compressionResistancePriority: 330)
        return view
    }()

    private var managerView: HoundView?

    // MARK: - Main

    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
        modalPresentationStyle = .pageSheet
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true
    }

    // MARK: - Setup

    func setup(title: String, managerView: HoundView) {
        pageHeaderView.pageHeaderLabel.text = title
        managerView.removeFromSuperview()
        self.managerView = managerView
    }

    // MARK: - Setup Elements

    override func addSubViews() {
        super.addSubViews()
        guard let managerView else { return }
        containerView.addSubview(pageHeaderView)
        containerView.addSubview(managerView)
    }

    override func setupConstraints() {
        super.setupConstraints()
        guard let managerView else { return }

        pageHeaderView.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.top)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges)
        }

        managerView.snp.makeConstraints { make in
            make.top.equalTo(pageHeaderView.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges)
            make.bottom.equalTo(containerView.snp.bottom)
        }
    }
}

// MARK: - PresentationQueueExclusive

extension DogsAddDogSectionVC: PresentationQueueExclusive {}
