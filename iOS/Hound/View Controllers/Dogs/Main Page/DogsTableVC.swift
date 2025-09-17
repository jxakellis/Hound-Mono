//
//  DogsTableVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/1/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

protocol DogsTableVCDelegate: AnyObject {
    func shouldOpenDogMenu(dogUUID: UUID?)
    func shouldOpenReminderMenu(dogUUID: UUID, reminder: Reminder?)
    func shouldOpenTriggerMenu(dog: Dog, trigger: Trigger?)
    func didUpdateDogManager(sender: Sender, dogManager: DogManager)
    func shouldUpdateAlphaForButtons(alpha: Double)
}

final class DogsTableVC: HoundTableViewController {
    /// Wait 24 hours before showing the info bubble to a user that they can add info to their dog (assuming none of their dogs have any info)
    private static let dogInfoBubbleGracePeriod: TimeInterval = 60.0 * 60.0 * 24.0

    private struct DogInfoBubbleSnapshot: Equatable {
        let reminderCount: Int
        let automationCount: Int
        let contactCount: Int

        init(dog: Dog) {
            reminderCount = dog.reminderManager.dogReminders.count
            automationCount = dog.triggerManager.dogTriggers.count
            contactCount = dog.contactManager.dogContacts.count
        }
    }
    
    // MARK: - UIScrollViewDelegate
    
    override func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard let referenceContentOffsetY = referenceContentOffsetY else { return }
        
        // Sometimes the default contentOffset.y isn't 0.0, in testing it was -47.0, so we want to adjust that value to 0.0
        let adjustedContentOffsetY = scrollView.contentOffset.y - referenceContentOffsetY
        // When scrollView.contentOffset.y reaches the value of alphaConstant, the UI element's alpha is set to 0 and is hidden.
        let alphaConstant = 100.0
        let alpha: Double = max(1.0 - (adjustedContentOffsetY / alphaConstant), 0.0)
        delegate?.shouldUpdateAlphaForButtons(alpha: alpha)
        InfoBubbleManager.shared.updatePosition(.dogsAddInfo)
    }
    
    // MARK: - Properties
    
    private weak var delegate: DogsTableVCDelegate?

    private var loopTimer: Timer?

    private var dogInfoBubbleSnapshots: [UUID: DogInfoBubbleSnapshot] = [:]

    // MARK: - Dog Manager
    
    private(set) var dogManager: DogManager = .init()
    
    func setDogManager(sender: Sender, dogManager: DogManager) {
        self.dogManager = dogManager
        
        // possible senders
        // DogsAddDogReminderTVC
        // DogTVC
        // DogsVC
        if !(sender.lastLocation is DogsVC) {
            delegate?.didUpdateDogManager(sender: Sender(source: sender, lastLocation: self), dogManager: dogManager)
        }
        if !(sender.lastLocation is DogsReminderTVC), !(sender.source is DogsTableVC) {
            // source could be anything and could not be in view so no animation
            tableView.reloadData()
        }
        if sender.lastLocation is DogsReminderTVC {
            reloadVisibleCellsNextAlarmLabels()
        }

        let updatedDogUUIDs = updateDogInfoBubbleSnapshots(with: dogManager)
        refreshDogInfoBubbles(for: updatedDogUUIDs)

        // start up loop timer, normally done in view will appear but sometimes view has appeared and doesn't need a loop but then it can get a dogManager update which requires a loop. This happens due to reminder added in DogsIntroduction page.
        if viewIsBeingViewed == true, loopTimer == nil {
            loopTimer = Timer(fireAt: Date(), interval: 1.0, target: self, selector: #selector(reloadVisibleCellsNextAlarmLabels), userInfo: nil, repeats: true)
            
            if let loopTimer = loopTimer {
                RunLoop.main.add(loopTimer, forMode: .common)
            }
        }
        showAddInfoBubbleIfNeeded()
    }
    
    // MARK: - Main
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        tableView.register(DogTVC.self, forCellReuseIdentifier: DogTVC.reuseIdentifier)
        tableView.register(DogsReminderTVC.self, forCellReuseIdentifier: DogsReminderTVC.reuseIdentifier)
        tableView.contentInset.top = Constant.Constraint.Spacing.absoluteVertInset
        tableView.contentInset.bottom = Constant.Constraint.Spacing.absoluteVertInset
        tableView.allowsSelection = !dogManager.dogs.isEmpty
        
        tableView.refreshControl = UIRefreshControl()
        tableView.refreshControl?.addTarget(self, action: #selector(refreshTableData), for: .valueChanged)
    }
    
    private var viewIsBeingViewed: Bool = false
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewIsBeingViewed = true
        
        // not in view so no animation
        tableView.reloadData()
        
        loopTimer = Timer(fireAt: Date(), interval: 1.0, target: self, selector: #selector(reloadVisibleCellsNextAlarmLabels), userInfo: nil, repeats: true)
        
        if let loopTimer = loopTimer {
            RunLoop.main.add(loopTimer, forMode: .common)
        }
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        showAddInfoBubbleIfNeeded()
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        viewIsBeingViewed = false
        
        loopTimer?.invalidate()
        loopTimer = nil
        InfoBubbleManager.shared.hide(.dogsAddInfo, animated: animated)
    }
    
    // MARK: - Setup
    
    func setup(delegate: DogsTableVCDelegate) {
        self.delegate = delegate
    }
    
    // MARK: - Functions
    
    @objc private func reloadVisibleCellsNextAlarmLabels() {
        guard tableView.visibleCells.isEmpty == false else {
            loopTimer?.invalidate()
            loopTimer = nil
            return
        }
        
        for cell in tableView.visibleCells {
            (cell as? DogsReminderTVC)?.reloadNextAlarmLabel()
        }
    }
    
    /// Makes a query to the server to retrieve new information then refreshed the tableView
    @objc private func refreshTableData() {
        PresentationManager.beginFetchingInformationIndicator()
        DogsRequest.get(errorAlert: .automaticallyAlertOnlyForFailure, dogManager: dogManager) { fetchedDogManager, responseStatus, _ in
            PresentationManager.endFetchingInformationIndicator {
                // end refresh first otherwise there will be a weird visual issue
                self.tableView.refreshControl?.endRefreshing()
                
                guard responseStatus != .failureResponse, let fetchedDogManager = fetchedDogManager else {
                    return
                }
                
                if responseStatus == .successResponse {
                    PresentationManager.enqueueBanner(title: Constant.Visual.BannerText.successRefreshRemindersTitle, subtitle: Constant.Visual.BannerText.successRefreshRemindersSubtitle, style: .success)
                }
                else {
                    if OfflineModeManager.shared.hasDisplayedOfflineModeBanner == true {
                        // If OfflineModeManager has displayed its banner that indicates its turning on, then we are safe to display this banner. Otherwise, we would run the risk of both of these banners displaying if its the first time enterin offline mode.
                        PresentationManager.enqueueBanner(title: Constant.Visual.BannerText.infoRefreshOnHoldTitle, subtitle: Constant.Visual.BannerText.infoRefreshOnHoldSubtitle, style: .info)
                    }
                }
                
                self.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: fetchedDogManager)
                self.tableView.reloadData()
                self.showAddInfoBubbleIfNeeded()
            }
        }
    }
    
    private func showAddInfoBubbleIfNeeded() {
        guard dogManager.dogs.isEmpty == false else {
            InfoBubbleManager.shared.hide(.dogsAddInfo, animated: true)
            return
        }
        
        guard dogManager.dogs.allSatisfy({ $0.hasInfo == false }) else {
            InfoBubbleManager.shared.hide(.dogsAddInfo, animated: true)
            return
        }
        
        guard let firstDog = dogManager.dogs.first else { return }
        
        guard Date().timeIntervalSince(firstDog.dogCreated) > Self.dogInfoBubbleGracePeriod else {
            InfoBubbleManager.shared.hide(.dogsAddInfo, animated: true)
            return
        }
        
        let indexPath = IndexPath(row: 0, section: 0)
        guard tableView.cellForRow(at: indexPath) is DogTVC else { return }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + Constant.Visual.InfoBubble.showDelay) { [weak self] in
            guard let self = self else { return }
            guard MainTabBarController.isDisplayingTab(.reminders) else { return }
            guard self.viewIfLoaded?.window != nil else { return }
            guard self.dogManager.dogs.isEmpty == false else { return }
            guard self.dogManager.dogs.allSatisfy({ $0.hasInfo == false }) else { return }
            guard let firstDog = self.dogManager.dogs.first else { return }
            guard Date().timeIntervalSince(firstDog.dogCreated) > Self.dogInfoBubbleGracePeriod else { return }
            guard let cell = self.tableView.cellForRow(at: indexPath) as? DogTVC else { return }
            InfoBubbleManager.shared.showIfNeeded(
                .dogsAddInfo,
                for: cell.containerView,
                style: .blue,
                dismiss: .tapAnywhere,
                placement: .below
            )
        }
    }
    
    private func willShowDogActionSheet(cell: DogTVC, indexPath _: IndexPath) {
        guard let dog = cell.dog, let section = dogManager.dogs.firstIndex(where: { dog in
            dog.dogUUID == dog.dogUUID
        }) else { return }
        
        let alertController = HoundAlertController(
            title: dog.dogName,
            message: "What would you like to do?"
        )
        
        let cancelAlertAction = HoundAlertController.Action(title: "Cancel", style: .cancel, handler: nil)
        
        //        let addReminderAlertAction = HoundAlertController.Action(title: "Add Reminder", style: .default) { _ in
        //            self.delegate?.shouldOpenReminderMenu(dogUUID: dogUUID, reminder: nil)
        //        }
        //        let addTriggerAlertAction = HoundAlertController.Action(title: "Add Automation", style: .default) { _ in
        //            self.delegate?.shouldOpenTriggerMenu(dog: dog, trigger: nil)
        //        }
        
        let editAlertAction = HoundAlertController.Action(
            title: "Edit",
            style: .default
        ) { _ in
            self.delegate?.shouldOpenDogMenu(dogUUID: dog.dogUUID)
        }
        
        let removeAlertAction = HoundAlertController.Action(title: "Delete", style: .destructive) { _ in
            // REMOVE CONFIRMATION
            let removeDogConfirmation = HoundAlertController(
                title: "Delete \(dog.dogName)",
                message: "Are you sure you want to delete \(dog.dogName)? All logs, reminders, and automations for this dog will also be deleted"
            )
            
            let confirmRemoveDogAlertAction = HoundAlertController.Action(title: "Delete", style: .destructive) { _ in
                DogsRequest.delete(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dog.dogUUID) { responseStatus, _ in
                    guard responseStatus != .failureResponse else {
                        return
                    }
                    self.dogManager.removeDog(dogUUID: dog.dogUUID)
                    self.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                    self.tableView.deleteSections([section], with: .automatic)
                }
            }
            
            let confirmCancelRemoveDogAlertAction = HoundAlertController.Action(title: "Cancel", style: .cancel, handler: nil)
            
            removeDogConfirmation.addAction(confirmRemoveDogAlertAction)
            removeDogConfirmation.addAction(confirmCancelRemoveDogAlertAction)
            
            PresentationManager.enqueueViewController(removeDogConfirmation)
        }
        
        //        alertController.addAction(addReminderAlertAction)
        //        alertController.addAction(addTriggerAlertAction)
        
        alertController.addAction(editAlertAction)
        
        alertController.addAction(removeAlertAction)
        
        alertController.addAction(cancelAlertAction)
        
        PresentationManager.enqueueViewController(alertController)
    }
    
    /// Called when a reminder is tapped by the user, display an action sheet of possible modifcations to the alarm/reminder.
    private func willShowReminderActionSheet(cell: DogsReminderTVC, indexPath: IndexPath) {
        guard let dogUUID = cell.dogUUID, let dog = dogManager.findDog(dogUUID: dogUUID) else { return }
        
        guard let reminder = cell.reminder else { return }
        
        let alertControllerTitle = "\(reminder.reminderActionType.convertToReadableName(customActionName: reminder.reminderCustomActionName)) for \(dog.dogName)"
        
        var alertControllerDescription = ""
        if !reminder.reminderIsEnabled {
            alertControllerDescription += "Currently, reminder is disabled and will not sound"
        }
        if reminder.reminderIsEnabled && !reminder.willReceiveAlarmPushNotifications {
            alertControllerDescription += alertControllerDescription.isEmpty ? "" : "\n"
            alertControllerDescription += "Currently, you will NOT receive push notifications for this reminder"
        }
        if reminder.reminderIsTriggerResult {
            alertControllerDescription += alertControllerDescription.isEmpty ? "" : "\n"
            alertControllerDescription += "Reminder was created by an automation and cannot be edited"
        }
        let selectedReminderAlertController = HoundAlertController(title: alertControllerTitle, message: alertControllerDescription)
        
        let cancelAlertAction = HoundAlertController.Action(title: "Cancel", style: .cancel, handler: nil)
        
        let editAlertAction = HoundAlertController.Action(title: "Edit", style: .default) { _ in
            self.delegate?.shouldOpenReminderMenu(dogUUID: dogUUID, reminder: reminder)
        }
        
        let removeAlertAction = HoundAlertController.Action(title: "Delete", style: .destructive) { _ in
            let removeReminderConfirmation = HoundAlertController(
                title: "Delete \(reminder.reminderActionType.convertToReadableName(customActionName: reminder.reminderCustomActionName))",
                message: "Are you sure you want to delete \(reminder.reminderActionType.convertToReadableName(customActionName: reminder.reminderCustomActionName))?"
            )
            
            let removeReminderConfirmationRemove = HoundAlertController.Action(title: "Delete", style: .destructive) { _ in
                RemindersRequest.delete(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dog.dogUUID, reminderUUIDs: [reminder.reminderUUID]) { responseStatus, _ in
                    guard responseStatus != .failureResponse else {
                        return
                    }
                    
                    let numReminders = self.dogManager.dogs[indexPath.section].reminderManager.dogReminders.count
                    if numReminders > 1 && indexPath.row == numReminders {
                        // there is a reminder above its its the new bottom, so it needs its corners rounded
                        let aboveReminderCell = self.tableView.cellForRow(at: IndexPath(row: indexPath.row - 1, section: indexPath.section)) as? DogsReminderTVC
                        if let aboveReminderCell = aboveReminderCell {
                            UIView.transition(
                                with: aboveReminderCell.containerView,
                                duration: Constant.Visual.Animation.showOrHideSingleElement,
                                options: [.transitionCrossDissolve, .curveEaseInOut]
                            ) {
                                aboveReminderCell.containerView.roundCorners(setCorners: .bottom)
                            }
                        }
                    }
                    dog.reminderManager.removeReminder(reminderUUID: reminder.reminderUUID)
                    self.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                    self.tableView.deleteRows(at: [indexPath], with: .automatic)
                }
            }
            
            let removeReminderConfirmationCancel = HoundAlertController.Action(title: "Cancel", style: .cancel, handler: nil)
            
            removeReminderConfirmation.addAction(removeReminderConfirmationRemove)
            removeReminderConfirmation.addAction(removeReminderConfirmationCancel)
            
            PresentationManager.enqueueViewController(removeReminderConfirmation)
        }
        
        let skipOnceAlertAction = HoundAlertController.Action(
            title: "Skip Once",
            style: .default
        ) { [weak self] _ in
            guard let self = self else { return }
            self.userSkippedReminderOnce(dogUUID: dog.dogUUID, reminder: reminder)
            PresentationManager.enqueueBanner(title: "Skipped \(reminder.reminderActionType.convertToReadableName(customActionName: reminder.reminderCustomActionName)) Once", subtitle: nil, style: .success)
        }
        
        // DETERMINES IF ITS A LOG BUTTON OR UNDO LOG BUTTON
        let shouldUndoLogOrUnskip: Bool = {
            guard reminder.reminderIsEnabled == true && !reminder.snoozeComponents.isSnoozing else {
                return false
            }
            
            return (reminder.reminderType == .weekly && reminder.weeklyComponents.isSkipping) || (reminder.reminderType == .monthly && reminder.monthlyComponents.isSkipping)
        }()
        
        let shouldShowSkipOnceAction: Bool = {
            guard shouldUndoLogOrUnskip == false else {
                return false
            }
            
            guard reminder.reminderIsEnabled == true, !reminder.snoozeComponents.isSnoozing, reminder.reminderType != .oneTime else {
                return false
            }
            
            return true
        }()
        
        // STORES LOG BUTTON(S)
        var alertActionsForLog: [HoundAlertController.Action] = []
        
        // ADD LOG BUTTONS (MULTIPLE IF POTTY OR OTHER SPECIAL CASE)
        if shouldUndoLogOrUnskip == true {
            let logToUndo = findLogFromSkippedReminder(dog: dog, reminder: reminder)
            
            let logAlertAction = HoundAlertController.Action(
                title: logToUndo != nil ? "Undo Log" : "Undo Skip",
                style: .default
            ) { _ in
                self.userSelectedUnskipReminder(dog: dog, reminder: reminder)
                
                let bannerTitle = (logToUndo != nil
                                   ? "Undid "
                                   : "Unskipped ")
                + (reminder.reminderActionType.convertToReadableName(customActionName: reminder.reminderCustomActionName))
                PresentationManager.enqueueBanner(title: bannerTitle, subtitle: nil, style: .success)
            }
            alertActionsForLog.append(logAlertAction)
        }
        else {
            // Cant convert a reminderActionType of potty directly to logActionType, as it has serveral possible outcomes. Otherwise, logActionType and reminderActionType 1:1
            let logActionTypes: [LogActionType] = reminder.reminderActionType.associatedLogActionTypes
            
            for logActionType in logActionTypes {
                let fullReadableName = logActionType.convertToReadableName(customActionName: reminder.reminderCustomActionName, includeMatchingEmoji: true)
                let logAlertAction = HoundAlertController.Action(
                    title: logActionTypes.count <= 1 ? "Log" : fullReadableName,
                    style: .default
                ) { _ in
                    self.userPreemptivelyLoggedReminder(dogUUID: dog.dogUUID, reminder: reminder, logActionType: logActionType)
                    PresentationManager.enqueueBanner(title: "Logged \(fullReadableName)", subtitle: nil, style: .success)
                }
                alertActionsForLog.append(logAlertAction)
            }
        }
        
        for logAlertAction in alertActionsForLog {
            selectedReminderAlertController.addAction(logAlertAction)
        }
        
        if shouldShowSkipOnceAction == true {
            selectedReminderAlertController.addAction(skipOnceAlertAction)
        }
        
        if reminder.reminderIsTriggerResult == false {
            selectedReminderAlertController.addAction(editAlertAction)
        }
        
        selectedReminderAlertController.addAction(removeAlertAction)
        
        selectedReminderAlertController.addAction(cancelAlertAction)
        
        PresentationManager.enqueueViewController(selectedReminderAlertController)
    }
    
    /// The user went to log/skip a reminder on the reminders page. Must updating skipping data and add a log.
    private func userPreemptivelyLoggedReminder(dogUUID: UUID, reminder reminderToUpdate: Reminder, logActionType: LogActionType) {
        let logToCreate = Log(logActionTypeId: logActionType.logActionTypeId, logCustomActionName: reminderToUpdate.reminderCustomActionName, logStartDate: Date(), logCreatedByReminderUUID: nil)
        
        func handleLogCreation() {
            LogsRequest.create(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dogUUID, dogLogs: [logToCreate]) { createdLogs, responseStatus, _ in
                guard responseStatus != .failureResponse, let createdLog = createdLogs.first else {
                    return
                }
                
                handleTriggerCreation(createdLog: createdLog)
            }
        }
        
        func handleTriggerCreation(createdLog: Log) {
            let result = self.dogManager.findDog(dogUUID: dogUUID)?.logManager.addLog(log: createdLog, invokeDogTriggers: true)
            self.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
            self.tableView.reloadData()
            
            guard let result = result else {
                self.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                self.tableView.reloadData()
                return
            }
            
            let remindersToCreate = result.reminders
            let activatedTriggersToUpdate = result.triggers
            
            if !remindersToCreate.isEmpty {
                // silently try to create trigger reminders
                RemindersRequest.create(errorAlert: .automaticallyAlertForNone, dogUUID: dogUUID, dogReminders: remindersToCreate) { createdReminders, responseStatus, _ in
                    guard responseStatus != .failureResponse else {
                        return
                    }
                    self.dogManager.findDog(dogUUID: dogUUID)?.reminderManager.addReminders(reminders: createdReminders)
                    self.delegate?.didUpdateDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                    self.tableView.reloadData()
                }
            }
            if !activatedTriggersToUpdate.isEmpty {
                TriggersRequest.update(errorAlert: .automaticallyAlertForNone, dogUUID: dogUUID, dogTriggers: activatedTriggersToUpdate) { updatedTriggers, responseStatus, _ in
                    guard responseStatus != .failureResponse else {
                        return
                    }
                    self.dogManager.findDog(dogUUID: dogUUID)?.triggerManager.addTriggers(dogTriggers: updatedTriggers)
                    self.delegate?.didUpdateDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                    self.tableView.reloadData()
                }
            }
        }
        
        // special case. Once a oneTime reminder executes/ is skipped, it must be delete. Therefore there are special server queries.
        if reminderToUpdate.reminderType == .oneTime {
            RemindersRequest.delete(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dogUUID, reminderUUIDs: [reminderToUpdate.reminderUUID]) { responseStatus, _ in
                guard responseStatus != .failureResponse else {
                    return
                }
                
                if let dogSection = self.dogManager.dogs.firstIndex(where: { $0.dogUUID == dogUUID }),
                   let reminderIndex = self.dogManager.dogs[dogSection].reminderManager.dogReminders.firstIndex(where: { $0.reminderUUID == reminderToUpdate.reminderUUID }) {
                    let indexPath = IndexPath(row: reminderIndex + 1, section: dogSection)
                    
                    let numReminders = self.dogManager.dogs[indexPath.section].reminderManager.dogReminders.count
                    if numReminders > 1, indexPath.row == numReminders {
                        // there is a reminder above its its the new bottom, so it needs its corners rounded
                        let aboveReminderCell = self.tableView.cellForRow(at: IndexPath(row: indexPath.row - 1, section: indexPath.section)) as? DogsReminderTVC
                        if let aboveReminderCell = aboveReminderCell {
                            UIView.transition(
                                with: aboveReminderCell.containerView,
                                duration: Constant.Visual.Animation.showOrHideSingleElement,
                                options: [.transitionCrossDissolve, .curveEaseInOut]
                            ) {
                                aboveReminderCell.containerView.roundCorners(setCorners: .bottom)
                            }
                        }
                    }
                    self.dogManager.dogs[dogSection].reminderManager.removeReminder(reminderUUID: reminderToUpdate.reminderUUID)
                    self.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                    self.tableView.deleteRows(at: [indexPath], with: .automatic)
                }
                else {
                    self.dogManager.findDog(dogUUID: dogUUID)?.reminderManager.removeReminder(reminderUUID: reminderToUpdate.reminderUUID)
                    self.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                    self.tableView.reloadData()
                }
                
                handleLogCreation()
            }
        }
        else {
            reminderToUpdate.enableIsSkipping(skippedDate: Date())
            
            RemindersRequest.update(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dogUUID, dogReminders: [reminderToUpdate]) { updatedReminders, responseStatus, _ in
                guard responseStatus != .failureResponse,
                      let updatedReminder = updatedReminders.first else {
                    return
                }
                
                self.dogManager.findDog(dogUUID: dogUUID)?.reminderManager.addReminder(reminder: updatedReminder)
                self.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                self.tableView.reloadData()
                
                handleLogCreation()
            }
        }
    }
    
    /// The user went to log/skip a reminder on the reminders page. Must updating skipping data and add a log.
    private func userSkippedReminderOnce(dogUUID: UUID, reminder reminderToUpdate: Reminder) {
        guard reminderToUpdate.reminderType != .oneTime else { return }
        
        reminderToUpdate.enableIsSkipping(skippedDate: Date())
        
        RemindersRequest.update(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dogUUID, dogReminders: [reminderToUpdate]) { updatedReminders, responseStatus, _ in
            guard responseStatus != .failureResponse, let updatedReminder = updatedReminders.first else {
                return
            }
            
            self.dogManager.findDog(dogUUID: dogUUID)?.reminderManager.addReminder(reminder: updatedReminder)
            self.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
            self.tableView.reloadData()
        }
    }
    
    /// If a reminder was skipped, it could have either been a preemptive log (meaning there was a log created) or it was skipped without a log. Thus, locate the log if it exists.
    private func findLogFromSkippedReminder(dog: Dog, reminder: Reminder) -> Log? {
        // this is the time that the reminder's next alarm was skipped. at this same moment, a log was added. If this log is still there, with it's date unmodified by the user, then we remove it.
        let dateOfLogToRemove: Date? = {
            if reminder.reminderType == .weekly {
                return reminder.weeklyComponents.skippedDate
            }
            else if reminder.reminderType == .monthly {
                return reminder.monthlyComponents.skippedDate
            }
            
            return nil
        }()
        
        guard let dateOfLogToRemove = dateOfLogToRemove else {
            return nil
        }
        
        // find log that is incredibly close the time where the reminder was skipped, once found, then we delete it.
        let logToRemove = dog.logManager.dogLogs.first(where: { log in
            abs(dateOfLogToRemove.distance(to: log.logStartDate)) < 0.001
        })
        
        return logToRemove
    }
    
    /// The user went to unlog/unskip a reminder on the reminders page. Must update skipping information. Note: only weekly/monthly reminders can be skipped therefore only they can be unskipped.
    private func userSelectedUnskipReminder(dog: Dog, reminder reminderToUpdate: Reminder) {
        // we can only unskip a weekly/monthly reminder that is currently isSkipping == true
        guard (reminderToUpdate.reminderType == .weekly && reminderToUpdate.weeklyComponents.isSkipping == true) || (reminderToUpdate.reminderType == .monthly && reminderToUpdate.monthlyComponents.isSkipping == true) else { return }
        
        reminderToUpdate.disableIsSkipping()
        
        RemindersRequest.update(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dog.dogUUID, dogReminders: [reminderToUpdate]) { updatedReminders, responseStatusReminderUpdate, _ in
            guard responseStatusReminderUpdate != .failureResponse, let updatedReminder = updatedReminders.first else {
                return
            }
            
            self.dogManager.findDog(dogUUID: dog.dogUUID)?.reminderManager.addReminder(reminder: updatedReminder)
            self.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
            self.tableView.reloadData()
            
            // find log that is incredibly close the time where the reminder was skipped, once found, then we delete it.
            guard let logToRemove = self.findLogFromSkippedReminder(dog: dog, reminder: updatedReminder) else {
                return
            }
            
            // log to remove from unlog event. Attempt to delete the log server side
            LogsRequest.delete(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dog.dogUUID, logUUIDs: [logToRemove.logUUID]) { responseStatusLogDelete, _ in
                guard responseStatusLogDelete != .failureResponse else {
                    return
                }
                
                self.dogManager.findDog(dogUUID: dog.dogUUID)?.logManager.removeLog(logUUID: logToRemove.logUUID)
                self.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                self.tableView.reloadData()
            }
        }
    }
    
    override func didUpdateUserTimeZone() {
        tableView.reloadData()
    }
    
    // MARK: - Table View Data Source
    
    override func numberOfSections(in _: UITableView) -> Int {
        dogManager.dogs.count
    }
    
    override func tableView(_: UITableView, numberOfRowsInSection section: Int) -> Int {
        guard dogManager.dogs.isEmpty == false else {
            return 0
        }
        
        return dogManager.dogs[section].reminderManager.dogReminders.count + 1
    }
    
    override func tableView(_: UITableView, heightForHeaderInSection _: Int) -> CGFloat {
        return Constant.Constraint.Spacing.contentTallIntraVert
    }
    
    override func tableView(_: UITableView, viewForHeaderInSection _: Int) -> UIView? {
        let footer = HoundHeaderFooterView()
        return footer
    }
    
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard dogManager.dogs.isEmpty == false else {
            return HoundTableViewCell()
        }
        
        let cell = indexPath.row == 0
        ? tableView.dequeueReusableCell(withIdentifier: DogTVC.reuseIdentifier, for: indexPath)
        : tableView.dequeueReusableCell(withIdentifier: DogsReminderTVC.reuseIdentifier, for: indexPath)
        
        if let castedCell = cell as? DogTVC {
            configureDogCell(castedCell, with: dogManager.dogs[indexPath.section])
        }
        else if let castedCell = cell as? DogsReminderTVC {
            castedCell.setup(dogUUID: dogManager.dogs[indexPath.section].dogUUID, reminder: dogManager.dogs[indexPath.section].reminderManager.dogReminders[indexPath.row - 1])
            
            // This cell is a bottom cell
            if indexPath.row == dogManager.dogs[indexPath.section].reminderManager.dogReminders.count {
                castedCell.containerView.roundCorners(setCorners: .bottom)
            }
            else {
                castedCell.containerView.roundCorners(setCorners: .none)
            }
        }
        
        return cell
    }
    
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        
        guard dogManager.dogs.isEmpty == false else { return }
        
        if indexPath.row == 0, let dogsDogDisplayTableViewCell = tableView.cellForRow(at: indexPath) as? DogTVC {
            willShowDogActionSheet(cell: dogsDogDisplayTableViewCell, indexPath: indexPath)
        }
        else if indexPath.row > 0, let dogsReminderDisplayTableViewCell = tableView.cellForRow(at: indexPath) as? DogsReminderTVC {
            willShowReminderActionSheet(cell: dogsReminderDisplayTableViewCell, indexPath: indexPath)
        }
    }
    
    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete, dogManager.dogs.isEmpty == false else { return }
        var removeConfirmation: HoundAlertController?
        
        // delete dog
        if indexPath.row == 0, let dogCell = tableView.cellForRow(at: indexPath) as? DogTVC, let dog = dogCell.dog {
            // cell in question
            
            removeConfirmation = HoundAlertController(
                title: "Delete \(dog.dogName)",
                message: "Are you sure you want to delete \(dog.dogName)? All logs, reminders, and automations for this dog will also be deleted"
            )
            
            let removeAlertAction = HoundAlertController.Action(title: "Delete", style: .destructive) { _ in
                DogsRequest.delete(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dog.dogUUID) { responseStatus, _ in
                    guard responseStatus != .failureResponse else {
                        return
                    }
                    
                    self.dogManager.removeDog(dogUUID: dog.dogUUID)
                    self.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                    self.tableView.deleteSections([indexPath.section], with: .automatic)
                    self.view.setNeedsLayout()
                    UIView.animate(
                        withDuration: Constant.Visual.Animation.moveMultipleElements,
                        delay: 0,
                        usingSpringWithDamping: Constant.Visual.Animation.defaultSpringDamping,
                        initialSpringVelocity: Constant.Visual.Animation.defaultSpringVelocity,
                        options: [.curveEaseInOut, .beginFromCurrentState],
                        animations: { [weak self] in
                            self?.view.layoutIfNeeded()
                        },
                        completion: nil
                    )
                }
            }
            let cancelAlertAction = HoundAlertController.Action(title: "Cancel", style: .cancel, handler: nil)
            removeConfirmation?.addAction(removeAlertAction)
            removeConfirmation?.addAction(cancelAlertAction)
        }
        // delete reminder
        if indexPath.row > 0, let reminderCell = tableView.cellForRow(at: indexPath) as? DogsReminderTVC, let dogUUID = reminderCell.dogUUID, let dog: Dog = dogManager.findDog(dogUUID: dogUUID), let reminder = reminderCell.reminder {
            removeConfirmation = HoundAlertController(
                title: "Delete \(reminder.reminderActionType.convertToReadableName(customActionName: reminder.reminderCustomActionName))",
                message: "Are you sure you want to delete \(reminder.reminderActionType.convertToReadableName(customActionName: reminder.reminderCustomActionName))?"
            )
            
            let removeAlertAction = HoundAlertController.Action(title: "Delete", style: .destructive) { _ in
                RemindersRequest.delete(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dogUUID, reminderUUIDs: [reminder.reminderUUID]) { responseStatus, _ in
                    guard responseStatus != .failureResponse else {
                        return
                    }
                    
                    let numReminders = self.dogManager.dogs[indexPath.section].reminderManager.dogReminders.count
                    if numReminders > 1 && indexPath.row == numReminders {
                        // there is a reminder above its its the new bottom, so it needs its corners rounded
                        let aboveReminderCell = tableView.cellForRow(at: IndexPath(row: indexPath.row - 1, section: indexPath.section)) as? DogsReminderTVC
                        if let aboveReminderCell = aboveReminderCell {
                            UIView.transition(
                                with: aboveReminderCell.containerView,
                                duration: Constant.Visual.Animation.showOrHideSingleElement,
                                options: [.transitionCrossDissolve, .curveEaseInOut]
                            ) {
                                aboveReminderCell.containerView.roundCorners(setCorners: .bottom)
                            }
                        }
                    }
                    dog.reminderManager.removeReminder(reminderUUID: reminder.reminderUUID)
                    self.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                    self.tableView.deleteRows(at: [indexPath], with: .automatic)
                }
            }
            let cancelAlertAction = HoundAlertController.Action(title: "Cancel", style: .cancel, handler: nil)
            removeConfirmation?.addAction(removeAlertAction)
            removeConfirmation?.addAction(cancelAlertAction)
        }
        
        if let removeConfirmation = removeConfirmation {
            PresentationManager.enqueueViewController(removeConfirmation)
        }
    }
    
    override func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        guard dogManager.dogs.isEmpty == false else { return nil }
        
        let deleteAction = UIContextualAction(style: .destructive, title: nil) { [weak self] _, _, completion in
            self?.tableView(tableView, commit: .delete, forRowAt: indexPath)
            completion(true)
        }
        deleteAction.image = UIImage(systemName: "trash")
        
        return UISwipeActionsConfiguration(actions: [deleteAction])
    }
    
    override func tableView(_: UITableView, canEditRowAt _: IndexPath) -> Bool {
        dogManager.dogs.count >= 1
    }

    // MARK: - Dog Cell Management

    private func updateDogInfoBubbleSnapshots(with dogManager: DogManager) -> Set<UUID> {
        var updatedDogUUIDs: Set<UUID> = []
        var newSnapshots: [UUID: DogInfoBubbleSnapshot] = [:]

        for dog in dogManager.dogs {
            let snapshot = DogInfoBubbleSnapshot(dog: dog)
            if dogInfoBubbleSnapshots[dog.dogUUID] != snapshot {
                updatedDogUUIDs.insert(dog.dogUUID)
            }
            newSnapshots[dog.dogUUID] = snapshot
        }

        dogInfoBubbleSnapshots = newSnapshots
        return updatedDogUUIDs
    }

    private func refreshDogInfoBubbles(for dogUUIDs: Set<UUID>) {
        guard dogUUIDs.isEmpty == false else { return }
        guard isViewLoaded else { return }

        for (sectionIndex, dog) in dogManager.dogs.enumerated() where dogUUIDs.contains(dog.dogUUID) {
            let indexPath = IndexPath(row: 0, section: sectionIndex)
            guard let dogCell = tableView.cellForRow(at: indexPath) as? DogTVC else { continue }

            dogCell.updateInfoBubbles(
                reminderCount: dog.reminderManager.dogReminders.count,
                automationCount: dog.triggerManager.dogTriggers.count,
                contactCount: dog.contactManager.dogContacts.count
            )

            if dog.reminderManager.dogReminders.isEmpty {
                dogCell.containerExtraBackgroundView.isHidden = true
            }
            else {
                dogCell.containerExtraBackgroundView.isHidden = false
            }
        }
    }

    private func configureDogCell(_ cell: DogTVC, with dog: Dog) {
        cell.setup(dog: dog)
        cell.containerView.roundCorners(setCorners: .all)
        cell.containerExtraBackgroundView.roundCorners(setCorners: .top)

        if dog.reminderManager.dogReminders.isEmpty {
            // if there is a reminder cell below this cell, we want to the white background of the reminder cell to "continuously" flow from the reminder cell to under this cell. the only way we can make that happen, is having a white background layer below out blue table view cell (which appears if there is a cell below this)
            cell.containerExtraBackgroundView.isHidden = true
        }
        else {
            cell.containerExtraBackgroundView.isHidden = false
        }
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        tableView.backgroundColor = UIColor.secondarySystemBackground
        
        super.setupGeneratedViews()
    }
    
    override func addSubViews() {
        super.addSubViews()
    }
    
    override func setupConstraints() {
        super.setupConstraints()
    }
}
