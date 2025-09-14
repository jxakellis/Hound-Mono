//
//  MainTabBarController.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/1/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

// UI VERIFIED 6/24/25
final class MainTabBarController: HoundTabBarController,
                                  ReminderTimingManagerDelegate,
                                  LogsAddLogDelegate,
                                  RemindersIntroductionVCDelegate,
                                  ReminderAlarmManagerDelegate,
                                  LogsVCDelegate,
                                  DogsVCDelegate,
                                  SettingsPagesTableVCDelegate,
                                  OfflineModeManagerDelegate,
                                  UITabBarControllerDelegate {
    // MARK: LogsVCDelegate && DogsVCDelegate
    
    func didUpdateDogManager(sender: Sender, dogManager: DogManager) {
        setDogManager(sender: sender, dogManager: dogManager)
    }
    
    // MARK: - ReminderAlarmManagerDelegate
    
    func didRemoveReminder(sender: Sender, dogUUID: UUID, reminderUUID: UUID) {
        let dogReminders = dogManager.findDog(dogUUID: dogUUID)?.dogReminders
        dogReminders?.removeReminder(reminderUUID: reminderUUID)
        setDogManager(sender: sender, dogManager: dogManager)
    }
    
    // MARK: - ReminderAlarmManagerDelegate && ReminderTimingManagerDelegate
    
    func didAddReminder(sender: Sender, dogUUID: UUID, reminder: Reminder) {
        dogManager.findDog(dogUUID: dogUUID)?.dogReminders.addReminder(reminder: reminder)
        setDogManager(sender: sender, dogManager: dogManager)
    }
    
    // MARK: - Dog Manager
    
    private var dogManager: DogManager = LocalConfiguration.globalDogManager ?? DogManager()
    
    /// Sets dog manager; when the value changes, propagate timers and child VCs
    func setDogManager(sender: Sender, dogManager: DogManager) {
        self.dogManager = dogManager
        LocalConfiguration.globalDogManager = dogManager
        
        // If not coming from ServerSyncVC, initialize timers
        if (sender.lastLocation is ServerSyncVC) == false {
            ReminderTimingManager.initializeReminderTimers(dogManager: dogManager)
        }
        // Propagate to DogsVC if sender isn't DogsVC
        if (sender.lastLocation is DogsVC) == false {
            dogsViewController.setDogManager(
                sender: Sender(source: sender, lastLocation: self),
                dogManager: dogManager
            )
        }
        // Propagate to LogsVC if sender isn't LogsVC
        if (sender.lastLocation is LogsVC) == false {
            logsViewController.setDogManager(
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
    
    enum MainTabBarControllerIndexes: Int {
        case logs = 0
        case reminders = 1
        case settings = 2
    }
    
    static var mainTabBarController: MainTabBarController?
    
    private let logsViewController = LogsVC()
    private let dogsViewController = DogsVC()
    private let settingsPagesTableViewController = SettingsPagesTableVC(style: .grouped)
    
    var tabBarUpperLineView: UIView?
    
    /// Returns true if this controller is currently in the view hierarchy
    static var isInViewHierarchy: Bool {
        return MainTabBarController.mainTabBarController?.viewIfLoaded?.window != nil
    }
    
    /// Toggled when a 'reminder' or 'log' notification arrives, indicating a refresh is needed
    static var shouldSilentlyRefreshDogManager: Bool = false {
        didSet {
            guard shouldSilentlyRefreshDogManager == true else { return }
            guard let mainTBC = MainTabBarController.mainTabBarController,
                  mainTBC.viewIfLoaded?.window != nil
            else {
                // Not visible; refresh when it appears
                return
            }
            DogsRequest.get(
                errorAlert: .automaticallyAlertForNone,
                dogManager: mainTBC.dogManager
            ) { fetchedDogManager, _, _ in
                MainTabBarController.shouldSilentlyRefreshDogManager = false
                guard let fetchedDogManager = fetchedDogManager else { return }
                mainTBC.setDogManager(
                    sender: Sender(source: self, lastLocation: self),
                    dogManager: fetchedDogManager
                )
            }
        }
    }
    
    /// Toggled when a 'family' notification arrives, indicating a family‐level refresh
    static var shouldSilentlyRefreshFamily: Bool = false {
        didSet {
            guard shouldSilentlyRefreshFamily == true else { return }
            guard MainTabBarController.mainTabBarController?.viewIfLoaded?.window != nil else {
                return
            }
            FamilyRequest.get(errorAlert: .automaticallyAlertForNone) { _, _ in
                MainTabBarController.shouldSilentlyRefreshFamily = false
            }
        }
    }
    
    // MARK: - Main
    
    convenience init() {
        self.init(nibName: nil, bundle: nil)
    }
    
    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
        modalPresentationStyle = .fullScreen
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        fatalError("NIB/Storyboard is not supported")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true
        
        delegate = self
        tabBar.isTranslucent = true
        navigationController?.navigationBar.isTranslucent = true
        
        logsViewController.setup(delegate: self)
        logsViewController.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: dogManager)
        
        dogsViewController.setup(delegate: self)
        dogsViewController.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: dogManager)
        
        settingsPagesTableViewController.setup(delegate: self)
        settingsPagesTableViewController.setDogManager(sender: Sender(source: self, lastLocation: self), dogManager: dogManager)
        
        MainTabBarController.mainTabBarController = self
        ReminderTimingManager.delegate = self
        ReminderAlarmManager.delegate = self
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
        
        if MainTabBarController.shouldSilentlyRefreshDogManager {
            DogsRequest.get(
                errorAlert: .automaticallyAlertForNone,
                dogManager: dogManager
            ) { fetchedDogManager, _, _ in
                MainTabBarController.shouldSilentlyRefreshDogManager = false
                guard let fetchedDogManager = fetchedDogManager else { return }
                self.setDogManager(
                    sender: Sender(source: self, lastLocation: self),
                    dogManager: fetchedDogManager
                )
            }
        }
        
        if MainTabBarController.shouldSilentlyRefreshFamily {
            FamilyRequest.get(errorAlert: .automaticallyAlertForNone) { _, _ in
                MainTabBarController.shouldSilentlyRefreshFamily = false
            }
        }
    }
    
    private var didSetupCustomSubviews: Bool = false
    
    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)
        
        // Synchronize notifications, time zone, and timers on each appearance
        NotificationPermissionsManager.synchronizeNotificationAuthorization()
        ReminderTimingManager.initializeReminderTimers(dogManager: dogManager)
        
        guard didSetupCustomSubviews == false else { return }
        didSetupCustomSubviews = true
        
        // Slight delay so tab item frames are valid before drawing underline
        DispatchQueue.main.asyncAfter(deadline: .now()) { [weak self] in
            // Use weak self in case the tab bar controller disappears before the delayed call
            guard let self else { return }
            self.addTabBarUpperLine(index: self.selectedIndex)
        }
        
        if UserInformation.isUserFamilyHead {
            InAppPurchaseManager.shared.showPriceConsentIfNeeded()
        }
        
        ShowBonusInformationManager.showOutdatedAppVersionBannerIfNeeded()
        ShowBonusInformationManager.showReleaseNotesBannerIfNeeded()
        
        if let token = UserConfiguration.userNotificationToken {
            let body: JSONRequestBody = [Constant.Key.userNotificationToken.rawValue: .string(token)]
            UserRequest.update(errorAlert: .automaticallyAlertForNone, body: body) { _, _ in }
        }
        TimeZoneManager.shared.updateDeviceTimeZoneOnServer()
        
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
                    NotificationPermissionsManager.requestNotificationAuthorization(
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
    
    private func updateLogsTabBarBadge() {
        let tabBarButtons: [UIView] = tabBar.subviews
            .compactMap { $0 as? UIControl }
            .sorted { $0.frame.minX < $1.frame.minX }
        
        guard tabBarButtons.count > MainTabBarControllerIndexes.logs.rawValue else { return }
        
        let logsButton = tabBarButtons[MainTabBarControllerIndexes.logs.rawValue]
        logsButton.badgeColor = UIColor.systemRed
        logsButton.badgeVisible = LiveActivityManager.shared.isActive
    }
    
    @objc private func liveActivityDidStart(_: Notification) {
        updateLogsTabBarBadge()
    }
    
    @objc private func liveActivityDidStop(_: Notification) {
        updateLogsTabBarBadge()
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
        let line = UIView(frame: lineFrame)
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
                image: UIImage(systemName: "list.bullet.rectangle"),
                tag: MainTabBarControllerIndexes.logs.rawValue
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
                title: "Dogs",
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
        
        viewControllers = [logsNavController, dogsNavController, settingsNavController]
    }
    
    override func setupConstraints() {
        super.setupConstraints()
    }
}
