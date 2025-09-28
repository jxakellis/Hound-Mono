//
//  SettingsLogsVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/1/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class SettingsLogsVC: HoundViewController {
    // MARK: - Elements
    
    private let pageHeaderView: HoundPageSheetHeaderView = {
        let view = HoundPageSheetHeaderView()
        view.pageHeaderLabel.text = "Logs"
        view.isDescriptionEnabled = true
        view.pageDescriptionLabel.text = "Do NOT use Hound's Development Tools unless you are debugging Hound. These actions overwrite local data and can create unstable states"
        return view
    }()
    
    private let logsTextView: HoundTextView = {
        let textView = HoundTextView()
        textView.isEditable = false
        // Allow internal scrolling so the text view frame remains a reasonable size
        textView.isScrollEnabled = true
        textView.font = Constant.Visual.Font.tertiaryRegularLabel
        textView.applyStyle(.borderThinGray)
        return textView
    }()
    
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
        view.addSubview(pageHeaderView)
        view.addSubview(logsTextView)
    }
    
    override func setupConstraints() {
        super.setupConstraints()

        pageHeaderView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.horizontalEdges.equalTo(view.safeAreaLayoutGuide.snp.horizontalEdges)
        }
        
        logsTextView.snp.makeConstraints { make in
            make.top.equalTo(pageHeaderView.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.horizontalEdges.equalTo(view.safeAreaLayoutGuide.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
        }
    }
}

// MARK: - PresentationQueueExclusive

extension SettingsLogsVC: PresentationQueueExclusive {}
