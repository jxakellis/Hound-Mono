//
//  StatsDailyCountsView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/30/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class StatsDailyCountsView: HoundView, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    // MARK: - View Model

    struct ViewModel {
        let breakdowns: [StatsDailyBreakdown]
        let displayTimeZone: TimeZone
    }

    // MARK: - Local Constant

    enum LocalConstant {
        enum Layout {
            static let barHeight: CGFloat = 180.0
            static let itemWidth: CGFloat = 72.0
        }

        enum Style {
            static let emptyMessage = "No logs recorded yet"
        }
    }

    // MARK: - Properties

    private var viewModel = ViewModel(breakdowns: [], displayTimeZone: UserConfiguration.timeZone)
    private var currentMaxVisibleCount: Int = 0

    private lazy var collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumInteritemSpacing = 0.0
        layout.minimumLineSpacing = Constant.Constraint.Spacing.contentIntraHori
        
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = UIColor.clear
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.alwaysBounceHorizontal = true
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.contentInset = UIEdgeInsets(
            top: 0.0,
            left: Constant.Constraint.Spacing.absoluteHoriInset,
            bottom: 0.0,
            right: Constant.Constraint.Spacing.absoluteHoriInset
        )
        collectionView.register(StatsDailyBarCell.self, forCellWithReuseIdentifier: StatsDailyBarCell.reuseIdentifier)
        return collectionView
    }()
    
    private let noDataLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .center
        label.font = Constant.Visual.Font.secondaryRegularLabel
        label.textColor = UIColor.secondaryLabel
        label.text = LocalConstant.Style.emptyMessage
        label.numberOfLines = 0
        label.isHidden = true
        return label
    }()
    
    // MARK: - Configuration

    func update(viewModel: ViewModel) {
        self.viewModel = viewModel
        currentMaxVisibleCount = 0
        collectionView.reloadData()
        
        let hasData = viewModel.breakdowns.contains(where: { $0.totalCount > 0 })
        noDataLabel.isHidden = hasData
        
        DispatchQueue.main.async { [weak self] in
            self?.recalculateVisibleMaximum()
        }
    }
    
    func scrollToLatestDay(animated: Bool) {
        guard viewModel.breakdowns.isEmpty == false else { return }
        let indexPath = IndexPath(item: viewModel.breakdowns.count - 1, section: 0)
        DispatchQueue.main.async { [weak self] in
            self?.collectionView.scrollToItem(at: indexPath, at: .right, animated: animated)
            self?.recalculateVisibleMaximum()
        }
    }

    // MARK: - Overrides

    override func addSubViews() {
        super.addSubViews()
        addSubview(collectionView)
        addSubview(noDataLabel)
    }
    
    override func setupConstraints() {
        super.setupConstraints()
        
        collectionView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
            make.height.equalTo(LocalConstant.Layout.barHeight + Constant.Constraint.Spacing.contentTallIntraVert)
        }
        
        noDataLabel.snp.makeConstraints { make in
            make.center.equalToSuperview()
            make.leading.greaterThanOrEqualToSuperview().inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }
    }

    // MARK: - UICollectionViewDataSource

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return viewModel.breakdowns.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: StatsDailyBarCell.reuseIdentifier, for: indexPath) as? StatsDailyBarCell else {
            return UICollectionViewCell()
        }
        
        let breakdown = viewModel.breakdowns[indexPath.item]
        let appliedMaximum = max(currentMaxVisibleCount, breakdown.totalCount)
        cell.configure(
            breakdown: breakdown,
            displayTimeZone: viewModel.displayTimeZone,
            maxVisibleTotal: appliedMaximum
        )
        return cell
    }

    // MARK: - UICollectionViewDelegateFlowLayout
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let height = max(collectionView.bounds.height, LocalConstant.Layout.barHeight + Constant.Constraint.Spacing.contentTallIntraVert)
        return CGSize(width: LocalConstant.Layout.itemWidth, height: height)
    }
    
    func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        recalculateVisibleMaximum()
    }
    
    func collectionView(_ collectionView: UICollectionView, didEndDisplaying cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        recalculateVisibleMaximum()
    }

    // MARK: - UIScrollViewDelegate
    
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        recalculateVisibleMaximum()
    }
    
    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        recalculateVisibleMaximum()
    }
    
    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        guard decelerate == false else { return }
        recalculateVisibleMaximum()
    }

    // MARK: - Helpers
    
    private func recalculateVisibleMaximum() {
        let visibleIndexPaths = collectionView.indexPathsForVisibleItems
        guard visibleIndexPaths.isEmpty == false else { return }
        
        let maxCount = visibleIndexPaths
            .compactMap { indexPath -> Int? in
                guard indexPath.item < viewModel.breakdowns.count else { return nil }
                return viewModel.breakdowns[indexPath.item].totalCount
            }
            .max() ?? 0
        
        currentMaxVisibleCount = maxCount
        
        for indexPath in visibleIndexPaths {
            guard indexPath.item < viewModel.breakdowns.count,
                  let cell = collectionView.cellForItem(at: indexPath) as? StatsDailyBarCell
            else {
                continue
            }
            cell.updateMaximum(totalCount: currentMaxVisibleCount)
        }
    }
}




