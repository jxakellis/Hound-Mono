//  LogsAddLogVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 4/30/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol LogsAddLogDelegate: AnyObject {
    func didUpdateDogManager(sender: Sender, dogManager: DogManager)
}

final class LogsAddLogVC: HoundScrollViewController, LogsAddLogManagerViewDelegate {
    // MARK: - UIGestureRecognizerDelegate

    override func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool {
        return true
    }

    // MARK: - LogsAddLogManagerViewDelegate

    func scrollDescendantViewToVisibleIfNeeded(_ view: UIView) {
        super.scrollDescendantViewToVisibleIfNeeded(view)
    }

    func prepareForLiveActivityStop() {
        MainTabBarController.mainTabBarController?.prepareForLiveActivityStopDeepLink()
    }

    // MARK: - Elements

    // MARK: editPageHeaderView

    private lazy var editPageHeaderView: HoundEditPageHeaderView = {
        let view = HoundEditPageHeaderView(huggingPriority: 300, compressionResistancePriority: 300)

        view.trailingButton.setImage(UIImage(systemName: "trash.circle"), for: .normal)
        view.trailingButton.addTarget(self, action: #selector(didTouchUpInsideRemoveLog), for: .touchUpInside)

        view.leadingButton.setImage(UIImage(systemName: "square.and.arrow.up.circle"), for: .normal)
        view.leadingButton.addTarget(self, action: #selector(didTouchUpInsideShareLog), for: .touchUpInside)

        return view
    }()

    private let logsAddLogManagerView: LogsAddLogManagerView = {
        let managerView = LogsAddLogManagerView()
        return managerView
    }()

    private lazy var backButton: HoundButton = {
        let button = HoundButton()
        button.staticCornerRadius = nil

        button.tintColor = UIColor.systemGray2
        button.setImage(UIImage(systemName: "arrow.backward.circle.fill"), for: .normal)
        button.setTitleColor(.systemBackground, for: .normal)
        button.backgroundCircleTintColor = UIColor.systemBackground

        button.addTarget(self, action: #selector(didTouchUpInsideBack), for: .touchUpInside)

        return button
    }()

    private lazy var saveLogButton: HoundButton = {
        let button = HoundButton()
        button.staticCornerRadius = nil

        button.tintColor = UIColor.systemBlue
        button.setImage(UIImage(systemName: "checkmark.circle.fill"), for: .normal)
        button.setTitleColor(.systemBackground, for: .normal)
        button.backgroundCircleTintColor = UIColor.systemBackground
        button.applyFloatingActionShadow()

        button.addTarget(self, action: #selector(didTouchUpInsideSaveLog), for: .touchUpInside)

        return button
    }()

    @objc private func didTouchUpInsideBack(_: Any) {
        if logsAddLogManagerView.isManagingLiveActivitySession {
            logsAddLogManagerView.persistLiveActivityData()
            dismiss(animated: true)
            return
        }
        guard logsAddLogManagerView.didUpdateInitialValues else {
            dismiss(animated: true)
            return
        }
        presentUnsavedChangesAlert()
    }

    @objc private func didTouchUpInsideSaveLog(_: Any) {
        if logsAddLogManagerView.isManagingLiveActivitySession {
            logsAddLogManagerView.persistLiveActivityData()
            if LiveActivityManager.shared.isActive,
               let data = LiveActivityManager.shared.stop() {
                logsAddLogManagerView.applyLiveActivityData(data)
            }
        }
        let newLog = logsAddLogManagerView.constructLog(showErrorIfFailed: true)

        guard let newLog else {
            return
        }

        // Check to see if we are updating or adding a log
        guard let dogUUIDToUpdate, logToUpdate != nil else {
            willCreateLog(dogUUIDs: newLog.dogUUIDs, log: newLog.log)
            return
        }

        willUpdateLog(dogUUID: dogUUIDToUpdate, log: newLog.log)
    }

    @objc private func didTouchUpInsideRemoveLog(_: Any) {
        guard let dogUUIDToUpdate else { return }
        guard let logToUpdate else { return }

        let removeLogConfirmation = HoundConfirmationAlertController(
            style: .delete,
            title: "Delete Log",
            message: "Are you sure you want to delete this log?",
            confirmHandler: { [weak self] in
                guard let self else { return }
                self.view.isUserInteractionEnabled = false

                LogsRequest.delete(
                    dogUUID: dogUUIDToUpdate,
                    logUUIDs: [logToUpdate.logUUID],
                    errorAlert: .automaticallyAlertOnlyForFailure
                ) { [weak self] responseStatus, _ in
                    guard let self else { return }
                    self.view.isUserInteractionEnabled = true
                    guard responseStatus != .failureResponse else {
                        return
                    }

                    self.dogManager.findDog(dogUUID: dogUUIDToUpdate)?
                        .logManager.removeLog(logUUID: logToUpdate.logUUID)
                    self.delegate?.didUpdateDogManager(
                        sender: Sender(source: self, lastLocation: self),
                        dogManager: self.dogManager
                    )
                    HapticsManager.notification(.warning)
                    DispatchQueue.main.async { [weak self] in
                        // Avoid retaining the view controller while waiting to dismiss
                        self?.dismiss(animated: true) {
                            // Wait for the view to be dismissed, then see if we should request any sort of review from the user
                            ShowBonusInformationManager.requestSurveyAppExperienceIfNeeded()
                        }
                    }
                }
            }
        )

        PresentationManager.enqueueViewController(removeLogConfirmation)
    }

    @objc private func didTouchUpInsideShareLog(_: Any) {
        guard let newLog = logsAddLogManagerView.constructLog(showErrorIfFailed: true) else {
            return
        }

        let dogNames = newLog.dogUUIDs.compactMap {
            dogManager.findDog(dogUUID: $0)?.dogName ?? Constant.Visual.Text.unknownName
        }

        ExportActivityViewManager.shareLog(dogNames: dogNames, log: newLog.log)
    }

    // MARK: - Properties

    var isManagingLiveActivitySession: Bool {
        return logsAddLogManagerView.isManagingLiveActivitySession
    }

    private weak var delegate: LogsAddLogDelegate?

    private var dogManager: DogManager = .init()
    private var dogUUIDToUpdate: UUID?
    private var logToUpdate: Log?
    private var isSaveLogButtonVisible: Bool = true

    private var pendingTriggerAutomationBannerContext: TriggerAutomationBannerContext?

    private var shouldAlwaysShowSaveLogButton: Bool { logToUpdate == nil }

    // MARK: - Main

    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
        modalPresentationStyle = .fullScreen
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true
        enableSwipeBackToDismiss = true
    }

    private func updateSaveLogButtonVisibility(animated: Bool = true) {
        guard shouldAlwaysShowSaveLogButton == false else {
            setSaveLogButtonVisible(true, animated: animated)
            return
        }

        setSaveLogButtonVisible(logsAddLogManagerView.didUpdateInitialValues, animated: animated)
    }

    private func setSaveLogButtonVisible(_ isVisible: Bool, animated: Bool) {
        guard isVisible != isSaveLogButtonVisible else { return }
        isSaveLogButtonVisible = isVisible

        let animations = {
            self.saveLogButton.alpha = isVisible ? 1 : 0
        }

        let completion: (Bool) -> Void = { _ in
            self.saveLogButton.isUserInteractionEnabled = isVisible
            self.saveLogButton.isAccessibilityElement = isVisible
        }

        if animated {
            UIView.animate(
                withDuration: Constant.Visual.Animation.showOrHideSingleElement,
                delay: 0,
                options: [.curveEaseInOut, .beginFromCurrentState],
                animations: animations,
                completion: completion
            )
        }
        else {
            animations()
            completion(true)
        }
    }

    override func calculateBaseBottomContentInset() -> CGFloat {
        view.layoutIfNeeded()

        let saveButtonTop = saveLogButton.frame.minY
        let backButtonTop = backButton.frame.minY
        let buttonTop = isSaveLogButtonVisible ? min(saveButtonTop, backButtonTop) : backButtonTop

        let distanceFromBottom = view.bounds.height - buttonTop

        return distanceFromBottom + Constant.Constraint.Spacing.absoluteVertInset
    }

    private var didEnsureInitialDropDownIsOpen = false

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        ensureInitialDropDownIsOpenIfNeeded()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        ensureInitialDropDownIsOpenIfNeeded()
    }

    private func ensureInitialDropDownIsOpenIfNeeded() {
        guard !didEnsureInitialDropDownIsOpen else { return }

        view.layoutIfNeeded()
        logsAddLogManagerView.layoutIfNeeded()

        didEnsureInitialDropDownIsOpen = logsAddLogManagerView.maybeAutoOpenInitialDropdownIfNeeded()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if logsAddLogManagerView.isManagingLiveActivitySession,
           LiveActivityManager.shared.isActive {
            logsAddLogManagerView.persistLiveActivityData()
        }
    }

    // MARK: - Setup

    func setup(delegate: LogsAddLogDelegate,
               dogManager: DogManager,
               dogUUIDToUpdate: UUID?,
               logToUpdate: Log?) {
        self.delegate = delegate
        self.dogManager = dogManager
        self.dogUUIDToUpdate = dogUUIDToUpdate
        self.logToUpdate = logToUpdate
        didEnsureInitialDropDownIsOpen = false

        logsAddLogManagerView.didUpdateInitialValuesHandler = { [weak self] in
            self?.updateSaveLogButtonVisibility()
        }

        if dogUUIDToUpdate != nil {
            // editPageHeaderView.setTitle("Edit Log")
            editPageHeaderView.isTrailingButtonEnabled = true
        }
        else {
            // editPageHeaderView.setTitle("Create Log")
            editPageHeaderView.isTrailingButtonEnabled = false
        }
        editPageHeaderView.setTitle("Log")

        editPageHeaderView.isLeadingButtonEnabled = dogUUIDToUpdate != nil

        logsAddLogManagerView.setup(delegate: self, dogManager: dogManager, dogUUIDToUpdate: dogUUIDToUpdate, logToUpdate: logToUpdate)

        updateSaveLogButtonVisibility(animated: false)
    }

    /// Prefill the add log view controller with initial values when logging from an alarm.
    func prefill(reminderUUID: UUID, dogUUID: UUID, logActionType: LogActionType, logStartDate: Date) {
        loadViewIfNeeded()
        logsAddLogManagerView.prefill(reminderUUID: reminderUUID, dogUUID: dogUUID, logActionType: logActionType, logStartDate: logStartDate)
    }

    func prefill(liveActivityData: LiveActivityManager.LiveActivityData, isActiveSession: Bool) {
        loadViewIfNeeded()
        logsAddLogManagerView.applyLiveActivityData(liveActivityData)
        logsAddLogManagerView.setManagingLiveActivitySession(isActiveSession)
    }

    func persistLiveActivityDataIfNeeded() {
        guard isViewLoaded else { return }
        logsAddLogManagerView.persistLiveActivityData()
    }

    // MARK: - Drop Down Handling

    @objc private func didTapScreen(sender: UITapGestureRecognizer) {
        logsAddLogManagerView.didTapScreen(sender: sender)
    }

    // MARK: - Add / Update Log Tasks

    private func willCreateLog(dogUUIDs: [UUID], log: Log) {
        saveLogButton.isLoading = true
        pendingTriggerAutomationBannerContext = nil

        let remindersToSkip: [(UUID, Reminder)] = logsAddLogManagerView.shouldSkipMatchingReminders
            ? logsAddLogManagerView.matchingRemindersToSkip
            : []

        var triggerRemindersByDogUUID: [UUID: [Reminder]] = [:]
        let completionTracker = CompletionTracker(
            numberOfTasks: dogUUIDs.count + remindersToSkip.count
        ) {
            // Each time a task completes, update the dog manager so everything else updates
            self.delegate?.didUpdateDogManager(
                sender: Sender(source: self, lastLocation: self),
                dogManager: self.dogManager
            )
        } completedAllTasksCompletionHandler: {
            self.pendingTriggerAutomationBannerContext = self.makeTriggerAutomationBannerContext(
                triggerRemindersByDogUUID: triggerRemindersByDogUUID
            )
            // create all the triggers silently in the background
            for (dogUUID, remindersToCreate) in triggerRemindersByDogUUID {
                guard let dog = self.dogManager.findDog(dogUUID: dogUUID) else {
                    return
                }

                // silently try to create trigger reminders
                RemindersRequest.create(
                    dogUUID: dogUUID,
                    dogReminders: remindersToCreate,
                    errorAlert: .automaticallyAlertForNone
                ) { createdReminders, responseStatus, _ in
                    guard responseStatus != .failureResponse else {
                        return
                    }
                    dog.reminderManager.addReminders(reminders: createdReminders)
                    self.delegate?.didUpdateDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                }
            }

            self.saveLogButton.isLoading = false
            HapticsManager.notification(.success)
            self.dismiss(animated: true) {
                // Request reviews or surveys after dismissal
                ShowBonusInformationManager.requestSurveyAppExperienceIfNeeded()
                self.enqueueAutomationBannerIfNeeded()
            }
        } failedTaskCompletionHandler: {
            self.saveLogButton.isLoading = false
        }

        for (dogUUID, matchingReminderToUpdate) in remindersToSkip {
            matchingReminderToUpdate.enableIsSkipping(skippedDate: log.logStartDate)

            RemindersRequest.update(
                dogUUID: dogUUID,
                dogReminders: [matchingReminderToUpdate],
                errorAlert: .automaticallyAlertOnlyForFailure
            ) { updatedReminders, responseStatus, _ in
                guard responseStatus != .failureResponse, let updatedReminder = updatedReminders.first else {
                    completionTracker.failedTask()
                    return
                }
                self.dogManager.findDog(dogUUID: dogUUID)?.reminderManager.addReminder(reminder: updatedReminder)
                completionTracker.completedTask()
            }
        }

        for dogUUID in dogUUIDs {
            // Each dog needs its own newLog object with its own unique UUID
            let logToCreate = log.copy() as? Log ?? Log()
            logToCreate.setUUID(UUID())

            LogsRequest.create(
                dogUUID: dogUUID,
                dogLogs: [logToCreate],
                errorAlert: .automaticallyAlertOnlyForFailure
            ) { createdLogs, responseStatus, _ in
                guard responseStatus != .failureResponse, let createdLog = createdLogs.first else {
                    completionTracker.failedTask()
                    return
                }

                // Request was successful, so add the new custom action name locally
                LocalConfiguration.addLogCustomAction(
                    logActionType: createdLog.logActionType,
                    logCustomActionName: createdLog.logCustomActionName
                )

                if let result = self.dogManager.findDog(dogUUID: dogUUID)?.logManager.addLog(log: createdLog, invokeDogTriggers: true) {
                    let reminders = result.reminders
                    let activatedTriggersToUpdate = result.triggers
                    if !reminders.isEmpty {
                        if triggerRemindersByDogUUID[dogUUID] != nil {
                            triggerRemindersByDogUUID[dogUUID]! += reminders // swiftlint:disable:this force_unwrapping
                        }
                        else {
                            triggerRemindersByDogUUID[dogUUID] = reminders
                        }
                    }
                    if !activatedTriggersToUpdate.isEmpty {
                        TriggersRequest.update(
                            dogUUID: dogUUID,
                            dogTriggers: activatedTriggersToUpdate,
                            errorAlert: .automaticallyAlertForNone
                        ) { updatedTriggers, responseStatus, _ in
                            guard responseStatus != .failureResponse else {
                                return
                            }
                            self.dogManager.findDog(dogUUID: dogUUID)?.triggerManager.addTriggers(dogTriggers: updatedTriggers)
                            self.delegate?.didUpdateDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                        }
                    }
                }

                completionTracker.completedTask()
            }
        }
    }

    private func willUpdateLog(dogUUID: UUID, log logToUpdate: Log) {
        saveLogButton.isLoading = true

        LogsRequest.update(
            dogUUID: dogUUID,
            dogLogs: [logToUpdate],
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { updatedLogs, responseStatus, _ in
            self.saveLogButton.isLoading = false
            guard responseStatus != .failureResponse, let updatedLog = updatedLogs.first else {
                return
            }

            // Request was successful, so store the custom action name locally
            LocalConfiguration.addLogCustomAction(
                logActionType: updatedLog.logActionType,
                logCustomActionName: updatedLog.logCustomActionName
            )

            self.dogManager.findDog(dogUUID: dogUUID)?
                .logManager.addLog(log: updatedLog, invokeDogTriggers: false)
            self.delegate?.didUpdateDogManager(
                sender: Sender(source: self, lastLocation: self),
                dogManager: self.dogManager
            )

            HapticsManager.notification(.success)
            self.dismiss(animated: true) {
                // Request reviews or surveys after dismissal
                ShowBonusInformationManager.requestSurveyAppExperienceIfNeeded()
            }
        }
    }

    // MARK: - Trigger Automation Banner

    private func makeTriggerAutomationBannerContext(
        triggerRemindersByDogUUID: [UUID: [Reminder]]
    ) -> TriggerAutomationBannerContext? {
        var totalReminderCount = 0
        var soonestReminderDetail: TriggerAutomationBannerContext.ReminderDetail?

        for (dogUUID, reminders) in triggerRemindersByDogUUID {
            guard let dog = dogManager.findDog(dogUUID: dogUUID) else { continue }

            for reminder in reminders {
                guard let executionDate = reminder.reminderExecutionDate else { continue }

                totalReminderCount += 1
                let detail = TriggerAutomationBannerContext.ReminderDetail(
                    reminderName: reminder.reminderActionType.convertToReadableName(
                        customActionName: reminder.reminderCustomActionName,
                        includeMatchingEmoji: true
                    ),
                    dogName: dog.dogName,
                    executionDate: executionDate
                )

                guard let currentSoonest = soonestReminderDetail else {
                    soonestReminderDetail = detail
                    continue
                }

                if executionDate < currentSoonest.executionDate {
                    soonestReminderDetail = detail
                }
            }
        }

        guard let soonestReminderDetail, totalReminderCount > 0 else {
            return nil
        }

        return TriggerAutomationBannerContext(
            totalReminderCount: totalReminderCount,
            soonestReminder: soonestReminderDetail
        )
    }

    private func enqueueAutomationBannerIfNeeded() {
        guard let context = pendingTriggerAutomationBannerContext else { return }
        pendingTriggerAutomationBannerContext = nil

        let timingDescription = automationBannerTimingDescription(for: context.soonestReminder.executionDate)
        let title: String
        let subtitle: String

        if context.totalReminderCount > 1 {
            title = Constant.Visual.BannerText.automationsActivatedTitle
            subtitle = Constant.Visual.BannerText.automationsActivatedSubtitle(
                reminderCount: context.totalReminderCount,
                reminderName: context.soonestReminder.reminderName,
                dogName: context.soonestReminder.dogName,
                relativeText: timingDescription.relativeText,
                absoluteText: timingDescription.absoluteText
            )
        }
        else {
            title = Constant.Visual.BannerText.automationActivatedTitle
            subtitle = Constant.Visual.BannerText.automationActivatedSubtitle(
                reminderName: context.soonestReminder.reminderName,
                dogName: context.soonestReminder.dogName,
                relativeText: timingDescription.relativeText,
                absoluteText: timingDescription.absoluteText
            )
        }

        PresentationManager.enqueueBanner(title: title, subtitle: subtitle, style: .success)
    }

    private func automationBannerTimingDescription(for executionDate: Date) -> (relativeText: String, absoluteText: String) {
        let absoluteText = executionDate.houndFormatted(
            .formatStyle(date: .abbreviated, time: .shortened),
            displayTimeZone: UserConfiguration.timeZone
        )

        let interval = executionDate.timeIntervalSince(Date())
        let relativeText: String

        if interval <= 0 {
            relativeText = "now"
        }
        else {
            let formattedInterval = interval.readable(
                abbreviationLevel: .short,
                maxComponents: 2,
                enforceSequentialComponents: true
            )
            relativeText = "in \(formattedInterval)"
        }

        return (relativeText: relativeText, absoluteText: absoluteText)
    }

    private struct TriggerAutomationBannerContext {
        struct ReminderDetail {
            let reminderName: String
            let dogName: String
            let executionDate: Date
        }

        let totalReminderCount: Int
        let soonestReminder: ReminderDetail
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBackground

        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        view.addSubview(saveLogButton)
        view.addSubview(backButton)

        containerView.addSubview(editPageHeaderView)
        containerView.addSubview(logsAddLogManagerView)

        let didTapScreenGesture = UITapGestureRecognizer(
            target: self,
            action: #selector(didTapScreen(sender:))
        )
        didTapScreenGesture.delegate = self
        didTapScreenGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(didTapScreenGesture)
    }

    override func setupConstraints() {
        super.setupConstraints()

        editPageHeaderView.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.top)
            make.leading.equalTo(containerView.snp.leading)
            make.trailing.equalTo(containerView.snp.trailing)
        }

        logsAddLogManagerView.snp.makeConstraints { make in
            make.top.equalTo(editPageHeaderView.snp.bottom)
            make.leading.equalTo(containerView.snp.leading)
            make.trailing.equalTo(containerView.snp.trailing)
            make.bottom.equalTo(containerView.snp.bottom)
        }

        saveLogButton.snp.makeConstraints { make in
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
            make.trailing.equalTo(view.safeAreaLayoutGuide.snp.trailing).inset(Constant.Constraint.Spacing.absoluteCircleHoriInset)
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.largeHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.largeMaxHeight)
            make.width.equalTo(saveLogButton.snp.height)
        }

        backButton.snp.makeConstraints { make in
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
            make.leading.equalTo(view.safeAreaLayoutGuide.snp.leading).offset(Constant.Constraint.Spacing.absoluteCircleHoriInset)
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.largeHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.largeMaxHeight)
            make.width.equalTo(backButton.snp.height)
        }
    }
}
