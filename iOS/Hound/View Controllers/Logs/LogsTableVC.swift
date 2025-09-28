//
//  LogsTableVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 4/17/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

protocol LogsTableVCDelegate: AnyObject {
    func didUpdateDogManager(sender: Sender, dogManager: DogManager)
    func didSelectLog(dogUUID: UUID, log: Log)
    func shouldUpdateNoLogsRecorded(isHidden: Bool)
    func logsTableViewController(_ controller: LogsTableVC, didScrollWithNormalizedOffset normalizedOffset: CGFloat)
    func updateFilterLogsButton()
}

final class LogsTableVC: HoundTableViewController, LogTVCDelegate {
    private struct ComputedLogsData {
        let groupedLogs: [[(UUID, Log)]]
        let sectionOffsets: [Int]
        let totalCount: Int
    }
    
    // MARK: - LogTVCDelegate
    
    func didUpdateLogLikes(sender: Sender, dogUUID: UUID, log: Log) {
        if let dog = dogManager.findDog(dogUUID: dogUUID) {
            dog.logManager.addLogs(logs: [log], invokeDogTriggers: false)
        }
        // Ensure our local data source reflects the updated like state so that
        // when cells are reused, they display the correct heart selection.
        for sectionIndex in 0..<allLogsGroupedByDate.count {
            if let rowIndex = allLogsGroupedByDate[sectionIndex]
                .firstIndex(where: { $0.1.logUUID == log.logUUID }) {
                allLogsGroupedByDate[sectionIndex][rowIndex].1 = log
                break
            }
        }
        
        setDogManager(sender: sender, dogManager: dogManager)
    }
    
    func shouldShowLogLikes(log: Log) {
        let vc = LogLikesVC()
        vc.setup(log: log)
        PresentationManager.enqueueViewController(vc)
    }
    
    // MARK: - UIScrollViewDelegate
    
    override func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard let referenceContentOffsetY else { return }
        
        // Sometimes the default contentOffset.y isn't 0.0; adjust it to 0.0
        let adjustedContentOffsetY = scrollView.contentOffset.y - referenceContentOffsetY
        delegate?.logsTableViewController(self, didScrollWithNormalizedOffset: adjustedContentOffsetY)
        
        // If an info bubble is visible, keep it positioned relative to the
        // cell as the table scrolls.
        HintBubbleManager.shared.updatePosition(.logDoubleTapToLike(familyMemberName: Constant.Visual.Text.unknownName))
    }
    
    // MARK: - Properties
    
    /// Array of tuples [[(dogUUID, log)]].
    /// Logs are grouped by date; first element is future, last is oldest.
    private(set) var allLogsGroupedByDate: [[(UUID, Log)]] = [] {
        didSet {
            delegate?.shouldUpdateNoLogsRecorded(isHidden: !allLogsGroupedByDate.isEmpty)
        }
    }
    
    private var storedLogsSort: LogsSort = .init()
    var logsSort: LogsSort {
        get {
            storedLogsSort
        }
        set {
            storedLogsSort = newValue
            
            // Only reload data if view is visible; otherwise mark for later update
            guard viewIfLoaded?.window != nil else {
                tableViewDataSourceHasBeenUpdated = true
                return
            }
            
            reloadTable()
        }
    }
    
    private var storedLogsFilter: LogsFilter = .init(dogManagerForDogUUIDs: DogManager())
    var logsFilter: LogsFilter {
        get {
            storedLogsFilter
        }
        set {
            storedLogsFilter = newValue
            
            // Only reload data if view is visible; otherwise mark for later update
            guard viewIfLoaded?.window != nil else {
                tableViewDataSourceHasBeenUpdated = true
                return
            }
            
            reloadTable()
        }
    }
    
    /// Track if we need to refresh data when view appears
    private var tableViewDataSourceHasBeenUpdated: Bool = false
    
    /// Allows temporarily disabling table reloads when setDogManager is called.
    private var allowReloadTable: Bool = true
    
    private weak var delegate: LogsTableVCDelegate?
    
    private weak var logLikesVC: LogLikesVC?
    
    // MARK: Page Loader
    
    /// How many logs to load each time user scrolls to bottom
    private var logsDisplayedLimitIncrementation = 500
    /// Number of logs currently displayed; initial value is twice the incrementation
    lazy var logsDisplayedLimit: Int = logsDisplayedLimitIncrementation * 2
    
    /// Cumulative counts of logs for each section, used to quickly translate an
    /// IndexPath into a linear log index without iterating over every section.
    private var sectionLogOffsets: [Int] = []
    /// Total number of logs currently materialized in `allLogsGroupedByDate`.
    private var totalLogsCount: Int = 0
    
    private let reloadComputationQueue = DispatchQueue(
        label: "com.hound.logs.table.reload",
        qos: .userInitiated
    )
    private var reloadTableWorkItem: DispatchWorkItem?
    private var reloadTableComputationIdentifier = UUID()
    
    private var displayMode: LogsDisplayMode = LocalConfiguration.localLogsDisplayMode
    private var selectedDay: Date?
    
    // MARK: - Dog Manager
    
    private(set) var dogManager: DogManager = .init()
    
    /// Update dogManager and refresh UI accordingly
    func setDogManager(sender: Sender, dogManager: DogManager) {
        self.dogManager = dogManager
        logsFilter.dogManagerForDogUUIDs = dogManager
        
        if sender.source is LogsTableVC || sender.source is LogTVC {
            delegate?.didUpdateDogManager(sender: Sender(source: sender, lastLocation: self), dogManager: dogManager)
        }
        if !(sender.lastLocation is LogTVC) {
            if viewIfLoaded?.window != nil {
                reloadTable()
            }
            else {
                tableViewDataSourceHasBeenUpdated = true
            }
        }
        
        delegate?.updateFilterLogsButton()
    }
    
    // MARK: - Main
    
    override func viewDidLoad() {
        super.viewDidLoad()
        // self.enableDummyHeaderView = true
        tableView.register(LogTVC.self, forCellReuseIdentifier: LogTVC.reuseIdentifier)
        // tableView.contentInset is set in LogsVC
        
        tableView.contentInsetAdjustmentBehavior = .never
        
        tableView.refreshControl = UIRefreshControl()
        tableView.refreshControl?.addTarget(self, action: #selector(refreshTableData), for: .valueChanged)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        // If data was updated offscreen, reload table now
        if tableViewDataSourceHasBeenUpdated {
            reloadTable()
            tableViewDataSourceHasBeenUpdated = false
        }
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        HintBubbleManager.shared.hide(.logDoubleTapToLike(familyMemberName: Constant.Visual.Text.unknownName), animated: animated)
    }
    
    // MARK: - Setup
    
    func setup(delegate: LogsTableVCDelegate) {
        self.delegate = delegate
    }
    
    // MARK: - Functions
    
    /// Fetch new logs from server, then reload table
    @objc private func refreshTableData() {
        PresentationManager.beginFetchingInformationIndicator()
        DogsRequest.get(
            dogManager: dogManager,
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { fetchedDogManager, responseStatus, _ in
            PresentationManager.endFetchingInformationIndicator {
                // End refresh animation first to avoid visual glitch
                self.tableView.refreshControl?.endRefreshing()
                
                guard responseStatus != .failureResponse, let fetchedDogManager else {
                    return
                }
                
                if responseStatus == .successResponse {
                    PresentationManager.enqueueBanner(
                        title: Constant.Visual.BannerText.successRefreshLogsTitle,
                        subtitle: Constant.Visual.BannerText.successRefreshLogsSubtitle,
                        style: .success
                    )
                }
                else {
                    if OfflineModeManager.shared.hasDisplayedOfflineModeBanner == true {
                        // Only show if offline banner already shown
                        PresentationManager.enqueueBanner(
                            title: Constant.Visual.BannerText.infoRefreshOnHoldTitle,
                            subtitle: Constant.Visual.BannerText.infoRefreshOnHoldSubtitle,
                            style: .info
                        )
                    }
                }
                
                self.setDogManager(
                    sender: Sender(source: self, lastLocation: self),
                    dogManager: fetchedDogManager
                )
            }
        }
    }
    
    private func refreshVisibleCells() {
        for cell in tableView.visibleCells {
            guard let indexPath = tableView.indexPath(for: cell),
                  let logCell = cell as? LogTVC else { continue }
            let (dogUUID, log) = allLogsGroupedByDate[indexPath.section][indexPath.row]
            guard let dog = dogManager.findDog(dogUUID: dogUUID) else { continue }
            logCell.setup(delegate: self, dogName: dog.dogName, dogUUID: dogUUID, log: log, sort: logsSort, filter: logsFilter)
        }
    }
    
    private func reloadTable(completion: (() -> Void)? = nil) {
        reloadTableWorkItem?.cancel()
        reloadTableWorkItem = nil
        
        let identifier = UUID()
        reloadTableComputationIdentifier = identifier
        
        let dogManagerSnapshot = dogManager
        let sortSnapshot = (logsSort.copy() as? LogsSort) ?? logsSort
        let filterSnapshot: LogsFilter = {
            if let copy = logsFilter.copy() as? LogsFilter {
                copy.dogManagerForDogUUIDs = dogManagerSnapshot
                return copy
            }
            logsFilter.dogManagerForDogUUIDs = dogManagerSnapshot
            return logsFilter
        }()
        let limitSnapshot = logsDisplayedLimit
        let selectedDaySnapshot = selectedDay
        
        if allowReloadTable == false {
            let result = LogsTableVC.computeGroupedLogs(
                dogManager: dogManagerSnapshot,
                filter: filterSnapshot,
                sort: sortSnapshot,
                limit: limitSnapshot,
                selectedDay: selectedDaySnapshot
            )
            applyReloadResult(result, shouldReloadTable: false)
            completion?()
            return
        }
        
        let workCompletion = completion
        let workItem = DispatchWorkItem { [weak self] in
            let result = LogsTableVC.computeGroupedLogs(
                dogManager: dogManagerSnapshot,
                filter: filterSnapshot,
                sort: sortSnapshot,
                limit: limitSnapshot,
                selectedDay: selectedDaySnapshot
            )
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                guard self.reloadTableComputationIdentifier == identifier else { return }
                self.applyReloadResult(result, shouldReloadTable: true)
                self.reloadTableWorkItem = nil
                workCompletion?()
            }
        }
        reloadTableWorkItem = workItem
        reloadComputationQueue.async(execute: workItem)
    }
    
    private static func computeGroupedLogs(
        dogManager: DogManager,
        filter: LogsFilter,
        sort: LogsSort,
        limit: Int,
        selectedDay: Date?
    ) -> ComputedLogsData {
        let groupedLogs = dogManager.allLogsGroupedByDate(
            filter: filter,
            sort: sort,
            limit: limit,
            restrictToDay: selectedDay
        )
        var sectionOffsets: [Int] = []
        sectionOffsets.reserveCapacity(groupedLogs.count)
        var runningOffset = 0
        for section in groupedLogs {
            sectionOffsets.append(runningOffset)
            runningOffset += section.count
        }
        
        return ComputedLogsData(
            groupedLogs: groupedLogs,
            sectionOffsets: sectionOffsets,
            totalCount: runningOffset
        )
    }
    
    private func applyReloadResult(_ result: ComputedLogsData, shouldReloadTable: Bool) {
        sectionLogOffsets = result.sectionOffsets
        totalLogsCount = result.totalCount
        allLogsGroupedByDate = result.groupedLogs
        tableView.isUserInteractionEnabled = (displayMode != .chronological) || !result.groupedLogs.isEmpty
        
        guard shouldReloadTable else { return }
        
        tableView.reloadData()
        DispatchQueue.main.async { [self] in
            // Capture self strongly; the refresh should complete even if VC is being dismissed
            refreshVisibleCells()
            showLogDoubleTapToLikeHintBubbleIfNeeded()
        }
    }
    
    private func showLogDoubleTapToLikeHintBubbleIfNeeded() {
        guard UserInformation.userId != nil else { return }
        guard !allLogsGroupedByDate.isEmpty else { return }
        guard HintBubbleManager.shared.hasShown(.logDoubleTapToLike(familyMemberName: Constant.Visual.Text.unknownName)) == false else {
            //            HintBubbleManager.shared.hide(.logDoubleTapToLike(familyMemberName: Constant.Visual.Text.unknownName), animated: true)
            return
        }
        
        // make it show up after a tiny delay
        DispatchQueue.main.asyncAfter(deadline: .now() + Constant.Visual.HintBubble.showDelay) { [weak self] in
            guard let self else { return }
            guard MainTabBarController.isDisplayingTab(.logs) else { return }
            guard self.viewIfLoaded?.window != nil else { return }
            guard let userId = UserInformation.userId else { return }
            guard HintBubbleManager.shared.hasShown(.logDoubleTapToLike(familyMemberName: Constant.Visual.Text.unknownName)) == false else { return }
            guard self.allLogsGroupedByDate.isEmpty == false else { return }
            var inspected = 0
            for (sectionIndex, section) in self.allLogsGroupedByDate.enumerated() {
                for (rowIndex, element) in section.enumerated() {
                    let (_, log) = element
                    if log.logCreatedBy != userId && log.likedByUserIds.contains(userId) == false {
                        
                        let familyMemberName = FamilyInformation
                            .findFamilyMember(userId: log.logCreatedBy)?
                            .displayPartialName ?? Constant.Visual.Text.unknownName
                        
                        let indexPath = IndexPath(row: rowIndex, section: sectionIndex)
                        if let cell = tableView.cellForRow(at: indexPath) as? LogTVC {
                            HintBubbleManager.shared.showIfNeeded(
                                .logDoubleTapToLike(familyMemberName: familyMemberName),
                                for: cell.containerView,
                                style: .blue,
                                dismiss: .tapAnywhere
                            )
                        }
                        return
                    }
                    inspected += 1
                    if inspected >= 3 { return }
                }
            }
        }
    }
    
    func scrollToTop(animated: Bool) {
        guard let referenceContentOffsetY else { return }
        tableView.setContentOffset(CGPoint(x: 0, y: referenceContentOffsetY), animated: animated)
    }
    
    override func didUpdateUserTimeZone() {
        reloadTable()
    }
    
    // MARK: - Table View Data Source
    
    override func numberOfSections(in _: UITableView) -> Int {
        return allLogsGroupedByDate.count
    }
    
    override func tableView(_: UITableView, numberOfRowsInSection section: Int) -> Int {
        // No logs => no rows
        guard !allLogsGroupedByDate.isEmpty else {
            return 0
        }
        
        return allLogsGroupedByDate[section].count
    }
    
    override func tableView(_: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        guard displayMode == .chronological else { return nil }
        let headerView = HoundTVTableHeaderFooterView()
        
        // all of these logs are of the same day (for whatever day were grouping by)
        let logForSection = allLogsGroupedByDate[section].first?.1
        guard let log = logForSection else {
            return headerView
        }
        // depending upon what field were sorting by, this dictates the header
        let date = logsSort.dateType.dateForDateType(log)
        let currentYear = Calendar.user.component(.year, from: Date())
        let dateYear = Calendar.user.component(.year, from: date)
        
        // today
        if Calendar.user.isDateInToday(date) {
            headerView.setTitle("Today")
        }
        // yesterday
        else if Calendar.user.isDateInYesterday(date) {
            headerView.setTitle("Yesterday")
        }
        else if Calendar.user.isDateInTomorrow(date) {
            headerView.setTitle("Tomorrow")
        }
        else {
            // Wednesday, January 25 or Wednesday, January 25 2023
            let template = dateYear == currentYear ? "EEEEMMMMd" : "EEEEMMMMdyyyy"
            headerView.setTitle(date.houndFormatted(.template(template), displayTimeZone: UserConfiguration.timeZone))
        }
        
        return headerView
    }
    
    override func tableView(_: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        guard displayMode == .chronological else { return .leastNormalMagnitude }
        return UITableView.automaticDimension
    }
    
    override func tableView(_: UITableView, estimatedHeightForHeaderInSection section: Int) -> CGFloat {
        guard displayMode == .chronological else { return .leastNormalMagnitude }
        return UITableView.automaticDimension
    }
    
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard !allLogsGroupedByDate.isEmpty else {
            return HoundTableViewCell()
        }
        
        let (dogUUID, log) = allLogsGroupedByDate[indexPath.section][indexPath.row]
        
        guard let dog = dogManager.findDog(dogUUID: dogUUID) else {
            return HoundTableViewCell()
        }
        
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: LogTVC.reuseIdentifier,
            for: indexPath
        ) as? LogTVC else {
            return HoundTableViewCell()
        }
        
        cell.setup(delegate: self, dogName: dog.dogName, dogUUID: dogUUID, log: log, sort: logsSort, filter: logsFilter)
        
        // Reset rounding before applying new corners
        cell.containerView.roundedCorners = HoundCornerRounding.noCorners
        
        // Top cell: round top corners
        if indexPath.row == 0 {
            cell.containerView.addRoundedCorners(.top)
        }
        // Bottom cell: round bottom corners
        if indexPath.row == allLogsGroupedByDate[indexPath.section].count - 1 {
            cell.containerView.addRoundedCorners(.bottom)
        }
        
        return cell
    }
    
    override func tableView(
        _ tableView: UITableView,
        leadingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        guard !allLogsGroupedByDate.isEmpty,
              indexPath.section < allLogsGroupedByDate.count,
              indexPath.row < allLogsGroupedByDate[indexPath.section].count else { return nil }
        
        // Fetch the current log state directly from dogManager to ensure
        // the swipe action reflects any recent like/unlike changes that may
        // not yet be represented in allLogsGroupedByDate.
        let (dogUUID, cachedLog) = allLogsGroupedByDate[indexPath.section][indexPath.row]
        let currentLog = dogManager
            .findDog(dogUUID: dogUUID)?
            .logManager
            .findLog(logUUID: cachedLog.logUUID) ?? cachedLog
        
        let isLiked: Bool
        if let userId = UserInformation.userId {
            isLiked = currentLog.likedByUserIds.contains(userId)
        }
        else {
            isLiked = false
        }
        
        let action = UIContextualAction(style: .normal, title: nil) { _, _, completion in
            if let cell = tableView.cellForRow(at: indexPath) as? LogTVC {
                cell.toggleLike()
            }
            completion(true)
        }
        if isLiked {
            action.image = UIImage(systemName: "heart.slash")?.withTintColor(.white, renderingMode: .alwaysOriginal)
        }
        else {
            action.image = UIImage(systemName: "heart.fill")?.withTintColor(.white, renderingMode: .alwaysOriginal)
        }
        action.backgroundColor = UIColor.systemPink
        
        return UISwipeActionsConfiguration(actions: [action])
    }
    
    override func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        guard !allLogsGroupedByDate.isEmpty,
              indexPath.section < allLogsGroupedByDate.count,
              indexPath.row < allLogsGroupedByDate[indexPath.section].count else { return nil }
        
        let deleteAction = UIContextualAction(style: .destructive, title: nil) { [weak self] _, _, completion in
            self?.tableView(tableView, commit: .delete, forRowAt: indexPath)
            completion(true)
        }
        deleteAction.image = UIImage(systemName: "trash")
        
        return UISwipeActionsConfiguration(actions: [deleteAction])
    }
    
    private func deleteLog(dogUUID: UUID, log: Log, indexPath: IndexPath) {
        LogsRequest.delete(
            dogUUID: dogUUID,
            logUUIDs: [log.logUUID],
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { responseStatus, _ in
            guard responseStatus != .failureResponse else {
                return
            }
            
            let previousLogs = self.allLogsGroupedByDate
            
            // If the table is showing as many logs as allowed by
            // `logsDisplayedLimit`, reloading after deleting one would pull in
            // an extra log from the end to maintain the limit. That would leave
            // the data source with the same number of rows even though we plan
            // to delete one, causing a crash. Reduce `logsDisplayedLimit` by one
            // so the data source reflects the removed log.
            if self.totalLogsCount == self.logsDisplayedLimit && self.logsDisplayedLimit > 0 {
                self.logsDisplayedLimit -= 1
            }
            
            self.dogManager.findDog(dogUUID: dogUUID)?
                .logManager.removeLog(logUUID: log.logUUID)
            
            self.allowReloadTable = false
            self.setDogManager(
                sender: Sender(source: self, lastLocation: self),
                dogManager: self.dogManager
            )
            self.allowReloadTable = true
            
            let newLogs = self.allLogsGroupedByDate
            self.tableView.isUserInteractionEnabled = !newLogs.isEmpty
            
            if previousLogs[indexPath.section].count > 1, indexPath.row == 0 {
                let belowLogCell = self.tableView.cellForRow(at: IndexPath(row: indexPath.row + 1, section: indexPath.section)) as? LogTVC
                if let containerView = belowLogCell?.containerView {
                    UIView.transition(
                        with: containerView,
                        duration: Constant.Visual.Animation.showOrHideSingleElement,
                        options: [.transitionCrossDissolve, .beginFromCurrentState]
                    ) {
                        containerView.addRoundedCorners(.top)
                    }
                }
            }
            
            if previousLogs[indexPath.section].count > 1, indexPath.row == previousLogs[indexPath.section].count - 1 {
                let aboveLogCell = self.tableView.cellForRow(at: IndexPath(row: indexPath.row - 1, section: indexPath.section)) as? LogTVC
                if let containerView = aboveLogCell?.containerView {
                    UIView.transition(
                        with: containerView,
                        duration: Constant.Visual.Animation.showOrHideSingleElement,
                        options: [.transitionCrossDissolve, .beginFromCurrentState]
                    ) {
                        containerView.addRoundedCorners(.bottom)
                    }
                }
            }
            
            self.tableView.beginUpdates()
            if previousLogs[indexPath.section].count == 1 {
                self.tableView.deleteSections([indexPath.section], with: .automatic)
            }
            else {
                self.tableView.deleteRows(at: [indexPath], with: .automatic)
            }
            self.tableView.endUpdates()
            
            self.view.performAnimatedLayoutIfNeeded(
                duration: Constant.Visual.Animation.moveMultipleElements,
                usingSpringWithDamping: Constant.Visual.Animation.defaultSpringDamping,
                initialSpringVelocity: Constant.Visual.Animation.defaultSpringVelocity,
                options: [.curveEaseInOut, .beginFromCurrentState],
            )
        }
    }
    
    private func fetchAndEditLog(dogUUID: UUID, log: Log) {
        PresentationManager.beginFetchingInformationIndicator()
        LogsRequest.get(
            dogUUID: dogUUID,
            log: log,
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { fetchedLog, responseStatus, _ in
            PresentationManager.endFetchingInformationIndicator {
                guard responseStatus != .failureResponse else {
                    return
                }
                
                guard let fetchedLog else {
                    self.dogManager.findDog(dogUUID: dogUUID)?.logManager.removeLog(logUUID: log.logUUID)
                    self.setDogManager(
                        sender: Sender(source: self, lastLocation: self),
                        dogManager: self.dogManager
                    )
                    return
                }
                
                self.delegate?.didSelectLog(dogUUID: dogUUID, log: fetchedLog)
            }
        }
    }
    
    private func presentLogOptions(dogUUID: UUID, log: Log, indexPath: IndexPath) {
        guard let cell = tableView.cellForRow(at: indexPath) as? LogTVC else { return }
        guard let dog = dogManager.findDog(dogUUID: dogUUID) else { return }
        
        // Fetch the most up-to-date version of the log since the passed-in `log`
        // may be stale if likes were toggled without reloading the table.
        let currentLog = dog.logManager.findLog(logUUID: log.logUUID) ?? log
        
        let alert = HoundAlertController(
            title: "\(currentLog.logActionType.convertToReadableName(customActionName: currentLog.logCustomActionName, includeMatchingEmoji: false)) for \(dog.dogName)",
            message: "What would you like to do?")
        
        let viewAction = HoundAlertController.Action(title: "View 👀", style: .default) { [weak self] _ in
            self?.fetchAndEditLog(dogUUID: dogUUID, log: currentLog)
        }
        alert.addAction(viewAction)
        
        if let userId = UserInformation.userId {
            let isLiked = currentLog.likedByUserIds.contains(userId)
            let likeTitle = isLiked ? "Unlike 💔" : "Like ❤️"
            let likeAction = HoundAlertController.Action(title: likeTitle, style: .default) { [weak cell] _ in
                cell?.toggleLike()
            }
            alert.addAction(likeAction)
            
            let likedByAnotherUser = currentLog.likedByUserIds.contains { $0 != userId }
            if likedByAnotherUser {
                let likesCount = currentLog.likedByUserIds.count
                let seeLikesTitle = "See Likes (\(likesCount))"
                let seeLikesAction = HoundAlertController.Action(title: seeLikesTitle, style: .default) { [weak self] _ in
                    self?.shouldShowLogLikes(log: currentLog)
                }
                alert.addAction(seeLikesAction)
            }
        }
        
        let deleteAction = HoundAlertController.Action(title: "Delete", style: .destructive) { [weak self] _ in
            self?.deleteLog(dogUUID: dogUUID, log: currentLog, indexPath: indexPath)
        }
        alert.addAction(deleteAction)
        
        let cancelAction = HoundAlertController.Action(title: "Cancel", style: .cancel, handler: nil)
        alert.addAction(cancelAction)
        
        PresentationManager.enqueueViewController(alert)
    }
    
    // Allow swipe-to-delete
    override func tableView(_: UITableView, canEditRowAt _: IndexPath) -> Bool {
        return true
    }
    
    // Handle deletion of a log
    override func tableView(
        _: UITableView,
        commit editingStyle: UITableViewCell.EditingStyle,
        forRowAt indexPath: IndexPath
    ) {
        guard editingStyle == .delete else { return }
        guard indexPath.section < allLogsGroupedByDate.count,
              indexPath.row < allLogsGroupedByDate[indexPath.section].count else { return }
        
        let (dogUUID, log) = allLogsGroupedByDate[indexPath.section][indexPath.row]
        deleteLog(dogUUID: dogUUID, log: log, indexPath: indexPath)
    }
    
    override func tableView(_: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard indexPath.section < allLogsGroupedByDate.count,
              indexPath.row < allLogsGroupedByDate[indexPath.section].count else { return }
        let (dogUUID, log) = allLogsGroupedByDate[indexPath.section][indexPath.row]
        presentLogOptions(dogUUID: dogUUID, log: log, indexPath: indexPath)
    }
    
    private var isLoadingMoreLogs = false
    
    override func tableView(
        _: UITableView,
        willDisplay _: UITableViewCell,
        forRowAt indexPath: IndexPath
    ) {
        guard !isLoadingMoreLogs else { return }
        
        // Determine how far into the dataset this cell is without iterating over
        // every section on each call. This dramatically reduces overhead when
        // displaying thousands of rows.
        let currentIndex = linearLogIndex(for: indexPath)
        
        // If we're within `logsDisplayedLimitIncrementation` of the end of the
        // currently materialized logs, load more.
        guard totalLogsCount >= logsDisplayedLimit,
              currentIndex >= totalLogsCount - logsDisplayedLimitIncrementation else { return }
        
        isLoadingMoreLogs = true
        logsDisplayedLimit += logsDisplayedLimitIncrementation
        
        DispatchQueue.main.async { [weak self] in
            self?.reloadTable {
                self?.isLoadingMoreLogs = false
            }
        }
    }
    
    /// Returns the linear index of a given IndexPath based on `sectionLogOffsets`.
    private func linearLogIndex(for indexPath: IndexPath) -> Int {
        guard indexPath.section < sectionLogOffsets.count else { return 0 }
        return sectionLogOffsets[indexPath.section] + indexPath.row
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
    
    deinit {
        reloadTableWorkItem?.cancel()
    }
    
    func updateDisplayMode(_ mode: LogsDisplayMode, selectedDay: Date?) {
        let normalizedDay = selectedDay.map { Calendar.user.startOfDay(for: $0) }
        
        if displayMode == mode {
            switch mode {
            case .chronological:
                if self.selectedDay == nil { return }
            case .week, .month:
                if let storedDay = self.selectedDay,
                   let normalizedDay,
                   Calendar.user.isDate(storedDay, inSameDayAs: normalizedDay) {
                    return
                }
            }
        }
        
        displayMode = mode
        switch mode {
        case .chronological:
            self.selectedDay = nil
        case .week, .month:
            self.selectedDay = normalizedDay ?? Calendar.user.startOfDay(for: Date())
        }
        
        logsDisplayedLimit = logsDisplayedLimitIncrementation * 2
        
        reloadTable()
    }
}
