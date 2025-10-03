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

final class LogsFilterSortControlsView: HoundView {
    // MARK: - Local

    private enum LocalConstant {
        enum Layout {
            static let stackSpacing = Constant.Constraint.Spacing.contentTightIntraHori
        }

        enum Priority {
            static let reset: Float = 230
            static let control: Float = 240
        }

        enum Alpha {
            static let hidden: CGFloat = 0.0
            static let visible: CGFloat = 1.0
        }

        enum Animation {
            static let transitionOptions: UIView.AnimationOptions = [
                .transitionCrossDissolve,
                .allowAnimatedContent
            ]
            static let springOptions: UIView.AnimationOptions = [
                .curveEaseInOut,
                .beginFromCurrentState,
                .allowUserInteraction
            ]
        }
    }

    // MARK: - Delegate

    weak var delegate: LogsFilterSortControlsViewDelegate?

    // MARK: - Configuration

    var filterConfiguration: LogsFilterConfiguration = .chronological
    var sortConfiguration: LogsSortConfiguration = .default

    // MARK: - Properties

    private var hasShownResetButton: Bool = false
    private var isResetButtonVisible: Bool = false

    // MARK: - Elements

    private let stackView: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.distribution = .fill
        stack.spacing = LocalConstant.Layout.stackSpacing
        stack.setContentHuggingPriority(.required, for: .horizontal)
        stack.setContentHuggingPriority(.required, for: .vertical)
        stack.setContentCompressionResistancePriority(.required, for: .horizontal)
        stack.setContentCompressionResistancePriority(.required, for: .vertical)
        return stack
    }()

    private lazy var resetButton: HoundButton = {
        let button = HoundButton(
            huggingPriority: LocalConstant.Priority.reset,
            compressionResistancePriority: LocalConstant.Priority.reset
        )
        button.staticCornerRadius = nil
        button.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemRed, backgroundCircleTintColor: .secondarySystemBackground))
        button.alpha = LocalConstant.Alpha.hidden
        button.isUserInteractionEnabled = false
        button.isAccessibilityElement = false
        button.addTarget(self, action: #selector(didTapReset), for: .touchUpInside)
        return button
    }()

    private lazy var filterButton: HoundButton = {
        let button = HoundButton(
            huggingPriority: LocalConstant.Priority.control,
            compressionResistancePriority: LocalConstant.Priority.control
        )
        button.staticCornerRadius = nil
        button.setImage(UIImage(systemName: "line.3.horizontal.decrease.circle.fill"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .secondarySystemBackground))
        button.addTarget(self, action: #selector(didTapFilter), for: .touchUpInside)
        return button
    }()

    private lazy var sortButton: HoundButton = {
        let button = HoundButton(
            huggingPriority: LocalConstant.Priority.control,
            compressionResistancePriority: LocalConstant.Priority.control
        )
        button.staticCornerRadius = nil
        button.setImage(UIImage(systemName: "arrow.down.circle.fill"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .secondarySystemBackground))
        button.addTarget(self, action: #selector(didTapSort), for: .touchUpInside)
        return button
    }()

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        setContentHuggingPriority(.required, for: .horizontal)
        setContentHuggingPriority(.required, for: .vertical)
        setContentCompressionResistancePriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .vertical)

        super.setupGeneratedViews()

        applyInteractivityState()
    }

    override func addSubViews() {
        super.addSubViews()

        addSubview(stackView)

        stackView.addArrangedSubview(resetButton)
        stackView.addArrangedSubview(filterButton)
        stackView.addArrangedSubview(sortButton)
    }

    override func setupConstraints() {
        super.setupConstraints()

        stackView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        [resetButton, filterButton, sortButton].forEach { button in
            button.snp.makeConstraints { make in
                make.height.equalToSuperview()
                make.width.equalTo(button.snp.height)
            }
        }
    }

    // MARK: - Configuration

    func updateConfigurations(
        filterConfiguration: LogsFilterConfiguration,
        sortConfiguration: LogsSortConfiguration
    ) {
        self.filterConfiguration = filterConfiguration
        self.sortConfiguration = sortConfiguration
    }

    // MARK: - Overrides

    override var isUserInteractionEnabled: Bool {
        didSet {
            applyInteractivityState()
        }
    }

    // MARK: - State

    func applyState(filter: LogsFilter, sort: LogsSort, animated: Bool) {
        updateFilterBadge(filter: filter, animated: animated)
        updateSortState(sort: sort, animated: animated)
        updateResetVisibility(filter: filter, sort: sort, animated: animated)
    }

    // MARK: - Actions

    @objc private func didTapFilter() {
        guard let delegate else { return }

        let currentFilter = delegate.logsFilterSortControlsViewCurrentFilter(self)
        let filterForEditing = filterConfiguration.sanitizedCopy(from: currentFilter)

        let controller = LogsFilterVC()
        controller.setup(delegate: delegate, filter: filterForEditing, configuration: filterConfiguration)
        PresentationManager.enqueueViewController(controller)
    }

    @objc private func didTapSort() {
        guard let delegate else { return }

        let currentSort = delegate.logsFilterSortControlsViewCurrentSort(self)
        let sortForEditing = sortConfiguration.sanitizedCopy(from: currentSort)

        let controller = LogsSortVC()
        controller.setup(delegate: delegate, sort: sortForEditing, configuration: sortConfiguration)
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

    // MARK: - Helpers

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
            options: LocalConstant.Animation.transitionOptions,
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
            options: LocalConstant.Animation.transitionOptions,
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

        let isVisible = resetButton.alpha > LocalConstant.Alpha.hidden
        guard shouldShow != isVisible else {
            resetButton.isUserInteractionEnabled = shouldShow && isUserInteractionEnabled
            resetButton.isAccessibilityElement = shouldShow && isUserInteractionEnabled
            applyInteractivityState()
            return
        }

        let shouldAnimate = animated && window != nil

        if shouldShow {
            resetButton.isHidden = false
            resetButton.isUserInteractionEnabled = isUserInteractionEnabled
            resetButton.isAccessibilityElement = isUserInteractionEnabled

            let showAnimations = {
                self.resetButton.alpha = LocalConstant.Alpha.visible
            }

            guard shouldAnimate else {
                showAnimations()
                applyInteractivityState()
                return
            }

            resetButton.alpha = LocalConstant.Alpha.hidden
            UIView.animate(
                withDuration: Constant.Visual.Animation.moveMultipleElements,
                delay: 0.0,
                usingSpringWithDamping: Constant.Visual.Animation.defaultSpringDamping,
                initialSpringVelocity: Constant.Visual.Animation.defaultSpringVelocity,
                options: LocalConstant.Animation.springOptions,
                animations: showAnimations,
                completion: { [weak self] _ in
                    self?.applyInteractivityState()
                }
            )
        }
        else {
            let finalizeHide: () -> Void = { [weak self] in
                guard let self else { return }
                self.resetButton.isUserInteractionEnabled = false
                self.resetButton.isAccessibilityElement = false
            }

            let hideAnimations = {
                self.resetButton.alpha = LocalConstant.Alpha.hidden
            }

            guard shouldAnimate else {
                hideAnimations()
                finalizeHide()
                applyInteractivityState()
                return
            }

            UIView.animate(
                withDuration: Constant.Visual.Animation.moveMultipleElements,
                delay: 0.0,
                usingSpringWithDamping: Constant.Visual.Animation.defaultSpringDamping,
                initialSpringVelocity: Constant.Visual.Animation.defaultSpringVelocity,
                options: LocalConstant.Animation.springOptions,
                animations: hideAnimations,
                completion: { [weak self] _ in
                    finalizeHide()
                    self?.applyInteractivityState()
                }
            )
        }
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
}
