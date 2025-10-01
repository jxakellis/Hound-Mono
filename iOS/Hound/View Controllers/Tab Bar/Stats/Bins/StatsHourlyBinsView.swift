//
//  StatsHourlyBinsView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class StatsHourlyBinsView: HoundView, UITableViewDataSource, UITableViewDelegate {
    // MARK: - Row

    struct Row {
        let title: String
        let count: Int
    }

    // MARK: - View Model

    struct ViewModel {
        let rangeTitle: String
        let rangeDescription: String
        let rows: [Row]
    }

    // MARK: - Local Constant

    private enum LocalConstant {
        enum Layout {
            static let tableRowHeight: CGFloat = 56.0
        }

        enum Style {
            static let emptyMessage = "No logs match this range yet"
        }
    }

    // MARK: - Properties

    var onSelectRange: (() -> Void)?

    private var rows: [Row] = []
    private var maxCount: Int = 0

    private let headerStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraVert
        return stack
    }()
    
    private let rangeButton: HoundButton = {
        let button = HoundButton()
        button.shouldInsetText = true
        button.configuration = .plain()
        button.contentHorizontalAlignment = .leading
        button.setTitleColor(UIColor.systemBlue, for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.secondaryRegularLabel
        button.layer.cornerRadius = Constant.Visual.Layer.defaultCornerRadius
        button.layer.masksToBounds = true
        button.backgroundColor = UIColor.systemGray6
        button.tintColor = UIColor.systemBlue
        button.setImage(UIImage(systemName: "chevron.down"), for: .normal)
        if var configuration = button.configuration {
            configuration.imagePlacement = .trailing
            configuration.imagePadding = Constant.Constraint.Spacing.contentIntraHori
            button.configuration = configuration
        }
        return button
    }()
    
    private let rangeDescriptionLabel: UILabel = {
        let label = UILabel()
        label.font = Constant.Visual.Font.tertiaryRegularLabel
        label.textColor = UIColor.secondaryLabel
        label.numberOfLines = 0
        return label
    }()
    
    private let tableView: HoundTableView = {
        let table = HoundTableView()
        table.separatorStyle = .none
        table.showsVerticalScrollIndicator = false
        table.emptyStateEnabled = true
        table.emptyStateMessage = LocalConstant.Style.emptyMessage
        table.layer.cornerRadius = Constant.Visual.Layer.defaultCornerRadius
        table.layer.masksToBounds = true
        table.contentInset = UIEdgeInsets(
            top: Constant.Constraint.Spacing.absoluteVertInset,
            left: 0.0,
            bottom: Constant.Constraint.Spacing.absoluteVertInset,
            right: 0.0
        )
        return table
    }()
    
    // MARK: - Overrides

    override func addSubViews() {
        super.addSubViews()
        addSubview(headerStack)
        addSubview(tableView)

        headerStack.addArrangedSubview(rangeButton)
        headerStack.addArrangedSubview(rangeDescriptionLabel)
    }
    
    override func setupConstraints() {
        super.setupConstraints()
        
        headerStack.snp.makeConstraints { make in
            make.top.equalToSuperview()
            make.leading.trailing.equalToSuperview()
        }
        
        rangeButton.snp.makeConstraints { make in
            make.height.equalTo(Constant.Constraint.Input.segmentedMaxHeight)
        }
        
        tableView.snp.makeConstraints { make in
            make.top.equalTo(headerStack.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.leading.trailing.bottom.equalToSuperview()
        }
    }

    override func setupGeneratedViews() {
        super.setupGeneratedViews()
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(StatsHourlyBinCell.self, forCellReuseIdentifier: StatsHourlyBinCell.reuseIdentifier)
        rangeButton.addTarget(self, action: #selector(didTapRangeButton), for: .touchUpInside)
    }

    // MARK: - Configuration

    func update(viewModel: ViewModel) {
        rangeButton.setTitle(viewModel.rangeTitle, for: .normal)
        rangeDescriptionLabel.text = viewModel.rangeDescription
        rangeDescriptionLabel.isHidden = viewModel.rangeDescription.isEmpty

        rows = viewModel.rows
        maxCount = viewModel.rows.map(\.count).max() ?? 0
        tableView.reloadData()
    }
    
    func scrollToTop(animated: Bool) {
        tableView.setContentOffset(CGPoint(x: 0.0, y: -tableView.adjustedContentInset.top), animated: animated)
    }

    // MARK: - Accessors

    var rangeButtonView: UIView {
        rangeButton
    }

    // MARK: - Actions
    
    @objc private func didTapRangeButton() {
        onSelectRange?()
    }
    
    // MARK: - UITableViewDataSource
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return rows.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: StatsHourlyBinCell.reuseIdentifier, for: indexPath) as? StatsHourlyBinCell else {
            return UITableViewCell()
        }
        
        let row = rows[indexPath.row]
        cell.configure(title: row.title, count: row.count, maxCount: maxCount)
        return cell
    }
    
    // MARK: - UITableViewDelegate
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return LocalConstant.Layout.tableRowHeight
    }
}


