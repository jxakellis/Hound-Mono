//
//  LogsVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 4/17/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

protocol LogsVCDelegate: AnyObject {
    func didUpdateDogManager(sender: Sender, dogManager: DogManager)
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
        updateTopControlsAlpha(normalizedOffset: normalizedOffset)
    }

    /// Adjust button alphas and hide/show based on scroll offset and log availability
    private func applyTopControlsAlpha(_ alpha: CGFloat) {
        addLogButton.alpha = alpha
        sortLogsButton.alpha = alpha
        filterLogsButton.alpha = alpha
        resetFilterAndSortButton.alpha = alpha
        recordingIndicatorButton.alpha = alpha
        displayModeButton.alpha = alpha
        if displayMode != .chronological {
            timelineSelectorView.alpha = alpha
            timelineSelectorView.isHidden = (timelineSelectorView.alpha == 0.0)
        }

        addLogButton.isHidden = (addLogButton.alpha == 0.0) || dogManager.dogs.isEmpty
        sortLogsButton.isHidden = (sortLogsButton.alpha == 0.0) || !familyHasAtLeastOneLog
        updateFilterLogsButton()
        updateResetFilterAndSortButton()
        recordingIndicatorButton.isHidden = (recordingIndicatorButton.alpha == 0.0) || !LiveActivityManager.shared.isActive
        displayModeButton.isHidden = displayModeButton.alpha == 0.0
        if displayMode == .chronological {
            timelineSelectorView.isHidden = true
        }
    }

    private func updateTopControlsAlpha(normalizedOffset: CGFloat) {
        latestNormalizedScrollOffset = max(normalizedOffset, 0.0)
        let fadeDistance = max(topControlsFadeDistance, LocalConstant.Alpha.minimumFadeDistance)
        let progress = min(latestNormalizedScrollOffset / fadeDistance, 1.0)
        let alpha = 1.0 - progress
        applyTopControlsAlpha(alpha)
    }
    
    func updateFilterLogsButton() {
        filterLogsButton.isHidden = (filterLogsButton.alpha == 0.0) || !familyHasAtLeastOneLog
    }
    
    func updateResetFilterAndSortButton() {
        resetFilterAndSortButton.isHidden = (resetFilterAndSortButton.alpha == 0.0) || !familyHasAtLeastOneLog || (!logsTableViewController.logsFilter.hasActiveFilter && !logsTableViewController.logsSort.hasActiveSort)
    }
    
    private var shouldResetTableViewContentOffsetOnNextLayout: Bool = false
    
    private lazy var noLogsRecordedLabelTopToSafeAreaConstraint: NSLayoutConstraint = {
        noLogsRecordedLabel.topAnchor.constraint(
            greaterThanOrEqualTo: view.safeAreaLayoutGuide.topAnchor,
            constant: LocalConstant.Layout.noLogsVerticalPadding
        )
    }()
    
    private lazy var noLogsRecordedLabelTopToTimelineConstraint: NSLayoutConstraint = {
        noLogsRecordedLabel.topAnchor.constraint(
            greaterThanOrEqualTo: timelineSelectorView.bottomAnchor,
            constant: LocalConstant.Layout.noLogsVerticalPadding
        )
    }()
    
    private lazy var noLogsRecordedLabelBottomConstraint: NSLayoutConstraint = {
        noLogsRecordedLabel.bottomAnchor.constraint(
            lessThanOrEqualTo: view.safeAreaLayoutGuide.bottomAnchor,
            constant: -LocalConstant.Layout.noLogsVerticalPadding
        )
    }()
    
    private lazy var noLogsRecordedLabelCenterYConstraint: NSLayoutConstraint = {
        noLogsRecordedLabel.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor)
    }()
    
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
        
        displayMode = mode
        if previousMode == .chronological || mode == .chronological {
            shouldResetTableViewContentOffsetOnNextLayout = true
            latestNormalizedScrollOffset = 0.0
            updateTopControlsAlpha(normalizedOffset: 0.0)
        }
        self.selectedDate = normalizedSelectedDate
        
        if mode != .chronological {
            let filter = logsTableViewController.logsFilter
            if filter.isTimeRangeEnabled {
                filter.disableTimeRange()
                didUpdateLogsFilter(logsFilter: filter)
            }
        }
        
        updateDisplayModeButtonTitle(mode)
        
        if mode == .chronological {
            timelineSelectorView.isHidden = true
            timelineSelectorView.alpha = 0.0
            logsTableViewController.updateDisplayMode(.chronological, selectedDay: nil)
        }
        else {
            timelineSelectorView.isHidden = false
            timelineSelectorView.alpha = 1.0
            timelineSelectorView.configure(mode: mode, selectedDate: normalizedSelectedDate)
            logsTableViewController.updateDisplayMode(mode, selectedDay: normalizedSelectedDate)
        }
        
        view.setNeedsLayout()
    }
    
    private func updateDisplayModeButtonTitle(_ mode: LogsDisplayMode) {
        switch mode {
        case .chronological:
            displayModeButtonSquareConstraint.isActive = true
            displayModeButton.applyStyle(.icon(tintColor: .systemBackground, backgroundCircleTintColor: .systemBlue))
            displayModeButton.shouldInsetText = false
            displayModeButton.setTitle(nil, for: .normal)
            displayModeButton.setImage(UIImage(systemName: "list.bullet"), for: .normal)
            displayModeButton.tintColor = UIColor.systemBackground
        case .week, .month:
            displayModeButtonSquareConstraint.isActive = false
            displayModeButton.applyStyle(.buttonDefault)
            displayModeButton.backgroundCircleTintColor = nil
            displayModeButton.shouldInsetText = true
            displayModeButton.setImage(nil, for: .normal)
            displayModeButton.setTitle(mode.title, for: .normal)
            displayModeButton.tintColor = nil
        }
        displayModeButton.accessibilityLabel = mode.title
        displayModeButton.layoutIfNeeded()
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
        
        noLogsRecordedLabelTopToTimelineConstraint.isActive = displayMode != .chronological && timelineSelectorView.isHidden == false
        
        guard let tableView = logsTableViewController.tableView else { return }
        
        let safeAreaTop = view.safeAreaInsets.top
        let safeAreaBottom = view.bounds.height - view.safeAreaInsets.bottom
        
        let topControlsBottom: CGFloat = {
            guard topControlsStackView.isHidden == false, topControlsStackView.alpha > 0.0 else {
                return safeAreaTop
            }
            return topControlsStackView.convert(topControlsStackView.bounds, to: view).maxY
        }()

        let timelineBottom: CGFloat = {
            guard displayMode != .chronological, timelineSelectorView.isHidden == false else {
                return topControlsBottom
            }
            return timelineSelectorView.convert(timelineSelectorView.bounds, to: view).maxY
        }()

        let anchorBottom = max(topControlsBottom, timelineBottom)
        let desiredTopInset = anchorBottom + LocalConstant.Layout.tableViewTopPadding
        let desiredBottomInset = view.safeAreaInsets.bottom + LocalConstant.Layout.tableViewBottomPadding
        
        let oldTopInset = tableView.contentInset.top
        let oldBottomInset = tableView.contentInset.bottom
        
        var targetOffsetY = tableView.contentOffset.y
        
        if oldTopInset != desiredTopInset {
            targetOffsetY -= desiredTopInset - oldTopInset
        }
        
        if shouldResetTableViewContentOffsetOnNextLayout {
            targetOffsetY = -desiredTopInset
            shouldResetTableViewContentOffsetOnNextLayout = false
        }
        
        let minimumOffsetY = -desiredTopInset
        if targetOffsetY < minimumOffsetY {
            targetOffsetY = minimumOffsetY
        }
        
        if oldTopInset != desiredTopInset || oldBottomInset != desiredBottomInset {
            tableView.contentInset.top = desiredTopInset
            tableView.contentInset.bottom = desiredBottomInset
        }

        let currentVerticalIndicatorInsets = tableView.verticalScrollIndicatorInsets
        let targetVerticalIndicatorInsets = UIEdgeInsets(
            top: desiredTopInset,
            left: currentVerticalIndicatorInsets.left,
            bottom: desiredBottomInset,
            right: currentVerticalIndicatorInsets.right
        )
        if tableView.verticalScrollIndicatorInsets != targetVerticalIndicatorInsets {
            tableView.verticalScrollIndicatorInsets = targetVerticalIndicatorInsets
        }
        
        if abs(tableView.contentOffset.y - targetOffsetY) > .ulpOfOne {
            tableView.contentOffset.y = targetOffsetY
        }

        updateNoLogsRecordedLabelPosition(
            anchorBottom: anchorBottom,
            safeAreaTop: safeAreaTop,
            safeAreaBottom: safeAreaBottom
        )

        topControlsFadeDistance = max(anchorBottom - safeAreaTop, LocalConstant.Alpha.minimumFadeDistance)
        updateTopControlsAlpha(normalizedOffset: latestNormalizedScrollOffset)
    }
    
    private func updateNoLogsRecordedLabelPosition(anchorBottom: CGFloat, safeAreaTop: CGFloat, safeAreaBottom: CGFloat) {
        let labelTop = max(safeAreaTop, anchorBottom + LocalConstant.Layout.noLogsVerticalPadding)
        let labelBottom = max(labelTop, safeAreaBottom - LocalConstant.Layout.noLogsVerticalPadding)
        
        let safeAreaCenterY = safeAreaTop + ((safeAreaBottom - safeAreaTop) / 2.0)
        let desiredCenterY = (labelTop + labelBottom) / 2.0
        
        noLogsRecordedLabelCenterYConstraint.constant = desiredCenterY - safeAreaCenterY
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
        recordingIndicatorButton.isHidden = false
    }
    
    @objc private func liveActivityDidStop(_ notification: Notification) {
        HoundLogger.UI.logs.debug("LogsVC.liveActivityDidStop")
        recordingIndicatorButton.isHidden = true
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
        recordingIndicatorButton.isHidden = !LiveActivityManager.shared.isActive
        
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
                self.updateResetFilterAndSortButton()
            }
        )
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
                self.updateResetFilterAndSortButton()
            }
        )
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
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        button.titleLabel?.font = Constant.Visual.Font.emphasizedSecondaryRegularLabel
        button.shouldInsetText = false
        button.setImage(UIImage(systemName: "list.bullet"), for: .normal)
        button.tintColor = UIColor.systemBackground
        button.accessibilityLabel = LogsDisplayMode.chronological.title
        let action = UIAction { [weak self] _ in
            self?.cycleDisplayMode()
        }
        button.addAction(action, for: .touchUpInside)
        return button
    }()
    
    private lazy var displayModeButtonMinimumWidthConstraint: NSLayoutConstraint = {
        displayModeButton.widthAnchor.constraint(greaterThanOrEqualTo: displayModeButton.heightAnchor)
    }()
    
    private lazy var displayModeButtonSquareConstraint: NSLayoutConstraint = {
        displayModeButton.widthAnchor.constraint(equalTo: displayModeButton.heightAnchor)
    }()
    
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
        
        button.isHidden = true
        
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

    private var topControlsFadeDistance: CGFloat = 100.0
    private var latestNormalizedScrollOffset: CGFloat = 0.0
    
    // MARK: - Dog Manager
    
    private(set) var dogManager: DogManager = .init()
    
    /// Set the dogManager and update UI elements and child controllers
    func setDogManager(sender: Sender, dogManager: DogManager) {
        self.dogManager = dogManager
        
        addLogButton.isHidden = dogManager.dogs.isEmpty
        filterLogsButton.isHidden = !familyHasAtLeastOneLog
        sortLogsButton.isHidden = !familyHasAtLeastOneLog
        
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

        recordingIndicatorButton.isHidden = !LiveActivityManager.shared.isActive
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
        
        // logsTableViewController.view
        NSLayoutConstraint.activate([
            logsTableViewController.view.topAnchor.constraint(equalTo: view.topAnchor),
            logsTableViewController.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            logsTableViewController.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            logsTableViewController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        
        // addLogButton
        NSLayoutConstraint.activate([
            addLogButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -Constant.Constraint.Spacing.absoluteCircleHoriInset),
            addLogButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteCircleHoriInset),
            addLogButton.createSquareAspectRatio(),
            addLogButton.createHeightMultiplier(Constant.Constraint.Button.largeHeightMultiplier, relativeToWidthOf: view),
            addLogButton.createMaxHeight(Constant.Constraint.Button.largeMaxHeight)
        ])
        
        // topControlsStackView
        NSLayoutConstraint.activate([
            topControlsStackView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: Constant.Constraint.Spacing.absoluteVertInset),
            topControlsStackView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            topControlsStackView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteCircleHoriInset)
        ])

        // displayModeButton
        NSLayoutConstraint.activate([
            displayModeButton.createHeightMultiplier(Constant.Constraint.Button.regularHeightMultiplier, relativeToWidthOf: view),
            displayModeButton.createMaxHeight(Constant.Constraint.Button.regularMaxHeight)
        ])

        displayModeButtonMinimumWidthConstraint.isActive = true
        displayModeButtonSquareConstraint.isActive = true

        // recordingIndicatorButton
        NSLayoutConstraint.activate([
            recordingIndicatorButton.createHeightMultiplier(Constant.Constraint.Button.regularHeightMultiplier, relativeToWidthOf: view),
            recordingIndicatorButton.createMaxHeight(Constant.Constraint.Button.regularMaxHeight),
            recordingIndicatorButton.createSquareAspectRatio()
        ])

        // sortLogsButton
        NSLayoutConstraint.activate([
            sortLogsButton.createHeightMultiplier(Constant.Constraint.Button.regularHeightMultiplier, relativeToWidthOf: view),
            sortLogsButton.createMaxHeight(Constant.Constraint.Button.regularMaxHeight),
            sortLogsButton.createSquareAspectRatio()
        ])

        // filterLogsButton
        NSLayoutConstraint.activate([
            filterLogsButton.createHeightMultiplier(Constant.Constraint.Button.regularHeightMultiplier, relativeToWidthOf: view),
            filterLogsButton.createMaxHeight(Constant.Constraint.Button.regularMaxHeight),
            filterLogsButton.createSquareAspectRatio()
        ])

        // resetFilterAndSortButton
        NSLayoutConstraint.activate([
            resetFilterAndSortButton.createHeightMultiplier(Constant.Constraint.Button.regularHeightMultiplier, relativeToWidthOf: view),
            resetFilterAndSortButton.createMaxHeight(Constant.Constraint.Button.regularMaxHeight),
            resetFilterAndSortButton.createSquareAspectRatio()
        ])
        
        // timelineSelectorView
        NSLayoutConstraint.activate([
            timelineSelectorView.topAnchor.constraint(
                equalTo: topControlsStackView.bottomAnchor,
                constant: LocalConstant.Layout.timelineTopSpacing
            ),
            timelineSelectorView.leadingAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.leadingAnchor,
                constant: Constant.Constraint.Spacing.absoluteHoriInset
            ),
            timelineSelectorView.trailingAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.trailingAnchor,
                constant: -Constant.Constraint.Spacing.absoluteHoriInset
            )
        ])
        
        // noLogsRecordedLabel
        NSLayoutConstraint.activate([
            noLogsRecordedLabel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            noLogsRecordedLabel.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset),
            noLogsRecordedLabelTopToSafeAreaConstraint,
            noLogsRecordedLabelTopToTimelineConstraint,
            noLogsRecordedLabelBottomConstraint,
            noLogsRecordedLabelCenterYConstraint
        ])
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
