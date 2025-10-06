//
//  MainTabBarController.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/1/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

class MainTabBarController: HoundTabBarController,
    ReminderTimingManagerDelegate,
    LogsAddLogDelegate,
    RemindersIntroductionVCDelegate,
    ReminderAlarmManagerDelegate,
    LogsVCDelegate,
    DogsVCDelegate,
    SettingsPagesTableVCDelegate,
    OfflineModeManagerDelegate,
    UITabBarControllerDelegate,
    StatsVCDelegate {
    // MARK: LogsVCDelegate && DogsVCDelegate

    func didUpdateDogManager(sender: Sender, dogManager: DogManager) {
        setDogManager(sender: sender, dogManager: dogManager)
    }

    // MARK: - ReminderAlarmManagerDelegate

    func didRemoveReminder(sender: Sender, dogUUID: UUID, reminderUUID: UUID) {
        let dogReminders = dogManager.findDog(dogUUID: dogUUID)?.reminderManager
        dogReminders?.removeReminder(reminderUUID: reminderUUID)
        setDogManager(sender: sender, dogManager: dogManager)
    }

    // MARK: - ReminderAlarmManagerDelegate && ReminderTimingManagerDelegate

    func didAddReminder(sender: Sender, dogUUID: UUID, reminder: Reminder) {
        dogManager.findDog(dogUUID: dogUUID)?.reminderManager.addReminder(reminder: reminder)
        setDogManager(sender: sender, dogManager: dogManager)
    }

    // MARK: - Dog Manager

    var dogManager: DogManager = LocalConfiguration.globalDogManager ?? DogManager()

    /// Sets dog manager; when the value changes, propagate timers and child VCs
    func setDogManager(sender: Sender, dogManager: DogManager) {
        self.dogManager = dogManager
        LocalConfiguration.globalDogManager = dogManager
        ReminderTimingManager.shared.initializeReminderTimers(dogManager: dogManager)
        AlarmsUpNextWidgetManager.shared.synchronize(dogManager: dogManager)

        // Propagate to LogsVC if sender isn't LogsVC
        if (sender.lastLocation is LogsVC) == false {
            logsViewController.setDogManager(
                sender: Sender(source: sender, lastLocation: self),
                dogManager: dogManager
            )
        }
        // Propagate to StatsVC if sender isn't StatsVC
        if (sender.lastLocation is StatsVC) == false {
            statsViewController.setDogManager(
                sender: Sender(source: sender, lastLocation: self),
                dogManager: dogManager
            )
        }
        if (sender.lastLocation is DogsVC) == false {
            dogsViewController.setDogManager(
                sender: Sender(source: sender, lastLocation: self),
                dogManager: dogManager
            )
        }
        // Propagate to Settings if sender isn't SettingsPagesTableVC
        if (sender.lastLocation is SettingsPagesTableVC) == false {
            settingsPagesTableViewController.setDogManager(
                sender: Sender(source: sender, lastLocation: self),
                dogManager: dogManager
            )
        }
    }

    // MARK: - UITabBarControllerDelegate

    func tabBarController(_ tabBarController: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {
        if let index = tabBarController.viewControllers?.firstIndex(of: viewController),
           index != tabBarController.selectedIndex {
            // Manually set selectedIndex, disables built-in animation
            tabBarController.selectedIndex = index
            return false
        }
        return true
    }

    // MARK: - Properties

    enum MainTabBarControllerIndexes: Int, CaseIterable {
        case logs = 0
        case reminders = 1
        case stats = 2
        case settings = 3
    }

    static var mainTabBarController: MainTabBarController?

    private let logsViewController = LogsVC()
    private let statsViewController = StatsVC()
    private let dogsViewController = DogsVC()
    private let settingsPagesTableViewController = SettingsPagesTableVC(style: .grouped)

    var tabBarUpperLineView: HoundView?

    /// Returns true if this controller is currently in the view hierarchy
    static var isInViewHierarchy: Bool {
        return MainTabBarController.mainTabBarController?.viewIfLoaded?.window != nil
    }

    static func isDisplayingTab(_ index: MainTabBarControllerIndexes) -> Bool {
        guard let mainTabBarController = MainTabBarController.mainTabBarController else { return false }
        guard mainTabBarController.viewIfLoaded?.window != nil else { return false }
        guard mainTabBarController.presentedViewController == nil else { return false }
        return mainTabBarController.selectedIndex == index.rawValue
    }

    // MARK: - Main

    convenience init() {
        self.init(nibName: nil, bundle: nil)
    }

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

        delegate = self
        tabBar.isTranslucent = true
        navigationController?.navigationBar.isTranslucent = true

        logsViewController.setup(delegate: self)
        logsViewController.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: dogManager)

        statsViewController.setup(delegate: self)
        statsViewController.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: dogManager)

        dogsViewController.setup(delegate: self)
        dogsViewController.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: dogManager)

        settingsPagesTableViewController.setup(delegate: self)
        settingsPagesTableViewController.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: dogManager)

        MainTabBarController.mainTabBarController = self
        ReminderTimingManager.shared.delegate = self
        ReminderAlarmManager.shared.delegate = self
        OfflineModeManager.shared.delegate = self

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(liveActivityDidStart(_:)),
            name: LiveActivityManager.didStartNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(liveActivityDidStop(_:)),
            name: LiveActivityManager.didStopNotification,
            object: nil
        )
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateLogsTabBarBadge()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        AppRefreshManager.shared.processPendingRefreshes(
            mainTabBarController: self,
            dogManager: dogManager
        )
    }

    private var didSetupCustomSubviews: Bool = false

    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)

        // only once
        HoundManager.shared.initialize(for: .mainTabBarAppeared)

        // needs to be done on every viewIsAppearing
        NotificationPermissionsManager.shared.synchronizeNotificationAuthorization()

        guard didSetupCustomSubviews == false else { return }
        didSetupCustomSubviews = true

        // Slight delay so tab item frames are valid before drawing underline
        DispatchQueue.main.asyncAfter(deadline: .now()) { [weak self] in
            // Use weak self in case the tab bar controller disappears before the delayed call
            guard let self else { return }
            self.addTabBarUpperLine(index: self.selectedIndex)
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Functions

    override func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
        // selectedIndex is still the “old” index at this moment; compute new index manually
        guard let newIndex = tabBar.items?.firstIndex(of: item) else { return }
        addTabBarUpperLine(index: newIndex)

        switch newIndex {
        case MainTabBarControllerIndexes.logs.rawValue:
            logsViewController.logsTableViewController.scrollToTop(animated: true)
        case MainTabBarControllerIndexes.stats.rawValue:
            statsViewController.focusOnActiveSegment()
        case MainTabBarControllerIndexes.reminders.rawValue:
            dogsViewController.scrollDogsTableViewControllerToTop()

            if LocalConfiguration.localHasCompletedRemindersIntroductionViewController == false {
                if dogManager.hasCreatedReminder == false {
                    let introVC = RemindersIntroductionVC()
                    introVC.setup(delegate: self, dogManager: dogManager)
                    PresentationManager.enqueueViewController(introVC)
                }
                else {
                    // Not eligible; request notifications directly
                    NotificationPermissionsManager.shared.requestNotificationAuthorization(
                        shouldAdviseUserBeforeRequestingNotifications: true,
                        completionHandler: nil
                    )
                    LocalConfiguration.localHasCompletedRemindersIntroductionViewController = true
                }
            }
        default:
            break
        }
    }

    private func findTabBarItemImageView(index: Int) -> UIImageView? {
        guard let tabBarItems = tabBar.items,
              tabBarItems.count > index,
              let itemView = tabBarItems[index].value(forKey: "view") as? UIView
        else {
            return nil
        }

        func recursiveSearch(in view: UIView) -> UIImageView? {
            if let imageView = view as? UIImageView {
                return imageView
            }
            for subview in view.subviews {
                if let found = recursiveSearch(in: subview) {
                    return found
                }
            }
            return nil
        }

        return recursiveSearch(in: itemView)
    }

    func dogsTabBarItemImageView() -> UIImageView? {
        findTabBarItemImageView(index: MainTabBarControllerIndexes.reminders.rawValue)
    }

    private func updateLogsTabBarBadge() {
        guard let logsImageView = findTabBarItemImageView(
            index: MainTabBarControllerIndexes.logs.rawValue
        ) else { return }

        logsImageView.badgeColor = UIColor.systemRed
        logsImageView.badgeValue = nil
        logsImageView.badgeVisible = LiveActivityManager.shared.isActive
    }

    @objc private func liveActivityDidStart(_: Notification) {
        updateLogsTabBarBadge()
    }

    @objc private func liveActivityDidStop(_: Notification) {
        updateLogsTabBarBadge()
    }

    func presentLiveActivityLog(liveActivityData: LiveActivityManager.LiveActivityData,
                                isStopping: Bool,
                                ignoreUpcomingStopNotification: Bool = false) {
        HoundLogger.UI.logs.debug("MainTabBarController.presentLiveActivityLog: presenting add log (isStopping: \(isStopping))")
        selectedIndex = MainTabBarControllerIndexes.logs.rawValue

        if let logsNavigationController = viewControllers?[MainTabBarControllerIndexes.logs.rawValue] as? UINavigationController {
            logsNavigationController.popToRootViewController(animated: false)
        }

        logsViewController.presentLiveActivityLog(
            liveActivityData: liveActivityData,
            isStopping: isStopping,
            ignoreUpcomingStopNotification: ignoreUpcomingStopNotification
        )
    }

    func prepareForLiveActivityStopDeepLink() {
        HoundLogger.UI.logs.debug("MainTabBarController.prepareForLiveActivityStopDeepLink")
        logsViewController.prepareForLiveActivityStopDeepLink()
    }

    func cancelPreparedLiveActivityStopDeepLink() {
        HoundLogger.UI.logs.debug("MainTabBarController.cancelPreparedLiveActivityStopDeepLink")
        logsViewController.cancelPreparedLiveActivityStopDeepLink()
    }

    private func addTabBarUpperLine(index: Int) {
        // Underline the selected tab item by accessing its underlying view
        guard let tabView = tabBar.items?[index].value(forKey: "view") as? UIView else { return }
        tabBarUpperLineView?.removeFromSuperview()

        let inset = tabView.frame.width * 0.15
        let lineFrame = CGRect(
            x: tabView.frame.minX + inset,
            y: tabView.frame.minY + 0.1,
            width: tabView.frame.width - (inset * 2),
            height: 2.0
        )
        let line = HoundView(frame: lineFrame)
        line.backgroundColor = UIColor.systemBlue
        tabBar.addSubview(line)
        tabBarUpperLineView = line
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        if let mainTabBar = value(forKey: "tabBar") as? UITabBar,
           !(mainTabBar is MainTabBar) {
            let customTabBar = MainTabBar()
            setValue(customTabBar, forKey: "tabBar")
        }

        view.backgroundColor = UIColor.secondarySystemBackground

        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        let logsNavController = {
            let navController = UINavigationController(rootViewController: logsViewController)
            navController.navigationBar.barTintColor = UIColor.systemBackground
            navController.navigationBar.titleTextAttributes = [
                NSAttributedString.Key.font: UIFont.boldSystemFont(ofSize: 20),
                NSAttributedString.Key.foregroundColor: UIColor.systemBlue
            ]
            navController.navigationBar.isHidden = true
            navController.tabBarItem = UITabBarItem(
                title: "Logs",
                image: UIImage(systemName: "list.bullet"),
                tag: MainTabBarControllerIndexes.logs.rawValue
            )

            return navController
        }()

        let statsNavController = {
            let navController = UINavigationController(rootViewController: statsViewController)
            navController.navigationBar.barTintColor = UIColor.systemBackground
            navController.navigationBar.titleTextAttributes = [
                NSAttributedString.Key.font: UIFont.boldSystemFont(ofSize: 20),
                NSAttributedString.Key.foregroundColor: UIColor.systemBlue
            ]
            navController.navigationBar.isHidden = true
            navController.tabBarItem = UITabBarItem(
                title: "Stats",
                image: UIImage(systemName: "chart.bar.xaxis"),
                tag: MainTabBarControllerIndexes.stats.rawValue
            )

            return navController
        }()

        let dogsNavController = {
            let navController = UINavigationController(rootViewController: dogsViewController)
            navController.navigationBar.barTintColor = UIColor.systemBackground
            navController.navigationBar.titleTextAttributes = [
                NSAttributedString.Key.font: UIFont.boldSystemFont(ofSize: 20),
                NSAttributedString.Key.foregroundColor: UIColor.systemBlue
            ]
            navController.navigationBar.isHidden = true
            navController.tabBarItem = UITabBarItem(
                title: "Pets",
                image: UIImage(named: "tabBarBlackPaw"),
                tag: MainTabBarControllerIndexes.reminders.rawValue
            )

            return navController
        }()

        let settingsNavController = {
            let navController = UINavigationController(rootViewController: settingsPagesTableViewController)
            navController.navigationBar.barTintColor = UIColor.systemBackground
            navController.navigationBar.titleTextAttributes = [
                NSAttributedString.Key.font: UIFont.boldSystemFont(ofSize: 20),
                NSAttributedString.Key.foregroundColor: UIColor.systemBlue
            ]
            navController.navigationBar.isHidden = true
            navController.tabBarItem = UITabBarItem(
                title: "Settings",
                image: UIImage(systemName: "gearshape"),
                tag: MainTabBarControllerIndexes.settings.rawValue
            )

            return navController
        }()

        let viewControllersByIndex: [MainTabBarControllerIndexes: UINavigationController] = [
            .logs: logsNavController,
            .stats: statsNavController,
            .reminders: dogsNavController,
            .settings: settingsNavController
        ]

        viewControllers = MainTabBarControllerIndexes.allCases.compactMap { viewControllersByIndex[$0] }
    }
}

// MARK: - PresentationQueueExclusive

extension MainTabBarController: PresentationQueueExclusive {}
