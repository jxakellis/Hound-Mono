//
//  SettingsAppearanceVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/16/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

private enum InterfaceStyleOption: CaseIterable {
    case light, dark, system
    
    var title: String {
        switch self {
        case .light: return "Light"
        case .dark: return "Dark"
        case .system: return "System"
        }
    }
    
    var userInterfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .light: return .light
        case .dark: return .dark
        case .system: return .unspecified
        }
    }
    
    static func index(for style: UIUserInterfaceStyle) -> Int {
        switch style {
        case .light: return allCases.firstIndex(of: .light) ?? 0
        case .dark: return allCases.firstIndex(of: .dark) ?? 0
        default: return allCases.firstIndex(of: .system) ?? 0
        }
    }
    
    static func from(index: Int) -> InterfaceStyleOption {
        return allCases[safe: index] ?? .system
    }
}

/// Handles tracking of the appearance preferences that require a reload before persisting changes.
private struct ReloadRequiringSettingsCoordinator {
    struct Snapshot {
        var is24Hour: Bool
        var usesDeviceTimeZone: Bool
        var userTimeZone: TimeZone?
    }

    struct FinalState {
        let is24HourTime: Bool
        let usesDeviceTimeZone: Bool
        let userTimeZone: TimeZone
        let requestBody: JSONRequestBody
    }

    private var baseline: Snapshot
    private let deviceTimeZone: TimeZone

    private var pendingIs24Hour: Bool?
    private var pendingUsesDeviceTimeZone: Bool?
    private var pendingUserTimeZone: TimeZone?

    init(initialIs24Hour: Bool, initialUsesDeviceTimeZone: Bool, initialUserTimeZone: TimeZone?, deviceTimeZone: TimeZone) {
        baseline = Snapshot(
            is24Hour: initialIs24Hour,
            usesDeviceTimeZone: initialUsesDeviceTimeZone,
            userTimeZone: initialUserTimeZone
        )
        self.deviceTimeZone = deviceTimeZone
    }

    var hasPendingChanges: Bool {
        return resolvedIs24Hour != baseline.is24Hour
            || resolvedUsesDeviceTimeZone != baseline.usesDeviceTimeZone
            || storedUserTimeZone.identifier != baselineStoredTimeZoneIdentifier
    }

    var resolvedIs24Hour: Bool {
        pendingIs24Hour ?? baseline.is24Hour
    }

    var resolvedUsesDeviceTimeZone: Bool {
        pendingUsesDeviceTimeZone ?? baseline.usesDeviceTimeZone
    }

    private var resolvedUserTimeZone: TimeZone? {
        pendingUserTimeZone ?? baseline.userTimeZone
    }

    var storedUserTimeZone: TimeZone {
        resolvedUserTimeZone ?? deviceTimeZone
    }

    var displayTimeZone: TimeZone {
        resolvedUsesDeviceTimeZone ? deviceTimeZone : storedUserTimeZone
    }

    var baselineSnapshot: Snapshot {
        baseline
    }

    mutating func updateIs24Hour(_ newValue: Bool) {
        pendingIs24Hour = (newValue == baseline.is24Hour) ? nil : newValue
    }

    mutating func updateUsesDeviceTimeZone(_ newValue: Bool) {
        pendingUsesDeviceTimeZone = (newValue == baseline.usesDeviceTimeZone) ? nil : newValue
    }

    mutating func updateUserTimeZone(_ newValue: TimeZone) {
        pendingUserTimeZone = (newValue.identifier == baselineStoredTimeZoneIdentifier) ? nil : newValue
    }

    mutating func resetPendingChanges() {
        pendingIs24Hour = nil
        pendingUsesDeviceTimeZone = nil
        pendingUserTimeZone = nil
    }

    mutating func applyCommittedValues() {
        baseline.is24Hour = resolvedIs24Hour
        baseline.usesDeviceTimeZone = resolvedUsesDeviceTimeZone
        baseline.userTimeZone = storedUserTimeZone
        resetPendingChanges()
    }

    func makeFinalState() -> FinalState? {
        guard hasPendingChanges else { return nil }

        var body: JSONRequestBody = [:]

        if resolvedIs24Hour != baseline.is24Hour {
            body[Constant.Key.userConfigurationIs24HourTime.rawValue] = .bool(resolvedIs24Hour)
        }

        if resolvedUsesDeviceTimeZone != baseline.usesDeviceTimeZone {
            body[Constant.Key.userConfigurationUsesDeviceTimeZone.rawValue] = .bool(resolvedUsesDeviceTimeZone)
            body[Constant.Key.userConfigurationDeviceTimeZone.rawValue] = .string(deviceTimeZone.identifier)
        }

        if storedUserTimeZone.identifier != baselineStoredTimeZoneIdentifier {
            body[Constant.Key.userConfigurationUserTimeZone.rawValue] = .string(storedUserTimeZone.identifier)
        }

        guard body.isEmpty == false else { return nil }

        return FinalState(
            is24HourTime: resolvedIs24Hour,
            usesDeviceTimeZone: resolvedUsesDeviceTimeZone,
            userTimeZone: storedUserTimeZone,
            requestBody: body
        )
    }

    private var baselineStoredTimeZoneIdentifier: String {
        (baseline.userTimeZone ?? deviceTimeZone).identifier
    }
}

enum SettingsAppearanceDropDownTypes: String, HoundDropDownType {
    case timeZone = "DropDownTimeZone"
}

final class SettingsAppearanceVC: HoundScrollViewController,
                                  HoundDropDownDataSource,
                                  HoundDropDownManagerDelegate {
    // MARK: - UIGestureRecognizerDelegate
    
    override func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool {
        return true
    }
    
    // MARK: - Elements
    
    private lazy var pageHeaderView: HoundPageSheetHeaderView = {
        let view = HoundPageSheetHeaderView(huggingPriority: 360, compressionResistancePriority: 360)
        view.pageHeaderLabel.text = "Appearance"
        view.backButton.shouldDismissParentViewController = false
        view.backButton.addTarget(self, action: #selector(didTapBackButton(_:)), for: .touchUpInside)
        return view
    }()
    
    private let interfaceStyleHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.text = "Theme"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()
    
    private let interfaceStyleSegmentedControl: HoundSegmentedControl = {
        let segmentedControl = HoundSegmentedControl()
        segmentedControl.selectedSegmentTintColor = UIColor.systemBlue
        
        for (index, option) in InterfaceStyleOption.allCases.enumerated() {
            segmentedControl.insertSegment(withTitle: option.title, at: index, animated: false)
        }
        
        let attributes: [NSAttributedString.Key: Any] = [.font: Constant.Visual.Font.emphasizedPrimaryRegularLabel, .foregroundColor: UIColor.systemBackground]
        
        segmentedControl.setTitleTextAttributes(attributes, for: .normal)
        segmentedControl.backgroundColor = UIColor.systemGray4
        segmentedControl.selectedSegmentIndex = InterfaceStyleOption.index(for: UserConfiguration.interfaceStyle)
        
        return segmentedControl
    }()
    
    private let measurementHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.text = "Measurement System"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()
    
    private let measurementSystemSegmentedControl: HoundSegmentedControl = {
        let segmentedControl = HoundSegmentedControl()
        segmentedControl.selectedSegmentTintColor = UIColor.systemBlue
        
        for (index, ms) in MeasurementSystem.allCases.enumerated() {
            segmentedControl.insertSegment(withTitle: ms.readableMeasurementSystem(), at: index, animated: false)
        }
        
        let attributes: [NSAttributedString.Key: Any] = [.font: Constant.Visual.Font.emphasizedPrimaryRegularLabel, .foregroundColor: UIColor.systemBackground]
        
        segmentedControl.setTitleTextAttributes(attributes, for: .normal)
        segmentedControl.backgroundColor = UIColor.systemGray4
        segmentedControl.selectedSegmentIndex = UserConfiguration.measurementSystem.rawValue
        
        return segmentedControl
    }()
    
    private let timeFormatHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.text = "Time Format"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()
    
    private let timeFormatSegmentedControl: HoundSegmentedControl = {
        let segmentedControl = HoundSegmentedControl()
        segmentedControl.selectedSegmentTintColor = UIColor.systemBlue
        
        ["12-Hour", "24-Hour"].enumerated().forEach { index, title in
            segmentedControl.insertSegment(withTitle: title, at: index, animated: false)
        }
        
        let attributes: [NSAttributedString.Key: Any] = [.font: Constant.Visual.Font.emphasizedPrimaryRegularLabel, .foregroundColor: UIColor.systemBackground]
        
        segmentedControl.setTitleTextAttributes(attributes, for: .normal)
        segmentedControl.backgroundColor = UIColor.systemGray4
        segmentedControl.selectedSegmentIndex = UserConfiguration.is24HourTime ? 1 : 0
        
        return segmentedControl
    }()
    
    private let hapticsHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.text = "Haptics"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()
    
    private lazy var hapticsEnabledSwitch: HoundSwitch = {
        let uiSwitch = HoundSwitch(huggingPriority: 260, compressionResistancePriority: 260)
        uiSwitch.isOn = UserConfiguration.isHapticsEnabled
        return uiSwitch
    }()
    
    private let usesDeviceTimeZoneHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.text = "Use Device Time Zone"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()
    
    private lazy var usesDeviceTimeZoneSwitch: HoundSwitch = {
        let uiSwitch = HoundSwitch(huggingPriority: 255, compressionResistancePriority: 255)
        uiSwitch.isOn = UserConfiguration.usesDeviceTimeZone
        return uiSwitch
    }()
    
    private lazy var timeZoneLabel: HoundLabel = {
        let label = HoundLabel()
        label.applyStyle(.borderThinGray)
        label.placeholder = "Select a time zone..."
        label.shouldInsetText = true
        label.isUserInteractionEnabled = true
        label.addGestureRecognizer(dropDownManager.showHideDropDownGesture(identifier: .timeZone, delegate: self))
        dropDownManager.register(identifier: .timeZone, label: label, autoscroll: .always)
        return label
    }()

    private lazy var dropDownManager = HoundDropDownManager<SettingsAppearanceDropDownTypes>(rootView: containerView, dataSource: self, delegate: self)

    private lazy var reloadCoordinator = ReloadRequiringSettingsCoordinator(
        initialIs24Hour: UserConfiguration.is24HourTime,
        initialUsesDeviceTimeZone: UserConfiguration.usesDeviceTimeZone,
        initialUserTimeZone: UserConfiguration.userTimeZone,
        deviceTimeZone: UserConfiguration.deviceTimeZone
    )
    
    @objc private func didUpdateInterfaceStyle(_ sender: Any) {
        guard let sender = sender as? HoundSegmentedControl else { return }
        
        /// Assumes the segmented control is configured for interfaceStyle selection (0: light, 1: dark, 2: unspecified). Using the selectedSegmentIndex, queries the server to update the interfaceStyle UserConfiguration. If successful, then changes UI to new interface style and saves new UserConfiguration value. If unsuccessful, reverts the selectedSegmentIndex to the position before the change, doesn't change the UI interface style, and doesn't save the new UserConfiguration value
        
        let selectedOption = InterfaceStyleOption.from(index: sender.selectedSegmentIndex)
        let beforeUpdateInterfaceStyle = UserConfiguration.interfaceStyle
        
        UserConfiguration.interfaceStyle = selectedOption.userInterfaceStyle
        
        let body: JSONRequestBody = [Constant.Key.userConfigurationInterfaceStyle.rawValue: .int(selectedOption.userInterfaceStyle.rawValue)]
        
        UserRequest.update(
            body: body,
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { responseStatus, _ in
            guard responseStatus != .failureResponse else {
                // Revert local values to previous state due to an error
                UserConfiguration.interfaceStyle = beforeUpdateInterfaceStyle
                sender.selectedSegmentIndex = InterfaceStyleOption.index(for: beforeUpdateInterfaceStyle)
                return
            }
        }
    }
    
    @objc private func didUpdateMeasurementSystem(_ sender: Any) {
        guard let sender = sender as? HoundSegmentedControl else { return }
        
        /// Assumes the segmented control is configured for measurementSystem selection (0: imperial, 1: metric, 2: both).
        let beforeUpdateMeasurementSystem = UserConfiguration.measurementSystem
        
        UserConfiguration.measurementSystem = MeasurementSystem(rawValue: sender.selectedSegmentIndex) ?? UserConfiguration.measurementSystem
        
        let body: JSONRequestBody = [Constant.Key.userConfigurationMeasurementSystem.rawValue: .int(UserConfiguration.measurementSystem.rawValue)]
        
        UserRequest.update(
            body: body,
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { responseStatus, _ in
            guard responseStatus != .failureResponse else {
                // Revert local values to previous state due to an error
                UserConfiguration.measurementSystem = beforeUpdateMeasurementSystem
                sender.selectedSegmentIndex = beforeUpdateMeasurementSystem.rawValue
                return
            }
        }
    }
    
    @objc private func didUpdateTimeFormat(_ sender: Any) {
        guard let sender = sender as? HoundSegmentedControl else { return }

        let newIs24Hour = sender.selectedSegmentIndex == 1
        reloadCoordinator.updateIs24Hour(newIs24Hour)
        handleReloadStateMutation(animatedSwitch: false)
    }

    @objc private func didToggleHapticsEnabled(_: Any) {
        let beforeUpdate = UserConfiguration.isHapticsEnabled

        UserConfiguration.isHapticsEnabled = hapticsEnabledSwitch.isOn
        
        let body: JSONRequestBody = [Constant.Key.userConfigurationIsHapticsEnabled.rawValue: .bool(UserConfiguration.isHapticsEnabled)]
        
        UserRequest.update(
            body: body,
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { responseStatus, _ in
            guard responseStatus != .failureResponse else {
                UserConfiguration.isHapticsEnabled = beforeUpdate
                self.hapticsEnabledSwitch.setOn(beforeUpdate, animated: true)
                return
            }
        }
    }

    @objc private func didToggleUsesDeviceTimeZone(_: Any) {
        reloadCoordinator.updateUsesDeviceTimeZone(usesDeviceTimeZoneSwitch.isOn)
        handleReloadStateMutation(animatedSwitch: true)
    }
    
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

        refreshReloadRequiredControls(animatedSwitch: false)
        updateDismissalPrevention()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        presentationController?.delegate = self
    }

    // MARK: - Functions

    private func handleReloadStateMutation(animatedSwitch: Bool) {
        refreshReloadRequiredControls(animatedSwitch: animatedSwitch)
        updateDismissalPrevention()
    }

    private func refreshReloadRequiredControls(animatedSwitch: Bool) {
        timeFormatSegmentedControl.selectedSegmentIndex = reloadCoordinator.resolvedIs24Hour ? 1 : 0

        let usesDeviceTimeZone = reloadCoordinator.resolvedUsesDeviceTimeZone
        usesDeviceTimeZoneSwitch.setOn(usesDeviceTimeZone, animated: animatedSwitch)
        timeZoneLabel.isEnabled = !usesDeviceTimeZone

        // Don't provide the current time zone so the label text never appends (current) to the end.
        timeZoneLabel.text = reloadCoordinator.displayTimeZone.displayName(currentTimeZone: nil)
    }

    private func updateDismissalPrevention() {
        isModalInPresentation = reloadCoordinator.hasPendingChanges
    }

    @objc private func didTapBackButton(_: Any) {
        attemptToDismissAppearanceSettings()
    }

    private func attemptToDismissAppearanceSettings() {
        guard reloadCoordinator.hasPendingChanges else {
            isModalInPresentation = false
            dismiss(animated: true)
            return
        }
        presentReloadConfirmation()
    }

    private func presentReloadConfirmation() {
        let alertController = HoundConfirmationAlertController(
            style: .custom(
                defaultTitle: "Reload Now",
                defaultMessage: "Hound must restart to apply changes",
                confirmActionTitle: "Reload",
                confirmActionStyle: .default
            ),
            confirmHandler: { [weak self] in
                self?.performReloadForPendingChanges()
            },
            cancelHandler: { [weak self] in
                guard let self else { return }
                self.reloadCoordinator.resetPendingChanges()
                self.refreshReloadRequiredControls(animatedSwitch: true)
                self.updateDismissalPrevention()
            }
        )

        PresentationManager.enqueueViewController(alertController)
    }

    private func performReloadForPendingChanges() {
        guard let finalState = reloadCoordinator.makeFinalState() else {
            isModalInPresentation = false
            dismiss(animated: true)
            return
        }

        let baseline = reloadCoordinator.baselineSnapshot

        PresentationManager.beginFetchingInformationIndicator()

        UserConfiguration.is24HourTime = finalState.is24HourTime
        UserConfiguration.usesDeviceTimeZone = finalState.usesDeviceTimeZone
        UserConfiguration.userTimeZone = finalState.userTimeZone

        UserRequest.update(
            body: finalState.requestBody,
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { responseStatus, _ in
            PresentationManager.endFetchingInformationIndicator {
                guard responseStatus != .failureResponse else {
                    UserConfiguration.is24HourTime = baseline.is24Hour
                    UserConfiguration.usesDeviceTimeZone = baseline.usesDeviceTimeZone
                    UserConfiguration.userTimeZone = baseline.userTimeZone
                    self.reloadCoordinator.resetPendingChanges()
                    self.refreshReloadRequiredControls(animatedSwitch: true)
                    self.updateDismissalPrevention()
                    return
                }

                self.reloadCoordinator.applyCommittedValues()
                self.updateDismissalPrevention()
                PresentationManager.dismissToViewControllerIfNotPresentingOrQueued(target: ServerSyncVC.self)
            }
        }
    }

    // MARK: - HoundDropDownManagerDelegate
    
    @objc func didTapScreen(sender: UITapGestureRecognizer) {
        dropDownManager.hideDropDownIfNotTapped(sender: sender)
    }
    
    func willShowDropDown(_ identifier: any HoundDropDownType, animated: Bool) {
        guard let type = identifier as? SettingsAppearanceDropDownTypes else { return }
        switch type {
        case .timeZone:
            let rows = min(6.5, CGFloat(TimeZone.houndTimeZones.count))
            dropDownManager.show(identifier: .timeZone, numberOfRowsToShow: rows, animated: animated)
        }
    }
    
    // MARK: - HoundDropDownDataSource
    
    func setupCellForDropDown(cell: HoundDropDownTVC, indexPath: IndexPath, identifier: any HoundDropDownType) {
        guard let type = identifier as? SettingsAppearanceDropDownTypes else { return }
        switch type {
        case .timeZone:
            let tz = TimeZone.houndTimeZones[indexPath.row]
            // we only want to show (current) if the cell's tz genuinely matches the current device tz (not just the selected one)
            cell.label.text = tz.displayName(currentTimeZone: UserConfiguration.deviceTimeZone)
            let selectedIdentifier = reloadCoordinator.storedUserTimeZone.identifier
            cell.setCustomSelected(tz.identifier == selectedIdentifier, animated: false)
        }
    }

    func numberOfRows(section _: Int, identifier: any HoundDropDownType) -> Int {
        guard let type = identifier as? SettingsAppearanceDropDownTypes else { return 0 }
        switch type {
        case .timeZone:
            return TimeZone.houndTimeZones.count
        }
    }
    
    func numberOfSections(identifier _: any HoundDropDownType) -> Int {
        1
    }
    
    func selectItemInDropDown(indexPath: IndexPath, identifier: any HoundDropDownType) {
        guard let type = identifier as? SettingsAppearanceDropDownTypes else { return }
        guard let dropDown = dropDownManager.dropDown(for: type) else { return }
        switch type {
        case .timeZone:
            let newTz = TimeZone.houndTimeZones[indexPath.row]
            dropDown.hideDropDown(animated: true)
            reloadCoordinator.updateUserTimeZone(newTz)
            handleReloadStateMutation(animatedSwitch: false)
        }
    }
    
    func firstSelectedIndexPath(identifier: any HoundDropDownType) -> IndexPath? {
        guard let type = identifier as? SettingsAppearanceDropDownTypes else { return nil }
        switch type {
        case .timeZone:
            let tz = reloadCoordinator.storedUserTimeZone
            if let idx = TimeZone.houndTimeZones.firstIndex(of: tz) {
                return IndexPath(row: idx, section: 0)
            }
        }
        return nil
    }
    
    // MARK: - Setup Elements
    
    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBackground
        
        super.setupGeneratedViews()
    }
    
    override func addSubViews() {
        super.addSubViews()
        containerView.addSubview(pageHeaderView)
        containerView.addSubview(interfaceStyleSegmentedControl)
        containerView.addSubview(interfaceStyleHeaderLabel)
        containerView.addSubview(measurementHeaderLabel)
        containerView.addSubview(measurementSystemSegmentedControl)
        containerView.addSubview(timeFormatHeaderLabel)
        containerView.addSubview(timeFormatSegmentedControl)
        containerView.addSubview(usesDeviceTimeZoneHeaderLabel)
        containerView.addSubview(usesDeviceTimeZoneSwitch)
        containerView.addSubview(timeZoneLabel)
        containerView.addSubview(hapticsHeaderLabel)
        containerView.addSubview(hapticsEnabledSwitch)
        
        let didTapScreenGesture = UITapGestureRecognizer(
            target: self,
            action: #selector(didTapScreen(sender:))
        )
        didTapScreenGesture.delegate = self
        didTapScreenGesture.cancelsTouchesInView = false
        containerView.addGestureRecognizer(didTapScreenGesture)
        
        interfaceStyleSegmentedControl.addTarget(self, action: #selector(didUpdateInterfaceStyle), for: .valueChanged)
        measurementSystemSegmentedControl.addTarget(self, action: #selector(didUpdateMeasurementSystem), for: .valueChanged)
        timeFormatSegmentedControl.addTarget(self, action: #selector(didUpdateTimeFormat), for: .valueChanged)
        hapticsEnabledSwitch.addTarget(self, action: #selector(didToggleHapticsEnabled), for: .valueChanged)
        usesDeviceTimeZoneSwitch.addTarget(self, action: #selector(didToggleUsesDeviceTimeZone), for: .valueChanged)
    }
    
    override func setupConstraints() {
        super.setupConstraints()

        // pageHeaderView
        NSLayoutConstraint.activate([
            pageHeaderView.topAnchor.constraint(equalTo: containerView.topAnchor),
            pageHeaderView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            pageHeaderView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor)
        ])
        
        // interfaceStyleHeaderLabel
        NSLayoutConstraint.activate([
            interfaceStyleHeaderLabel.topAnchor.constraint(equalTo: pageHeaderView.bottomAnchor, constant: Constant.Constraint.Spacing.contentTallIntraVert),
            interfaceStyleHeaderLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            interfaceStyleHeaderLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset)
        ])
        
        // interfaceStyleSegmentedControl
        NSLayoutConstraint.activate([
            interfaceStyleSegmentedControl.topAnchor.constraint(equalTo: interfaceStyleHeaderLabel.bottomAnchor, constant: Constant.Constraint.Spacing.contentIntraVert),
            interfaceStyleSegmentedControl.leadingAnchor.constraint(equalTo: interfaceStyleHeaderLabel.leadingAnchor),
            interfaceStyleSegmentedControl.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset),
            interfaceStyleSegmentedControl.createHeightMultiplier(Constant.Constraint.Input.segmentedHeightMultiplier, relativeToWidthOf: view),
            interfaceStyleSegmentedControl.createMaxHeight(Constant.Constraint.Input.segmentedMaxHeight)
        ])
        
        // measurementHeaderLabel
        NSLayoutConstraint.activate([
            measurementHeaderLabel.topAnchor.constraint(equalTo: interfaceStyleSegmentedControl.bottomAnchor, constant: Constant.Constraint.Spacing.contentSectionVert),
            measurementHeaderLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            measurementHeaderLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset)
        ])
        
        // measurementSystemSegmentedControl
        NSLayoutConstraint.activate([
            measurementSystemSegmentedControl.topAnchor.constraint(equalTo: measurementHeaderLabel.bottomAnchor, constant: Constant.Constraint.Spacing.contentIntraVert),
            measurementSystemSegmentedControl.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            measurementSystemSegmentedControl.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset),
            measurementSystemSegmentedControl.createHeightMultiplier(Constant.Constraint.Input.segmentedHeightMultiplier, relativeToWidthOf: view),
            measurementSystemSegmentedControl.createMaxHeight(Constant.Constraint.Input.segmentedMaxHeight)
        ])
        
        // timeFormatHeaderLabel
        NSLayoutConstraint.activate([
            timeFormatHeaderLabel.topAnchor.constraint(equalTo: measurementSystemSegmentedControl.bottomAnchor, constant: Constant.Constraint.Spacing.contentSectionVert),
            timeFormatHeaderLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            timeFormatHeaderLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset)
        ])
        
        // timeFormatSegmentedControl
        NSLayoutConstraint.activate([
            timeFormatSegmentedControl.topAnchor.constraint(equalTo: timeFormatHeaderLabel.bottomAnchor, constant: Constant.Constraint.Spacing.contentIntraVert),
            timeFormatSegmentedControl.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            timeFormatSegmentedControl.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset),
            timeFormatSegmentedControl.createHeightMultiplier(Constant.Constraint.Input.segmentedHeightMultiplier, relativeToWidthOf: view),
            timeFormatSegmentedControl.createMaxHeight(Constant.Constraint.Input.segmentedMaxHeight)
        ])
        
        // usesDeviceTimeZoneHeaderLabel
        NSLayoutConstraint.activate([
            usesDeviceTimeZoneHeaderLabel.topAnchor.constraint(equalTo: timeFormatSegmentedControl.bottomAnchor, constant: Constant.Constraint.Spacing.contentSectionVert),
            usesDeviceTimeZoneHeaderLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset)
        ])
        
        // usesDeviceTimeZoneSwitch
        NSLayoutConstraint.activate([
            usesDeviceTimeZoneSwitch.centerYAnchor.constraint(equalTo: usesDeviceTimeZoneHeaderLabel.centerYAnchor),
            usesDeviceTimeZoneSwitch.leadingAnchor.constraint(equalTo: usesDeviceTimeZoneHeaderLabel.trailingAnchor, constant: Constant.Constraint.Spacing.contentIntraHori),
            usesDeviceTimeZoneSwitch.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset * 2.0)
        ])
        
        // timeZoneLabel
        NSLayoutConstraint.activate([
            timeZoneLabel.topAnchor.constraint(equalTo: usesDeviceTimeZoneHeaderLabel.bottomAnchor, constant: Constant.Constraint.Spacing.contentTallIntraVert),
            timeZoneLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset),
            timeZoneLabel.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset),
            timeZoneLabel.createHeightMultiplier(Constant.Constraint.Input.textFieldHeightMultiplier, relativeToWidthOf: view),
            timeZoneLabel.createMaxHeight(Constant.Constraint.Input.textFieldMaxHeight)
        ])
        
        // hapticsHeaderLabel
        NSLayoutConstraint.activate([
            hapticsHeaderLabel.topAnchor.constraint(equalTo: timeZoneLabel.bottomAnchor, constant: Constant.Constraint.Spacing.contentSectionVert),
            // extra space for dropdown to fully extend
            hapticsHeaderLabel.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -Constant.Constraint.Spacing.absoluteVertInset - Constant.Constraint.Spacing.dropDownExpansionBuffer),
            hapticsHeaderLabel.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: Constant.Constraint.Spacing.absoluteHoriInset)
        ])
        
        // hapticsEnabledSwitch
        NSLayoutConstraint.activate([
            hapticsEnabledSwitch.centerYAnchor.constraint(equalTo: hapticsHeaderLabel.centerYAnchor),
            hapticsEnabledSwitch.leadingAnchor.constraint(equalTo: hapticsHeaderLabel.trailingAnchor, constant: Constant.Constraint.Spacing.contentIntraHori),
            hapticsEnabledSwitch.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -Constant.Constraint.Spacing.absoluteHoriInset * 2.0)
        ])
    }
}

extension SettingsAppearanceVC: UIAdaptivePresentationControllerDelegate {
    func presentationControllerShouldDismiss(_ presentationController: UIPresentationController) -> Bool {
        return !reloadCoordinator.hasPendingChanges
    }

    func presentationControllerDidAttemptToDismiss(_ presentationController: UIPresentationController) {
        guard reloadCoordinator.hasPendingChanges else { return }
        presentReloadConfirmation()
    }
}

// MARK: - PresentationQueueExclusive

extension SettingsAppearanceVC: PresentationQueueExclusive {}
