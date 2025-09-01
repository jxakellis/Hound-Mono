//
//  SettingsLogsVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/1/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class SettingsLogsVC: HoundScrollViewController {
    // MARK: - Elements

    private let pageHeaderView: HoundPageSheetHeaderView = {
        let view = HoundPageSheetHeaderView()
        view.pageHeaderLabel.text = "Logs"
        return view
    }()

    private let logsTextView: HoundTextView = {
        let textView = HoundTextView()
        textView.isEditable = false
        textView.isScrollEnabled = false
        textView.font = Constant.Visual.Font.tertiaryRegularLabel
        textView.applyStyle(.borderThinGray)
        return textView
    }()

    // MARK: - Main

    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
        modalPresentationStyle = .pageSheet
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        fatalError("NIB/Storyboard is not supported")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true
        logsTextView.text = HoundLogger.logs.joined(separator: "\n")
        NotificationCenter.default.addObserver(self, selector: #selector(didAddLog(_:)), name: .didAddHoundLog, object: nil)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func didAddLog(_: Notification) {
        logsTextView.text = HoundLogger.logs.joined(separator: "\n")
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBackground
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        containerView.addSubview(pageHeaderView)
        containerView.addSubview(logsTextView)
    }

    override func setupConstraints() {
        super.setupConstraints()

        pageHeaderView.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.top)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges)
        }
        
        logsTextView.snp.makeConstraints { make in
            make.top.equalTo(pageHeaderView.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(containerView.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
        }
    }
}
