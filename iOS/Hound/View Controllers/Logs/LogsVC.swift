//
//  LogsVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 4/17/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol LogsVCDelegate: AnyObject {
    func didUpdateDogManager(sender: Sender, dogManager: DogManager)
}

private final class LogsTopControlsVisibilityController {
    struct Elements {
        weak var addLogButton: HoundButton?
        weak var topControlsStackView: HoundStackView?
        weak var timelineView: LogsTimelineSelectorView?
    }

    private let interactiveThreshold: CGFloat
    private let minimumFadeDistance: CGFloat
    private let elements: Elements

    private(set) var normalizedOffset: CGFloat = 0.0
    private(set) var fadeDistance: CGFloat
    private var currentAlpha: CGFloat = 1.0
    private var isTimelineEligible: Bool = false
    private var isTimelineAlphaSuspended: Bool = false

    init(elements: Elements, interactiveThreshold: CGFloat, minimumFadeDistance: CGFloat) {
        self.elements = elements
        self.interactiveThreshold = interactiveThreshold
        self.minimumFadeDistance = minimumFadeDistance
        fadeDistance = minimumFadeDistance
    }

    func handleScroll(normalizedOffset newOffset: CGFloat) {
        normalizedOffset = max(newOffset, 0.0)
        applyResolvedAlpha()
    }

    func resetNormalizedOffset() {
        normalizedOffset = 0.0
        applyResolvedAlpha()
    }

    func resolvedAlpha(normalizedOffset: CGFloat, fadeDistance: CGFloat) -> CGFloat {
        let clampedDistance = max(fadeDistance, minimumFadeDistance)
        let clampedOffset = max(normalizedOffset, 0.0)
        let progress = min(clampedOffset / clampedDistance, 1.0)
        return 1.0 - progress
    }

    func applyAlphaDuringAnimation(_ alpha: CGFloat) {
        currentAlpha = max(min(alpha, 1.0), 0.0)
        applyCurrentAlpha()
    }

    func commitState(normalizedOffset newOffset: CGFloat, fadeDistance newFadeDistance: CGFloat) {
        fadeDistance = max(newFadeDistance, minimumFadeDistance)
        normalizedOffset = max(newOffset, 0.0)
        applyResolvedAlpha()
    }

    func refresh() {
        applyCurrentAlpha()
    }

    func setTimelineEligibility(_ isEligible: Bool) {
        isTimelineEligible = isEligible
        applyCurrentAlpha()
    }

    func setTimelineAlphaManagementSuspended(_ isSuspended: Bool) {
        isTimelineAlphaSuspended = isSuspended
        guard isSuspended == false else { return }
        applyCurrentAlpha()
    }

    private func applyResolvedAlpha() {
        currentAlpha = resolvedAlpha(normalizedOffset: normalizedOffset, fadeDistance: fadeDistance)
        applyCurrentAlpha()
    }

    private func applyCurrentAlpha() {
        let resolvedAlpha = currentAlpha
        let isInteractive = resolvedAlpha > interactiveThreshold

        if let addButton = elements.addLogButton {
            addButton.alpha = resolvedAlpha
            addButton.isUserInteractionEnabled = isInteractive && addButton.isHidden == false
        }

        if let controlsStack = elements.topControlsStackView {
            controlsStack.alpha = resolvedAlpha
            controlsStack.isUserInteractionEnabled = isInteractive
        }

        guard let timelineView = elements.timelineView else { return }

        let shouldEnableTimelineInteraction = isTimelineEligible && isInteractive && timelineView.isHidden == false
        timelineView.isUserInteractionEnabled = shouldEnableTimelineInteraction

        guard isTimelineAlphaSuspended == false else { return }

        if isTimelineEligible {
            timelineView.alpha = resolvedAlpha
        }
        else {
            timelineView.alpha = 0.0
        }
    }
}

final class LogsVC: HoundViewController,
                    LogsTableVCDelegate,
                    LogsAddLogDelegate,
                    LogsFilterDelegate, LogsSortDelegate {
    private enum LocalConstant {
        enum Layout {
            static let tableViewTopPadding = Constant.Constraint.Spacing.absoluteVertInset
            static let tableViewBottomPadding = Constant.Constraint.Spacing.absoluteVertInset
            static let noLogsVerticalPadding = Constant.Constraint.Spacing.absoluteVertInset
            static let timelineTopSpacing = Constant.Constraint.Spacing.contentIntraVert
        }

        enum Alpha {
            static let minimumFadeDistance: CGFloat = 1.0
            static let interactiveThreshold: CGFloat = 0.05
        }

        enum Animation {
            static let timelineAppearScale: CGFloat = 0.9
            static let timelineDisappearScale: CGFloat = 0.9
        }
    }

    private enum SelectedDateUpdateSource {
        case timeline
        case external
    }
    
    // MARK: - UIGestureRecognizerDelegate
    
    /// Allow multiple gesture recognizers to be recognized at once
    override func gestureRecognizer(_: UIGestureRecognizer,
                                    shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool {
        return true
    }
    
    // MARK: - LogsAddLogDelegate & LogsTableVCDelegate
    
    /// Called when the dogManager is updated from add-log or table view
    func didUpdateDogManager(sender: Sender, dogManager: DogManager) {
        setDogManager(sender: sender, dogManager: dogManager)
    }
    
    // MARK: - LogsTableVCDelegate
    
    /// Called when a log is selected in the table view
    func didSelectLog(dogUUID: UUID, log: Log) {
        let vc = LogsAddLogVC()
        logsAddLogViewController = vc
        vc.setup(
            delegate: self,
            dogManager: dogManager,
            dogUUIDToUpdate: dogUUID,
            logToUpdate: log
        )
        PresentationManager.enqueueViewController(vc)
    }
    
    /// Show or hide the “No logs recorded” label, and update its text based on dog count
    func shouldUpdateNoLogsRecorded(isHidden: Bool) {
        noLogsRecordedLabel.isHidden = isHidden
        updateCreateDogHintBubbleVisibility()
        guard !dogManager.dogs.isEmpty else {
            noLogsRecordedLabel.text = "No logs created yet!\n\nTry creating a pet and adding some logs to it..."
            return
        }
        
        if logsTableViewController.logsFilter.hasActiveFilter, familyHasAtLeastOneLog {
            noLogsRecordedLabel.text = "No logs found with the current filter!\n\nTry changing or clearing it..."
        }
        else if displayMode != .chronological {
            let formattedDay = selectedDate.houndFormatted(.template("EEEE, MMM d"), displayTimeZone: UserConfiguration.timeZone)
            noLogsRecordedLabel.text = "No logs recorded on \(formattedDay).\n\nTry choosing a different day..."
        }
        else if dogManager.dogs.count == 1, let dog = dogManager.dogs.first {
            noLogsRecordedLabel.text = "No logs created yet!\n\nTry adding some to \(dog.dogName)..."
        }
        else {
            noLogsRecordedLabel.text = "No logs created yet!\n\nTry adding some to one of your pets..."
        }
        
        view.setNeedsLayout()
    }

    func logsTableViewController(_ controller: LogsTableVC, didScrollWithNormalizedOffset normalizedOffset: CGFloat) {
        topControlsVisibilityController.handleScroll(normalizedOffset: normalizedOffset)
    }
    
    func updateFilterLogsButton() {
        refreshTopControlVisibility(animated: false)
    }

    private func refreshTopControlVisibility(animated: Bool) {
        addLogButton.isHidden = dogManager.dogs.isEmpty

        let hasLogs = familyHasAtLeastOneLog
        filterLogsButton.isHidden = !hasLogs
        sortLogsButton.isHidden = !hasLogs

        updateResetFilterAndSortButton(animated: animated)
        updateRecordingIndicatorButtonVisibility()

        topControlsVisibilityController.refresh()
    }

    func updateResetFilterAndSortButton(animated: Bool = false) {
        let shouldShow = familyHasAtLeastOneLog &&
            (logsTableViewController.logsFilter.hasActiveFilter || logsTableViewController.logsSort.hasActiveSort)

        if shouldShow {
            hasShownResetFilterAndSortButton = true
        }

        let shouldHideViewCompletely = familyHasAtLeastOneLog == false ||
            (hasShownResetFilterAndSortButton == false && shouldShow == false)
        resetFilterAndSortButton.isHidden = shouldHideViewCompletely

        let isCurrentlyVisible = resetFilterAndSortButton.alpha > 0.0

        guard shouldShow != isCurrentlyVisible else {
            resetFilterAndSortButton.isUserInteractionEnabled = shouldShow
            resetFilterAndSortButton.isAccessibilityElement = shouldShow
            return
        }

        let shouldAnimate = animated && viewIfLoaded?.window != nil

        if shouldShow {
            let performShow = {
                self.resetFilterAndSortButton.alpha = 1.0
            }

            resetFilterAndSortButton.isHidden = false
            resetFilterAndSortButton.alpha = shouldAnimate ? 0.0 : 1.0
            resetFilterAndSortButton.isUserInteractionEnabled = true
            resetFilterAndSortButton.isAccessibilityElement = true

            guard shouldAnimate else { return }

            UIView.animate(
                withDuration: Constant.Visual.Animation.moveMultipleElements,
                delay: 0.0,
                usingSpringWithDamping: Constant.Visual.Animation.defaultSpringDamping,
                initialSpringVelocity: Constant.Visual.Animation.defaultSpringVelocity,
                options: [.curveEaseInOut, .beginFromCurrentState, .allowUserInteraction],
                animations: performShow,
                completion: nil
            )
        }
        else {
            let performHide = {
                self.resetFilterAndSortButton.alpha = 0.0
            }

            let finalizeHide = {
                self.resetFilterAndSortButton.isUserInteractionEnabled = false
                self.resetFilterAndSortButton.isAccessibilityElement = false
            }

            guard shouldAnimate else {
                performHide()
                finalizeHide()
                return
            }

            UIView.animate(
                withDuration: Constant.Visual.Animation.moveMultipleElements,
                delay: 0.0,
                usingSpringWithDamping: Constant.Visual.Animation.defaultSpringDamping,
                initialSpringVelocity: Constant.Visual.Animation.defaultSpringVelocity,
                options: [.curveEaseInOut, .beginFromCurrentState, .allowUserInteraction],
                animations: performHide,
                completion: { _ in
                    finalizeHide()
                }
            )
        }
    }

    private func updateRecordingIndicatorButtonVisibility() {
        let shouldShow = LiveActivityManager.shared.isActive
        recordingIndicatorButton.isHidden = !shouldShow
        recordingIndicatorButton.isUserInteractionEnabled = shouldShow
    }
    
    private var shouldResetTableViewContentOffsetOnNextLayout: Bool = false
    private var shouldAnimateNextTableViewLayoutUpdate: Bool = false
    private var tableViewLayoutAnimator: UIViewPropertyAnimator?
    private var timelineVisibilityAnimator: UIViewPropertyAnimator?

    private var noLogsRecordedLabelTopToSafeAreaConstraint: Constraint?
    private var noLogsRecordedLabelTopToTimelineConstraint: Constraint?
    private var noLogsRecordedLabelBottomConstraint: Constraint?
    private var noLogsRecordedLabelCenterYConstraint: Constraint?
    private var timelineCollapsedConstraint: Constraint?
    
    private func applyDisplayMode(_ mode: LogsDisplayMode, selectedDate: Date?) {
        let previousMode = displayMode
        let normalizedSelectedDate: Date = {
            if let selectedDate {
                return Calendar.user.startOfDay(for: selectedDate)
            }
            if mode == .chronological {
                return self.selectedDate
            }
            if displayMode == .chronological {
                return Calendar.user.startOfDay(for: Date())
            }
            return self.selectedDate
        }()

        if LocalConfiguration.localLogsDisplayMode != mode {
            LocalConfiguration.localLogsDisplayMode = mode
            LocalConfiguration.persistLocalLogsDisplayMode()
        }

        let timelineWasVisible = previousMode != .chronological
        let timelineWillBeVisible = mode != .chronological
        let shouldAnimateTransition = viewIfLoaded?.window != nil && previousMode != mode
        if shouldAnimateTransition {
            view.layoutIfNeeded()
        }

        displayMode = mode
        if previousMode == .chronological || mode == .chronological {
            shouldResetTableViewContentOffsetOnNextLayout = true
            topControlsVisibilityController.resetNormalizedOffset()
        }
        self.selectedDate = normalizedSelectedDate

        if mode != .chronological {
            let filter = logsTableViewController.logsFilter
            if filter.isTimeRangeEnabled {
                filter.disableTimeRange()
                didUpdateLogsFilter(logsFilter: filter)
            }
        }

        displayModeButton.setTitle(mode.title, for: .normal)

        timelineVisibilityAnimator?.stopAnimation(true)
        timelineVisibilityAnimator = nil

        if shouldAnimateTransition {
            topControlsVisibilityController.setTimelineAlphaManagementSuspended(true)
        }

        if timelineWillBeVisible {
            timelineCollapsedConstraint?.deactivate()
            let shouldAnimateTimelineContent = previousMode != mode && timelineWasVisible
            timelineSelectorView.configure(
                mode: mode,
                selectedDate: normalizedSelectedDate,
                animated: shouldAnimateTimelineContent
            )
            timelineSelectorView.isHidden = false
            topControlsVisibilityController.setTimelineEligibility(true)
            logsTableViewController.updateDisplayMode(mode, selectedDay: normalizedSelectedDate)
        }
        else {
            topControlsVisibilityController.setTimelineEligibility(false)
            logsTableViewController.updateDisplayMode(.chronological, selectedDay: nil)
        }

        shouldAnimateNextTableViewLayoutUpdate = shouldAnimateTransition

        let targetTimelineAlpha: CGFloat = timelineWillBeVisible ? 1.0 : 0.0

        if shouldAnimateTransition {
            if timelineWillBeVisible && timelineWasVisible == false {
                timelineSelectorView.alpha = 0.0
                timelineSelectorView.transform = CGAffineTransform(
                    scaleX: LocalConstant.Animation.timelineAppearScale,
                    y: LocalConstant.Animation.timelineAppearScale
                )
            }

            let animator = UIViewPropertyAnimator(
                duration: Constant.Visual.Animation.moveMultipleElements,
                dampingRatio: Constant.Visual.Animation.defaultSpringDamping
            )
            animator.addAnimations {
                self.timelineSelectorView.alpha = targetTimelineAlpha
                if timelineWillBeVisible {
                    self.timelineSelectorView.transform = .identity
                }
                else {
                    self.timelineCollapsedConstraint?.activate()
                    self.timelineSelectorView.transform = CGAffineTransform(
                        scaleX: LocalConstant.Animation.timelineDisappearScale,
                        y: LocalConstant.Animation.timelineDisappearScale
                    )
                }
                self.view.layoutIfNeeded()
            }
            animator.addCompletion { [weak self] _ in
                guard let self else { return }
                if timelineWillBeVisible {
                    self.timelineSelectorView.alpha = 1.0
                    self.timelineSelectorView.transform = .identity
                    self.timelineSelectorView.isHidden = false
                    self.timelineCollapsedConstraint?.deactivate()
                }
                else {
                    self.timelineSelectorView.isHidden = true
                    self.timelineSelectorView.alpha = 0.0
                    self.timelineSelectorView.transform = .identity
                    self.timelineCollapsedConstraint?.activate()
                }
                self.topControlsVisibilityController.setTimelineAlphaManagementSuspended(false)
                self.timelineVisibilityAnimator = nil
                self.updateTableViewLayoutIfNeeded()
            }
            timelineVisibilityAnimator = animator
            animator.startAnimation()
        }
        else {
            if timelineWillBeVisible {
                timelineSelectorView.transform = .identity
                timelineSelectorView.alpha = 1.0
                timelineSelectorView.isHidden = false
                timelineCollapsedConstraint?.deactivate()
            }
            else {
                timelineSelectorView.transform = .identity
                timelineSelectorView.alpha = 0.0
                timelineSelectorView.isHidden = true
                timelineCollapsedConstraint?.activate()
            }
            view.layoutIfNeeded()
            topControlsVisibilityController.setTimelineAlphaManagementSuspended(false)
            updateTableViewLayoutIfNeeded()
        }

        refreshTopControlVisibility(animated: shouldAnimateTransition)
        topControlsVisibilityController.refresh()

        view.setNeedsLayout()
    }

    @objc private func handleDaySwipe(_ gesture: UISwipeGestureRecognizer) {
        guard displayMode != .chronological else { return }
        switch gesture.direction {
        case .left:
            navigateDay(by: 1)
        case .right:
            navigateDay(by: -1)
        default:
            break
        }
    }

    private func navigateDay(by offset: Int) {
        guard offset != 0 else { return }
        guard let newDate = Calendar.user.date(byAdding: .day, value: offset, to: selectedDate) else { return }
        updateSelectedDate(newDate, source: .external)
    }

    private func cycleDisplayMode() {
        let nextMode = displayMode.nextMode()
        applyDisplayMode(nextMode, selectedDate: selectedDate)
    }

    private func updateSelectedDate(_ date: Date, source: SelectedDateUpdateSource = .external) {
        let normalized = Calendar.user.startOfDay(for: date)
        guard Calendar.user.isDate(normalized, inSameDayAs: selectedDate) == false else { return }
        selectedDate = normalized
        if displayMode != .chronological {
            logsTableViewController.updateDisplayMode(displayMode, selectedDay: normalized)
            if source != .timeline {
                timelineSelectorView.updateSelectedDate(normalized, animated: true)
            }
        }
    }
    
    private func updateCreateDogHintBubbleVisibility() {
        guard dogManager.dogs.isEmpty else {
            shouldShowCreateDogHintBubbleOnAppear = false
            HintBubbleManager.shared.hide(.logsCreateDog, animated: true)
            return
        }
        
        guard HintBubbleManager.shared.hasShown(.logsCreateDog) == false else {
            shouldShowCreateDogHintBubbleOnAppear = false
            return
        }
        
        guard viewIfLoaded?.window != nil else {
            shouldShowCreateDogHintBubbleOnAppear = true
            return
        }
        
        showCreateDogHintBubble()
    }
    
    // MARK: - Layout
    
    private func updateTableViewLayoutIfNeeded() {
        guard view.bounds.height > 0 else { return }

        noLogsRecordedLabelTopToTimelineConstraint?.isActive = displayMode != .chronological && timelineSelectorView.isHidden == false

        guard let tableView = logsTableViewController.tableView else { return }

        if tableViewLayoutAnimator != nil && shouldAnimateNextTableViewLayoutUpdate == false {
            return
        }

        let safeAreaTop = view.safeAreaInsets.top
        let safeAreaBottom = view.bounds.height - view.safeAreaInsets.bottom

        let topControlsFrameInView = topControlsStackView.convert(topControlsStackView.bounds, to: view)
        let topControlsBottom: CGFloat
        let topControlsCenterY: CGFloat
        if topControlsStackView.isHidden {
            topControlsBottom = safeAreaTop
            topControlsCenterY = safeAreaTop
        }
        else {
            topControlsBottom = topControlsFrameInView.maxY
            topControlsCenterY = topControlsFrameInView.midY
        }

        let timelineBottom: CGFloat = {
            guard timelineSelectorView.isHidden == false else {
                return topControlsBottom
            }
            return timelineSelectorView.convert(timelineSelectorView.bounds, to: view).maxY
        }()

        let anchorBottom = max(topControlsBottom, timelineBottom)
        let desiredTopInset = anchorBottom + LocalConstant.Layout.tableViewTopPadding
        let desiredBottomInset = view.safeAreaInsets.bottom + LocalConstant.Layout.tableViewBottomPadding

        let oldContentInset = tableView.contentInset
        let newContentInset = UIEdgeInsets(
            top: desiredTopInset,
            left: oldContentInset.left,
            bottom: desiredBottomInset,
            right: oldContentInset.right
        )

        var targetOffsetY = tableView.contentOffset.y
        var normalizedOffset = topControlsVisibilityController.normalizedOffset

        if abs(oldContentInset.top - desiredTopInset) > .ulpOfOne {
            targetOffsetY -= desiredTopInset - oldContentInset.top
        }

        if shouldResetTableViewContentOffsetOnNextLayout {
            targetOffsetY = -desiredTopInset
            shouldResetTableViewContentOffsetOnNextLayout = false
            normalizedOffset = 0.0
        }

        let minimumOffsetY = -desiredTopInset
        if targetOffsetY < minimumOffsetY {
            targetOffsetY = minimumOffsetY
            normalizedOffset = 0.0
        }

        let targetOffset = CGPoint(x: tableView.contentOffset.x, y: targetOffsetY)

        tableView.layoutIfNeeded()

        let firstRowTopInView: CGFloat? = {
            guard tableView.numberOfSections > 0 else { return nil }
            for section in 0..<tableView.numberOfSections {
                let rows = tableView.numberOfRows(inSection: section)
                guard rows > 0 else { continue }
                let indexPath = IndexPath(row: 0, section: section)
                let rowRect = tableView.rectForRow(at: indexPath)
                return rowRect.minY - targetOffsetY
            }
            return nil
        }()

        let currentIndicatorInsets = tableView.verticalScrollIndicatorInsets
        let newIndicatorInsets = UIEdgeInsets(
            top: desiredTopInset,
            left: currentIndicatorInsets.left,
            bottom: desiredBottomInset,
            right: currentIndicatorInsets.right
        )

        let referenceOffsetY = targetOffsetY - normalizedOffset
        let finalNormalizedOffset = max(normalizedOffset, 0.0)
        let rawFadeDistance: CGFloat = {
            guard let firstRowTopInView, topControlsStackView.isHidden == false else {
                return topControlsBottom - safeAreaTop
            }
            let distanceToButtons = firstRowTopInView - topControlsCenterY
            return max(distanceToButtons, topControlsBottom - safeAreaTop)
        }()
        let newFadeDistance = max(rawFadeDistance, LocalConstant.Alpha.minimumFadeDistance)
        let finalAlpha = topControlsVisibilityController.resolvedAlpha(
            normalizedOffset: finalNormalizedOffset,
            fadeDistance: newFadeDistance
        )

        updateNoLogsRecordedLabelPosition(
            anchorBottom: anchorBottom,
            safeAreaTop: safeAreaTop,
            safeAreaBottom: safeAreaBottom
        )

        if shouldAnimateNextTableViewLayoutUpdate && tableView.window != nil {
            shouldAnimateNextTableViewLayoutUpdate = false
            tableViewLayoutAnimator?.stopAnimation(true)
            let animator = UIViewPropertyAnimator(
                duration: Constant.Visual.Animation.moveMultipleElements,
                dampingRatio: Constant.Visual.Animation.defaultSpringDamping
            )
            animator.addAnimations {
                tableView.contentInset = newContentInset
                tableView.verticalScrollIndicatorInsets = newIndicatorInsets
                tableView.contentOffset = targetOffset
                self.topControlsVisibilityController.applyAlphaDuringAnimation(finalAlpha)
                self.view.layoutIfNeeded()
            }
            animator.addCompletion { [weak self] _ in
                guard let self else { return }
                self.tableViewLayoutAnimator = nil
                tableView.contentInset = newContentInset
                tableView.verticalScrollIndicatorInsets = newIndicatorInsets
                tableView.contentOffset = targetOffset
                self.logsTableViewController.referenceContentOffsetY = referenceOffsetY
                self.topControlsVisibilityController.commitState(
                    normalizedOffset: finalNormalizedOffset,
                    fadeDistance: newFadeDistance
                )
            }
            tableViewLayoutAnimator = animator
            animator.startAnimation()
            return
        }

        shouldAnimateNextTableViewLayoutUpdate = false
        tableViewLayoutAnimator = nil

        if tableView.contentInset != newContentInset {
            tableView.contentInset = newContentInset
        }
        if tableView.verticalScrollIndicatorInsets != newIndicatorInsets {
            tableView.verticalScrollIndicatorInsets = newIndicatorInsets
        }
        if abs(tableView.contentOffset.y - targetOffset.y) > .ulpOfOne {
            tableView.contentOffset = targetOffset
        }

        logsTableViewController.referenceContentOffsetY = referenceOffsetY
        topControlsVisibilityController.commitState(
            normalizedOffset: finalNormalizedOffset,
            fadeDistance: newFadeDistance
        )
    }
    
    private func updateNoLogsRecordedLabelPosition(anchorBottom: CGFloat, safeAreaTop: CGFloat, safeAreaBottom: CGFloat) {
        let labelTop = max(safeAreaTop, anchorBottom + LocalConstant.Layout.noLogsVerticalPadding)
        let labelBottom = max(labelTop, safeAreaBottom - LocalConstant.Layout.noLogsVerticalPadding)
        
        let safeAreaCenterY = safeAreaTop + ((safeAreaBottom - safeAreaTop) / 2.0)
        let desiredCenterY = (labelTop + labelBottom) / 2.0
        
        noLogsRecordedLabelCenterYConstraint?.update(offset: desiredCenterY - safeAreaCenterY)
    }
    
    private func showCreateDogHintBubble() {
        shouldShowCreateDogHintBubbleOnAppear = false
        
        guard dogManager.dogs.isEmpty else {
            HintBubbleManager.shared.hide(.logsCreateDog, animated: true)
            return
        }
        
        guard HintBubbleManager.shared.hasShown(.logsCreateDog) == false else { return }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + Constant.Visual.HintBubble.showDelay) { [weak self] in
            guard let self else { return }
            
            guard self.viewIfLoaded?.window != nil else {
                self.shouldShowCreateDogHintBubbleOnAppear = true
                return
            }
            
            guard MainTabBarController.isDisplayingTab(.logs) else {
                self.shouldShowCreateDogHintBubbleOnAppear = true
                return
            }
            
            guard self.dogManager.dogs.isEmpty else { return }
            guard HintBubbleManager.shared.hasShown(.logsCreateDog) == false else { return }
            
            guard let mainTabBarController = (self.tabBarController as? MainTabBarController)
                    ?? MainTabBarController.mainTabBarController else {
                self.shouldShowCreateDogHintBubbleOnAppear = true
                return
            }
            
            guard let dogsTabBarImageView = mainTabBarController.dogsTabBarItemImageView() else {
                self.shouldShowCreateDogHintBubbleOnAppear = true
                DispatchQueue.main.asyncAfter(deadline: .now() + Constant.Visual.HintBubble.showDelay) { [weak self] in
                    self?.showCreateDogHintBubble()
                }
                return
            }
            
            HintBubbleManager.shared.showIfNeeded(
                .logsCreateDog,
                for: dogsTabBarImageView,
                style: .blue,
                dismiss: .tapAnywhere,
                placement: .above
            )
        }
    }
    
    @objc private func liveActivityDidStart(_: Notification) {
        HoundLogger.UI.logs.debug("LogsVC.liveActivityDidStart")
        updateRecordingIndicatorButtonVisibility()
    }

    @objc private func liveActivityDidStop(_ notification: Notification) {
        HoundLogger.UI.logs.debug("LogsVC.liveActivityDidStop")
        updateRecordingIndicatorButtonVisibility()
        let notificationData = notification.userInfo?["data"] as? LiveActivityManager.LiveActivityData
        let data = notificationData ?? LiveActivityManager.shared.consumeLastCompletedSession()
        
        if shouldIgnoreNextLiveActivityStop {
            shouldIgnoreNextLiveActivityStop = false
            if notificationData != nil {
                _ = LiveActivityManager.shared.consumeLastCompletedSession()
            }
            HoundLogger.UI.logs.debug("LogsVC.liveActivityDidStop: ignoring deep link stop notification")
            return
        }
        
        guard let data else {
            HoundLogger.UI.logs.debug("LogsVC.liveActivityDidStop: no data")
            return
        }
        if notificationData != nil {
            _ = LiveActivityManager.shared.consumeLastCompletedSession()
        }
        HoundLogger.UI.logs.debug("LogsVC.liveActivityDidStop: handling finished live activity")
        handleFinishedLiveActivity(data)
    }
    
    private func handleFinishedLiveActivity(_ data: LiveActivityManager.LiveActivityData) {
        HoundLogger.UI.logs.debug("LogsVC.handleFinishedLiveActivity: presenting add log")
        presentLiveActivityLog(liveActivityData: data, isStopping: true)
    }
    
    func presentLiveActivityLog(liveActivityData: LiveActivityManager.LiveActivityData,
                                isStopping: Bool,
                                ignoreUpcomingStopNotification: Bool = false) {
        HoundLogger.UI.logs.debug("LogsVC.presentLiveActivityLog: preparing add log (isStopping: \(isStopping))")
        loadViewIfNeeded()
        shouldIgnoreNextLiveActivityStop = ignoreUpcomingStopNotification
        updateRecordingIndicatorButtonVisibility()
        
        if let activeLiveActivityVC = resolveLiveActivityAddLogViewController() {
            HoundLogger.UI.logs.debug("LogsVC.presentLiveActivityLog: updating live activity add log view controller")
            activeLiveActivityVC.prefill(liveActivityData: liveActivityData, isActiveSession: !isStopping)
        }
        else {
            let addLogVC = LogsAddLogVC()
            liveActivityAddLogViewController = addLogVC
            addLogVC.setup(delegate: self, dogManager: dogManager, dogUUIDToUpdate: nil, logToUpdate: nil)
            addLogVC.prefill(liveActivityData: liveActivityData, isActiveSession: !isStopping)
            HoundLogger.UI.logs.debug("LogsVC.presentLiveActivityLog: presenting live activity add log view controller")
            PresentationManager.enqueueViewController(addLogVC, forceToFront: true)
        }
        
        if isStopping {
            _ = LiveActivityManager.shared.consumeLastCompletedSession()
        }
    }
    
    func persistActiveLiveActivityDataIfNeeded() {
        resolveLiveActivityAddLogViewController()?.persistLiveActivityDataIfNeeded()
    }
    
    private func resolveLiveActivityAddLogViewController() -> LogsAddLogVC? {
        if let currentLiveActivityVC = liveActivityAddLogViewController {
            if currentLiveActivityVC.viewIfLoaded?.window != nil {
                return currentLiveActivityVC
            }
            
            HoundLogger.UI.logs.debug("LogsVC.resolveLiveActivityAddLogViewController: clearing stale live activity add log view controller")
            liveActivityAddLogViewController = nil
        }
        
        guard let activeAddLogVC = logsAddLogViewController,
              activeAddLogVC.viewIfLoaded?.window != nil,
              activeAddLogVC.isManagingLiveActivitySession else {
            return nil
        }
        
        HoundLogger.UI.logs.debug("LogsVC.resolveLiveActivityAddLogViewController: reusing existing add log view controller for live activity session")
        liveActivityAddLogViewController = activeAddLogVC
        return activeAddLogVC
    }
    
    func prepareForLiveActivityStopDeepLink() {
        HoundLogger.UI.logs.debug("LogsVC.prepareForLiveActivityStopDeepLink")
        persistActiveLiveActivityDataIfNeeded()
        shouldIgnoreNextLiveActivityStop = true
    }
    
    func cancelPreparedLiveActivityStopDeepLink() {
        HoundLogger.UI.logs.debug("LogsVC.cancelPreparedLiveActivityStopDeepLink")
        shouldIgnoreNextLiveActivityStop = false
    }
    
    // MARK: - LogsFilterDelegate
    
    /// Pass updated filter to the logs table view controller
    func didUpdateLogsFilter(logsFilter: LogsFilter) {
        logsTableViewController.logsFilter = logsFilter
        UIView.transition(
            with: filterLogsButton,
            duration: Constant.Visual.Animation.showOrHideSingleElement,
            options: .transitionCrossDissolve,
            animations: {
                self.filterLogsButton.badgeVisible = logsFilter.hasActiveFilter
                self.filterLogsButton.badgeValue = logsFilter.numActiveFilters
            }
        )
        updateResetFilterAndSortButton(animated: true)
    }
    
    // MARK: - LogsSortDelegate
    
    func didUpdateLogsSort(logsSort: LogsSort) {
        logsTableViewController.logsSort = logsSort
        UIView.transition(
            with: sortLogsButton,
            duration: Constant.Visual.Animation.showOrHideSingleElement,
            options: .transitionCrossDissolve,
            animations: {
                if logsSort.sortDirection == .descending {
                    self.sortLogsButton.imageView?.transform = .identity
                }
                else {
                    self.sortLogsButton.imageView?.transform = CGAffineTransform(rotationAngle: .pi)
                }

                self.sortLogsButton.badgeVisible = logsSort.hasActiveSort
            }
        )
        updateResetFilterAndSortButton(animated: true)
    }
    
    // MARK: - Elements
    
    /// Container view to hold background or other layering (was UIContainerView in storyboard)
    let logsTableViewController: LogsTableVC = .init(style: .grouped)
    
    /// Label displayed when no logs exist; hidden by default
    private let noLogsRecordedLabel: HoundLabel = {
        let label = HoundLabel()
        label.isHidden = true
        label.textAlignment = .center
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontSizeToFitWidth = false
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        label.textColor = UIColor.systemBlue
        return label
    }()
    
    private lazy var addLogButton: HoundButton = {
        let button = HoundButton(huggingPriority: 260, compressionResistancePriority: 260)

        button.setImage(UIImage(systemName: "plus.circle.fill"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .secondarySystemBackground))
        button.applyFloatingActionShadow()

        let action = UIAction { [weak self] _ in
            guard let self else { return }

            let vc = LogsAddLogVC()
            self.logsAddLogViewController = vc
            vc.setup(delegate: self, dogManager: dogManager, dogUUIDToUpdate: nil, logToUpdate: nil)
            PresentationManager.enqueueViewController(vc)
        }
        button.addAction(action, for: .touchUpInside)

        return button
    }()

    private let topControlsStackView: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.distribution = .fill
        stack.spacing = Constant.Constraint.Spacing.contentIntraHori
        return stack
    }()

    private let leftControlsStackView: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.distribution = .fill
        stack.spacing = Constant.Constraint.Spacing.contentIntraHori
        stack.setContentHuggingPriority(.required, for: .horizontal)
        stack.setContentCompressionResistancePriority(.required, for: .horizontal)
        return stack
    }()

    private let rightControlsStackView: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.distribution = .fill
        stack.spacing = Constant.Constraint.Spacing.contentTightIntraHori
        stack.setContentHuggingPriority(.required, for: .horizontal)
        stack.setContentCompressionResistancePriority(.required, for: .horizontal)
        return stack
    }()

    private let topControlsSpacerView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return view
    }()

    private lazy var previousDaySwipeGesture: UISwipeGestureRecognizer = {
        let gesture = UISwipeGestureRecognizer(target: self, action: #selector(handleDaySwipe(_:)))
        gesture.direction = .right
        gesture.cancelsTouchesInView = false
        gesture.delegate = self
        return gesture
    }()

    private lazy var nextDaySwipeGesture: UISwipeGestureRecognizer = {
        let gesture = UISwipeGestureRecognizer(target: self, action: #selector(handleDaySwipe(_:)))
        gesture.direction = .left
        gesture.cancelsTouchesInView = false
        gesture.delegate = self
        return gesture
    }()

    private lazy var displayModeButton: HoundButton = {
        let button = HoundButton(huggingPriority: 260, compressionResistancePriority: 260)
        button.applyStyle(.buttonDefault)
        button.titleLabel?.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        button.shouldInsetText = true
        button.setTitle(LogsDisplayMode.chronological.title, for: .normal)
        
        button.tintColor = UIColor.systemBackground
        let action = UIAction { [weak self] _ in
            self?.cycleDisplayMode()
        }
        button.addAction(action, for: .touchUpInside)
        return button
    }()
    
    private var displayModeButtonMinimumWidthConstraint: Constraint?
    
    private lazy var recordingIndicatorButton: HoundButton = {
        let button = HoundButton(huggingPriority: 240, compressionResistancePriority: 240)
        button.setImage(UIImage(systemName: "stop.circle"), for: .normal)
        button.applyStyle(.icon(tintColor: .systemRed, backgroundCircleTintColor: .secondarySystemBackground))
        button.isHidden = true
        let action = UIAction { [weak self] _ in
            guard let self else { return }
            self.shouldIgnoreNextLiveActivityStop = true
            self.persistActiveLiveActivityDataIfNeeded()
            guard let data = LiveActivityManager.shared.stop() else {
                self.shouldIgnoreNextLiveActivityStop = false
                HoundLogger.UI.logs.error("LogsVC.recordingIndicatorButton: no active live activity to stop")
                return
            }
            self.presentLiveActivityLog(
                liveActivityData: data,
                isStopping: true,
                ignoreUpcomingStopNotification: true
            )
        }
        button.addAction(action, for: .touchUpInside)
        return button
    }()
    
    private lazy var resetFilterAndSortButton: HoundButton = {
        let button = HoundButton(huggingPriority: 230, compressionResistancePriority: 230)
        
        button.setImage(
            UIImage(systemName: "xmark.circle.fill"),
            for: .normal
        )
        button.applyStyle(.icon(tintColor: .systemRed, backgroundCircleTintColor: .secondarySystemBackground))

        button.alpha = 0.0
        button.isUserInteractionEnabled = false
        button.isAccessibilityElement = false
        
        let action = UIAction { [weak self] _ in
            guard let self else { return }
            
            let filter = logsTableViewController.logsFilter
            filter.reset()
            didUpdateLogsFilter(logsFilter: filter)
            
            let sort = logsTableViewController.logsSort
            sort.reset()
            didUpdateLogsSort(logsSort: sort)
        }
        button.addAction(action, for: .touchUpInside)
        
        return button
    }()
    
    private lazy var filterLogsButton: HoundButton = {
        let button = HoundButton(huggingPriority: 240, compressionResistancePriority: 240)
        
        button.setImage(
            UIImage(systemName: "line.3.horizontal.decrease.circle.fill"),
            for: .normal
        )
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .secondarySystemBackground))
        
        let action = UIAction { [weak self] _ in
            guard let self else { return }
            
            let vc = LogsFilterVC()
            vc.setup(delegate: self, filter: logsTableViewController.logsFilter, displayMode: displayMode)
            PresentationManager.enqueueViewController(vc)
        }
        button.addAction(action, for: .touchUpInside)
        
        return button
    }()
    
    private lazy var sortLogsButton: HoundButton = {
        let button = HoundButton(huggingPriority: 240, compressionResistancePriority: 240)
        
        button.setImage(
            UIImage(systemName: "arrow.down.circle.fill"),
            for: .normal
        )
        button.applyStyle(.icon(tintColor: .systemBlue, backgroundCircleTintColor: .secondarySystemBackground))
        
        let action = UIAction { [weak self] _ in
            guard let self else { return }
            
            let vc = LogsSortVC()
            vc.setup(delegate: self, sort: logsTableViewController.logsSort)
            PresentationManager.enqueueViewController(vc)
        }
        button.addAction(action, for: .touchUpInside)
        
        return button
    }()
    
    private let timelineSelectorView: LogsTimelineSelectorView = {
        let view = LogsTimelineSelectorView()
        view.isHidden = true
        return view
    }()

    private lazy var topControlsVisibilityController = LogsTopControlsVisibilityController(
        elements: .init(
            addLogButton: addLogButton,
            topControlsStackView: topControlsStackView,
            timelineView: timelineSelectorView
        ),
        interactiveThreshold: LocalConstant.Alpha.interactiveThreshold,
        minimumFadeDistance: LocalConstant.Alpha.minimumFadeDistance
    )
    
    // MARK: - Properties
    
    /// Returns true if at least one dog has at least one log
    private var familyHasAtLeastOneLog: Bool {
        return dogManager.dogs.contains(where: { !$0.logManager.dogLogs.isEmpty })
    }
    
    private var displayMode: LogsDisplayMode = LocalConfiguration.localLogsDisplayMode
    private var selectedDate: Date = Calendar.user.startOfDay(for: Date())
    
    private var logsAddLogViewController: LogsAddLogVC?
    private var liveActivityAddLogViewController: LogsAddLogVC?

    private var shouldIgnoreNextLiveActivityStop = false

    private var logsFilterViewController: LogsFilterVC?

    private weak var delegate: LogsVCDelegate?

    private var shouldShowCreateDogHintBubbleOnAppear: Bool = false
    private var hasShownResetFilterAndSortButton: Bool = false

    // MARK: - Dog Manager
    
    private(set) var dogManager: DogManager = .init()
    
    /// Set the dogManager and update UI elements and child controllers
    func setDogManager(sender: Sender, dogManager: DogManager) {
        self.dogManager = dogManager

        refreshTopControlVisibility(animated: false)

        if (sender.lastLocation is LogsTableVC) == false {
            logsTableViewController.setDogManager(
                sender: Sender(source: sender, lastLocation: self),
                dogManager: dogManager
            )
        }
        if (sender.lastLocation is MainTabBarController) == false {
            delegate?.didUpdateDogManager(
                sender: Sender(source: sender, lastLocation: self),
                dogManager: dogManager
            )
        }
        
        updateCreateDogHintBubbleVisibility()
    }
    
    // MARK: - Main
    
    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true
        
        logsTableViewController.setup(delegate: self)
        timelineSelectorView.delegate = self
        applyDisplayMode(displayMode, selectedDate: selectedDate)

        refreshTopControlVisibility(animated: false)
        NotificationCenter.default.addObserver(self, selector: #selector(liveActivityDidStart(_:)), name: LiveActivityManager.didStartNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(liveActivityDidStop(_:)), name: LiveActivityManager.didStopNotification, object: nil)

        logsTableViewController.tableView.addGestureRecognizer(previousDaySwipeGesture)
        logsTableViewController.tableView.addGestureRecognizer(nextDaySwipeGesture)
        for gesture in logsTableViewController.tableView.gestureRecognizers ?? [] {
            guard let swipeGesture = gesture as? UISwipeGestureRecognizer else { continue }
            if swipeGesture === nextDaySwipeGesture || swipeGesture === previousDaySwipeGesture { continue }
            if swipeGesture.direction.contains(.left) {
                nextDaySwipeGesture.require(toFail: swipeGesture)
            }
            if swipeGesture.direction.contains(.right) {
                previousDaySwipeGesture.require(toFail: swipeGesture)
            }
        }
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        
        updateTableViewLayoutIfNeeded()
        view.bringSubviewToFront(noLogsRecordedLabel)
        HintBubbleManager.shared.updatePosition(.logsCreateDog)
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if let data = LiveActivityManager.shared.consumeLastCompletedSession() {
            handleFinishedLiveActivity(data)
        }
        if shouldShowCreateDogHintBubbleOnAppear {
            showCreateDogHintBubble()
        }
        else {
            updateCreateDogHintBubbleVisibility()
        }
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        HintBubbleManager.shared.hide(.logsCreateDog, animated: animated)
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - Setup
    
    func setup(delegate: LogsVCDelegate) {
        self.delegate = delegate
    }
    
    // MARK: - Setup Elements
    
    /// Add all subviews and set up targets
    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.secondarySystemBackground
        super.setupGeneratedViews()
    }
    
    /// Add subviews and attach button targets immediately after each view is added
    override func addSubViews() {
        super.addSubViews()
        embedChild(logsTableViewController)

        view.addSubview(noLogsRecordedLabel)
        view.addSubview(addLogButton)
        view.addSubview(topControlsStackView)

        topControlsStackView.addArrangedSubview(leftControlsStackView)
        topControlsStackView.addArrangedSubview(topControlsSpacerView)
        topControlsStackView.addArrangedSubview(rightControlsStackView)

        leftControlsStackView.addArrangedSubview(displayModeButton)
        leftControlsStackView.addArrangedSubview(recordingIndicatorButton)

        rightControlsStackView.addArrangedSubview(resetFilterAndSortButton)
        rightControlsStackView.addArrangedSubview(filterLogsButton)
        rightControlsStackView.addArrangedSubview(sortLogsButton)
        view.addSubview(timelineSelectorView)
    }
    
    override func setupConstraints() {
        super.setupConstraints()

        logsTableViewController.view.snp.makeConstraints { make in
            make.edges.equalTo(view.snp.edges)
        }

        addLogButton.snp.makeConstraints { make in
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).inset(Constant.Constraint.Spacing.absoluteCircleHoriInset)
            make.trailing.equalTo(view.safeAreaLayoutGuide.snp.trailing).inset(Constant.Constraint.Spacing.absoluteCircleHoriInset)
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.largeHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.largeMaxHeight)
            make.width.equalTo(addLogButton.snp.height)
        }

        topControlsStackView.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top).offset(Constant.Constraint.Spacing.absoluteVertInset)
            make.leading.equalTo(view.safeAreaLayoutGuide.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(view.safeAreaLayoutGuide.snp.trailing).inset(Constant.Constraint.Spacing.absoluteCircleHoriInset)
        }

        displayModeButton.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
            displayModeButtonMinimumWidthConstraint = make.width
                .greaterThanOrEqualTo(displayModeButton.snp.height)
                .constraint
        }

        recordingIndicatorButton.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
            make.width.equalTo(recordingIndicatorButton.snp.height)
        }

        sortLogsButton.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
            make.width.equalTo(sortLogsButton.snp.height)
        }

        filterLogsButton.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
            make.width.equalTo(filterLogsButton.snp.height)
        }

        resetFilterAndSortButton.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width)
                .multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
                .priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
            make.width.equalTo(resetFilterAndSortButton.snp.height)
        }

        timelineSelectorView.snp.makeConstraints { make in
            make.top.equalTo(topControlsStackView.snp.bottom).offset(LocalConstant.Layout.timelineTopSpacing)
            make.leading.equalTo(view.safeAreaLayoutGuide.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(view.safeAreaLayoutGuide.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            timelineCollapsedConstraint = make.height.equalTo(0.0).constraint
        }
        timelineCollapsedConstraint?.deactivate()

        noLogsRecordedLabel.snp.makeConstraints { make in
            make.leading.equalTo(view.safeAreaLayoutGuide.snp.leading).offset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.trailing.equalTo(view.safeAreaLayoutGuide.snp.trailing).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            noLogsRecordedLabelTopToSafeAreaConstraint = make.top
                .greaterThanOrEqualTo(view.safeAreaLayoutGuide.snp.top)
                .offset(LocalConstant.Layout.noLogsVerticalPadding)
                .constraint
            noLogsRecordedLabelTopToTimelineConstraint = make.top
                .greaterThanOrEqualTo(timelineSelectorView.snp.bottom)
                .offset(LocalConstant.Layout.noLogsVerticalPadding)
                .constraint
            noLogsRecordedLabelBottomConstraint = make.bottom
                .lessThanOrEqualTo(view.safeAreaLayoutGuide.snp.bottom)
                .inset(LocalConstant.Layout.noLogsVerticalPadding)
                .constraint
            noLogsRecordedLabelCenterYConstraint = make.centerY
                .equalTo(view.safeAreaLayoutGuide.snp.centerY)
                .constraint
        }
    }
}

// MARK: - LogsTimelineSelectorViewDelegate

extension LogsVC: LogsTimelineSelectorViewDelegate {
    func logsTimelineSelectorView(_ view: LogsTimelineSelectorView, didSelectDate date: Date) {
        updateSelectedDate(date, source: .timeline)
    }

    func logsTimelineSelectorViewDidRequestDisplayModeToggle(_ view: LogsTimelineSelectorView) {
        guard displayMode != .chronological else { return }
        let nextMode: LogsDisplayMode = displayMode == .week ? .month : .week
        applyDisplayMode(nextMode, selectedDate: selectedDate)
    }
}
