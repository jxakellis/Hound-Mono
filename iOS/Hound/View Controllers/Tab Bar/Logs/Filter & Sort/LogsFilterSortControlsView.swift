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
            static let buttonSpacing = Constant.Constraint.Spacing.contentTightIntraHori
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

        addSubview(filterButton)
        addSubview(sortButton)
    }

    override func setupConstraints() {
        super.setupConstraints()

        sortButton.snp.makeConstraints { make in
            make.trailing.equalToSuperview()
            make.centerY.equalToSuperview()
            make.height.equalToSuperview()
            make.width.equalTo(sortButton.snp.height)
        }

        updateButtonLayout(resetVisible: false)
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

        isResetButtonVisible = shouldShow

        let shouldHideCompletely = hasShownResetButton == false && shouldShow == false

        if shouldHideCompletely {
            resetButton.alpha = LocalConstant.Alpha.hidden
            removeResetButtonIfNeeded()
            updateButtonLayout(resetVisible: false)
            applyInteractivityState()
            return
        }

        let isCurrentlyVisible = resetButton.superview != nil && resetButton.alpha > LocalConstant.Alpha.hidden
        if shouldShow == isCurrentlyVisible {
            applyInteractivityState()
            return
        }

        let shouldAnimate = animated && window != nil

        if shouldShow {
            if shouldAnimate {
                layoutIfNeeded()
            }

            addResetButtonIfNeeded()
            updateButtonLayout(resetVisible: true)

            let showAnimations = {
                self.resetButton.alpha = LocalConstant.Alpha.visible
                self.layoutIfNeeded()
            }

            guard shouldAnimate else {
                resetButton.alpha = LocalConstant.Alpha.visible
                applyInteractivityState()
                return
            }

            resetButton.alpha = LocalConstant.Alpha.hidden
            resetButton.isUserInteractionEnabled = false
            resetButton.isAccessibilityElement = false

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
            guard resetButton.superview != nil else {
                resetButton.alpha = LocalConstant.Alpha.hidden
                resetButton.isUserInteractionEnabled = false
                resetButton.isAccessibilityElement = false
                applyInteractivityState()
                return
            }

            let finalizeHide: () -> Void = { [weak self] in
                guard let self else { return }
                self.resetButton.alpha = LocalConstant.Alpha.hidden
                self.resetButton.isUserInteractionEnabled = false
                self.resetButton.isAccessibilityElement = false
                self.removeResetButtonIfNeeded()
            }

            let hideAnimations = {
                self.resetButton.alpha = LocalConstant.Alpha.hidden
                self.layoutIfNeeded()
            }

            guard shouldAnimate else {
                updateButtonLayout(resetVisible: false)
                hideAnimations()
                finalizeHide()
                applyInteractivityState()
                return
            }

            layoutIfNeeded()
            updateButtonLayout(resetVisible: false)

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

    private func addResetButtonIfNeeded() {
        guard resetButton.superview == nil else { return }

        addSubview(resetButton)

        resetButton.snp.makeConstraints { make in
            make.leading.equalToSuperview()
            make.centerY.equalToSuperview()
            make.height.equalToSuperview()
            make.width.equalTo(resetButton.snp.height)
        }
    }

    private func removeResetButtonIfNeeded() {
        guard resetButton.superview != nil else { return }

        resetButton.alpha = LocalConstant.Alpha.hidden
        resetButton.removeFromSuperview()
    }

    private func updateButtonLayout(resetVisible: Bool) {
        filterButton.snp.remakeConstraints { make in
            if resetVisible {
                make.leading.equalTo(resetButton.snp.trailing).offset(LocalConstant.Layout.buttonSpacing)
            }
            else {
                make.leading.equalToSuperview()
            }

            make.trailing.equalTo(sortButton.snp.leading).offset(-LocalConstant.Layout.buttonSpacing)
            make.centerY.equalToSuperview()
            make.height.equalToSuperview()
            make.width.equalTo(filterButton.snp.height)
        }
    }
}
