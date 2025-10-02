//
//  LogsFilterSortControlsView.swift
//  Hound
//
//  Created by Jonathan Xakellis on 10/2/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol LogsFilterSortControlsViewDelegate: LogsFilterDelegate, LogsSortDelegate {
    func logsFilterSortControlsViewCurrentFilter(_ view: LogsFilterSortControlsView) -> LogsFilter
    func logsFilterSortControlsViewCurrentSort(_ view: LogsFilterSortControlsView) -> LogsSort
}

final class LogsFilterSortControlsView: UIView {
    weak var delegate: LogsFilterSortControlsViewDelegate?

    var filterConfiguration: LogsFilterConfiguration = .chronological
    var sortConfiguration: LogsSortConfiguration = .default

    private var hasShownResetButton: Bool = false
    private var isResetButtonVisible: Bool = false

    private let stackView: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.distribution = .fill
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraHori
        stack.setContentHuggingPriority(.required, for: .horizontal)
        stack.setContentHuggingPriority(.required, for: .vertical)
        stack.setContentCompressionResistancePriority(.required, for: .horizontal)
        stack.setContentCompressionResistancePriority(.required, for: .vertical)
        return stack
    }()

    private lazy var resetButton: HoundButton = {
        let button = HoundButton(huggingPriority: 230, compressionResistancePriority: 230)
        button.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemRed, backgroundCircleTintColor: .secondarySystemBackground))
        button.alpha = 0.0
        button.isUserInteractionEnabled = false
        button.isAccessibilityElement = false
        button.addTarget(self, action: #selector(didTapReset), for: .touchUpInside)
        return button
    }()

    private lazy var filterButton: HoundButton = {
        let button = HoundButton(huggingPriority: 240, compressionResistancePriority: 240)
        button.setImage(UIImage(systemName: "line.3.horizontal.decrease.circle.fill"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .secondarySystemBackground))
        button.addTarget(self, action: #selector(didTapFilter), for: .touchUpInside)
        return button
    }()

    private lazy var sortButton: HoundButton = {
        let button = HoundButton(huggingPriority: 240, compressionResistancePriority: 240)
        button.setImage(UIImage(systemName: "arrow.down.circle.fill"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .secondarySystemBackground))
        button.addTarget(self, action: #selector(didTapSort), for: .touchUpInside)
        return button
    }()

    private weak var presentedFilterController: LogsFilterVC?
    private weak var presentedSortController: LogsSortVC?

    override init(frame: CGRect) {
        super.init(frame: frame)
        translatesAutoresizingMaskIntoConstraints = false
        setContentHuggingPriority(.required, for: .horizontal)
        setContentHuggingPriority(.required, for: .vertical)
        setContentCompressionResistancePriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .vertical)
        setupViewHierarchy()
        applyInteractivityState()
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    func updateConfigurations(
        filterConfiguration: LogsFilterConfiguration,
        sortConfiguration: LogsSortConfiguration
    ) {
        self.filterConfiguration = filterConfiguration
        self.sortConfiguration = sortConfiguration
    }

    override var isUserInteractionEnabled: Bool {
        didSet {
            applyInteractivityState()
        }
    }

    func applyState(filter: LogsFilter, sort: LogsSort, animated: Bool) {
        updateFilterBadge(filter: filter, animated: animated)
        updateSortState(sort: sort, animated: animated)
        updateResetVisibility(filter: filter, sort: sort, animated: animated)
    }

    private func setupViewHierarchy() {
        addSubview(stackView)
        stackView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        stackView.addArrangedSubview(resetButton)
        stackView.addArrangedSubview(filterButton)
        stackView.addArrangedSubview(sortButton)

        [resetButton, filterButton, sortButton].forEach { button in
            button.snp.makeConstraints { make in
                make.height.equalTo(self.snp.height)
                make.width.equalTo(button.snp.height)
            }
        }
    }

    private func updateFilterBadge(filter: LogsFilter, animated: Bool) {
        let animations = {
            self.filterButton.badgeVisible = filter.hasActiveFilter
            self.filterButton.badgeValue = filter.numActiveFilters
        }

        guard animated else {
            animations()
            return
        }

        UIView.transition(
            with: filterButton,
            duration: Constant.Visual.Animation.selectSingleElement,
            options: .transitionCrossDissolve,
            animations: animations,
            completion: nil
        )
    }

    private func updateSortState(sort: LogsSort, animated: Bool) {
        let animations = {
            if sort.sortDirection == .descending {
                self.sortButton.imageView?.transform = .identity
            }
            else {
                self.sortButton.imageView?.transform = CGAffineTransform(rotationAngle: .pi)
            }
            self.sortButton.badgeVisible = sort.hasActiveSort
        }

        guard animated else {
            animations()
            return
        }

        UIView.transition(
            with: sortButton,
            duration: Constant.Visual.Animation.selectSingleElement,
            options: .transitionCrossDissolve,
            animations: animations,
            completion: nil
        )
    }

    private func updateResetVisibility(filter: LogsFilter, sort: LogsSort, animated: Bool) {
        let shouldShow = filter.hasActiveFilter || sort.hasActiveSort

        if shouldShow {
            hasShownResetButton = true
        }

        let shouldHideCompletely = hasShownResetButton == false && shouldShow == false
        resetButton.isHidden = shouldHideCompletely

        isResetButtonVisible = shouldShow

        let isVisible = resetButton.alpha > 0.0
        guard shouldShow != isVisible else {
            resetButton.isUserInteractionEnabled = shouldShow && isUserInteractionEnabled
            resetButton.isAccessibilityElement = shouldShow && isUserInteractionEnabled
            applyInteractivityState()
            invalidateIntrinsicContentSize()
            return
        }

        let shouldAnimate = animated && window != nil

        if shouldShow {
            resetButton.isHidden = false
            resetButton.isUserInteractionEnabled = isUserInteractionEnabled
            resetButton.isAccessibilityElement = isUserInteractionEnabled
            invalidateIntrinsicContentSize()

            if shouldAnimate {
                resetButton.alpha = 0.0
                UIView.animate(
                    withDuration: Constant.Visual.Animation.moveMultipleElements,
                    delay: 0.0,
                    usingSpringWithDamping: Constant.Visual.Animation.defaultSpringDamping,
                    initialSpringVelocity: Constant.Visual.Animation.defaultSpringVelocity,
                    options: [.curveEaseInOut, .beginFromCurrentState, .allowUserInteraction],
                    animations: {
                        self.resetButton.alpha = 1.0
                    },
                    completion: { _ in
                        self.applyInteractivityState()
                        self.invalidateIntrinsicContentSize()
                    }
                )
            }
            else {
                resetButton.alpha = 1.0
            }
        }
        else {
            let finalizeHide = {
                self.resetButton.isUserInteractionEnabled = false
                self.resetButton.isAccessibilityElement = false
            }

            if shouldAnimate {
                UIView.animate(
                    withDuration: Constant.Visual.Animation.moveMultipleElements,
                    delay: 0.0,
                    usingSpringWithDamping: Constant.Visual.Animation.defaultSpringDamping,
                    initialSpringVelocity: Constant.Visual.Animation.defaultSpringVelocity,
                    options: [.curveEaseInOut, .beginFromCurrentState, .allowUserInteraction],
                    animations: {
                        self.resetButton.alpha = 0.0
                    },
                    completion: { _ in
                        finalizeHide()
                        self.applyInteractivityState()
                        self.invalidateIntrinsicContentSize()
                    }
                )
            }
            else {
                resetButton.alpha = 0.0
                finalizeHide()
            }
        }

        if shouldAnimate == false {
            applyInteractivityState()
            invalidateIntrinsicContentSize()
        }
    }

    @objc private func didTapFilter() {
        guard presentedFilterController == nil else { return }
        guard let delegate else { return }

        let currentFilter = delegate.logsFilterSortControlsViewCurrentFilter(self)
        let filterForEditing = filterConfiguration.sanitizedCopy(from: currentFilter)

        let controller = LogsFilterVC()
        controller.setup(delegate: delegate, filter: filterForEditing, configuration: filterConfiguration)
        presentedFilterController = controller
        PresentationManager.enqueueViewController(controller)
    }

    @objc private func didTapSort() {
        guard presentedSortController == nil else { return }
        guard let delegate else { return }

        let currentSort = delegate.logsFilterSortControlsViewCurrentSort(self)
        let sortForEditing = sortConfiguration.sanitizedCopy(from: currentSort)

        let controller = LogsSortVC()
        controller.setup(delegate: delegate, sort: sortForEditing, configuration: sortConfiguration)
        presentedSortController = controller
        PresentationManager.enqueueViewController(controller)
    }

    @objc private func didTapReset() {
        guard let delegate else { return }

        let filter = delegate.logsFilterSortControlsViewCurrentFilter(self)
        filter.reset()
        filterConfiguration.apply(to: filter)
        delegate.didUpdateLogsFilter(logsFilter: filter)

        let sort = delegate.logsFilterSortControlsViewCurrentSort(self)
        sort.reset()
        sortConfiguration.apply(to: sort)
        delegate.didUpdateLogsSort(logsSort: sort)
    }

    private func applyInteractivityState() {
        let canInteract = isUserInteractionEnabled
        filterButton.isEnabled = canInteract
        sortButton.isEnabled = canInteract

        let resetCanInteract = isResetButtonVisible && canInteract
        if resetCanInteract == false {
            resetButton.isUserInteractionEnabled = false
            resetButton.isAccessibilityElement = false
        }
        else {
            resetButton.isUserInteractionEnabled = true
            resetButton.isAccessibilityElement = true
        }
    }

    override var intrinsicContentSize: CGSize {
        let visibleButtonCount = stackView.arrangedSubviews
            .filter { $0.isHidden == false }
            .count

        guard visibleButtonCount > 0 else {
            return CGSize(width: 0.0, height: UIView.noIntrinsicMetric)
        }

        let baseDimension = Constant.Constraint.Button.regularMaxHeight
        let totalSpacing = stackView.spacing * CGFloat(max(visibleButtonCount - 1, 0))
        let width = (CGFloat(visibleButtonCount) * baseDimension) + totalSpacing

        return CGSize(width: width, height: UIView.noIntrinsicMetric)
    }
}
