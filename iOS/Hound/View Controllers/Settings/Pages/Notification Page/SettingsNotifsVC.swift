import UIKit

final class SettingsNotifsVC: HoundViewController, UITableViewDelegate, UITableViewDataSource, SettingsNotifsUseNotificationsTVCDelegate {
    // MARK: - SettingsNotifsUseNotificationsTVCDelegate

    func didToggleIsNotificationEnabled() {
        synchronizeAllIsEnabled()
    }

    // MARK: - Properties

    private static var settingsNotifsVC: SettingsNotifsVC?

    private var settingsNotifsCategoriesVC: SettingsNotifsCategoriesVC?

    private var settingsNotifsAlarmsVC: SettingsNotifsAlarmsVC?

    private lazy var tableView = {
        let tableView = HoundTableView()
        tableView.delegate = self
        tableView.dataSource = self

        for identifier in settingsNotifsTVCReuseIdentifiers {
            switch identifier {
            case SettingsNotifsUseNotificationsTVC.reuseIdentifier:
                tableView.register(SettingsNotifsUseNotificationsTVC.self, forCellReuseIdentifier: identifier)
            case SettingsNotifsSilentModeTVC.reuseIdentifier:
                tableView.register(SettingsNotifsSilentModeTVC.self, forCellReuseIdentifier: identifier)
            case SettingsNotifsCategoriesTVC.reuseIdentifier:
                tableView.register(SettingsNotifsCategoriesTVC.self, forCellReuseIdentifier: identifier)
            case SettingsNotifsAlarmsTVC.reuseIdentifier:
                tableView.register(SettingsNotifsAlarmsTVC.self, forCellReuseIdentifier: identifier)
            default:
                fatalError("You must register all table view cells")
            }
        }

        return tableView
    }()

    private let settingsNotifsTVCReuseIdentifiers = [
        SettingsNotifsUseNotificationsTVC.reuseIdentifier,
        SettingsNotifsSilentModeTVC.reuseIdentifier,
        SettingsNotifsCategoriesTVC.reuseIdentifier,
        SettingsNotifsAlarmsTVC.reuseIdentifier
    ]

    // MARK: - Main

    override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
        modalPresentationStyle = .pageSheet
    }

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        eligibleForGlobalPresenter = true
        SettingsNotifsVC.settingsNotifsVC = self
    }

    // MARK: - Functions

    func synchronizeAllIsEnabled() {
        if let silentModeRow = settingsNotifsTVCReuseIdentifiers.firstIndex(of: SettingsNotifsSilentModeTVC.reuseIdentifier) {
            let silentModeCellIndexPath = IndexPath(row: silentModeRow, section: 0)
            tableView.reloadRows(at: [silentModeCellIndexPath], with: .fade)
        }
        settingsNotifsCategoriesVC?.synchronizeAllIsEnabled()
        settingsNotifsAlarmsVC?.synchronizeAllIsEnabled()
    }

    func synchronizeAllValues(animated: Bool) {
        synchronizeAllIsEnabled()
        if let useNotificationsRow = settingsNotifsTVCReuseIdentifiers.firstIndex(of: SettingsNotifsUseNotificationsTVC.reuseIdentifier) {
            let useNotificationsIndexPath = IndexPath(row: useNotificationsRow, section: 0)
            tableView.reloadRows(at: [useNotificationsIndexPath], with: .fade)
        }

        if let silentModeRow = settingsNotifsTVCReuseIdentifiers.firstIndex(of: SettingsNotifsSilentModeTVC.reuseIdentifier) {
            let silentModeCellIndexPath = IndexPath(row: silentModeRow, section: 0)
            tableView.reloadRows(at: [silentModeCellIndexPath], with: .fade)
        }
        settingsNotifsCategoriesVC?.synchronizeAllValues(animated: animated)
        settingsNotifsAlarmsVC?.synchronizeAllValues(animated: animated)
    }

    static func didSynchronizeNotificationAuthorization() {
        SettingsNotifsVC.settingsNotifsVC?.synchronizeAllValues(animated: true)
    }

    // MARK: - Table View Data Source

    func numberOfSections(in _: UITableView) -> Int {
        1
    }

    func tableView(_: UITableView, numberOfRowsInSection _: Int) -> Int {
        settingsNotifsTVCReuseIdentifiers.count
    }

    func tableView(_: UITableView, viewForHeaderInSection _: Int) -> UIView? {
        let headerView = HoundTVViewPageHeaderFooterView()
        headerView.setup(title: "Notifications")
        return headerView
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard indexPath.row < settingsNotifsTVCReuseIdentifiers.count else {
            return HoundTableViewCell()
        }
        let identifier = settingsNotifsTVCReuseIdentifiers[indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: identifier, for: indexPath)
        if let cell = cell as? SettingsNotifsUseNotificationsTVC {
            cell.setup(delegate: self)
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let identifier = settingsNotifsTVCReuseIdentifiers[indexPath.row]
        switch identifier {
        case SettingsNotifsCategoriesTVC.reuseIdentifier:
            let vc = SettingsNotifsCategoriesVC()
            PresentationManager.enqueueViewController(vc)
        case SettingsNotifsAlarmsTVC.reuseIdentifier:
            let vc = SettingsNotifsAlarmsVC()
            PresentationManager.enqueueViewController(vc)
        default:
            break
        }
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBackground
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        view.addSubview(tableView)
    }

    override func setupConstraints() {
        super.setupConstraints()
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }
}

// MARK: - PresentationQueueExclusive

extension SettingsNotifsVC: PresentationQueueExclusive {}
