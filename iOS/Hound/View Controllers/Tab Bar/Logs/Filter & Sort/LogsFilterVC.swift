//
//  LogsFilterVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 11/20/23.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol LogsFilterDelegate: AnyObject {
    func didUpdateLogsFilter(logsFilter: LogsFilter)
}

enum LogsFilterDropDownTypes: String, HoundDropDownType {
    case filterTimeRange = "DropDownFilterTimeRange"
    case filterDogs = "DropDownFilterDogs"
    case filterLogActions = "DropDownFilterLogActions"
    case filterFamilyMembers = "DropDownFilterFamilyMembers"
}

class LogsFilterVC: HoundScrollViewController,
    HoundDropDownDataSource,
    HoundDropDownManagerDelegate,
    UITextFieldDelegate,
    UIAdaptivePresentationControllerDelegate {
    // MARK: - UITextFieldDelegate

    func textFieldShouldReturn(_: UITextField) -> Bool {
        dismissKeyboard()
        return false
    }

    // MARK: - UIGestureRecognizerDelegate

    override func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool {
        return true
    }

    // MARK: - UIAdaptivePresentationControllerDelegate

    func presentationControllerShouldDismiss(_: UIPresentationController) -> Bool {
        return !didUpdateInitialFilter
    }

    func presentationControllerDidAttemptToDismiss(_: UIPresentationController) {
        if didUpdateInitialFilter {
            presentUnsavedChangesAlert()
        }
    }

    // MARK: - Elements

    private lazy var pageHeaderView: HoundViewPageHeaderView = {
        let view = HoundViewPageHeaderView(huggingPriority: 350, compressionResistancePriority: 350)
        view.pageHeaderLabel.text = "Filter"
        view.backButton.shouldDismissParentViewController = false
        view.backButton.addTarget(self, action: #selector(didTapBack), for: .touchUpInside)
        return view
    }()

    private let timeRangeSectionLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 340, compressionResistancePriority: 340)
        label.text = "Time Range"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()

    private lazy var timeRangeFieldLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 335, compressionResistancePriority: 335)
        label.font = Constant.Visual.Font.primaryRegularLabel
        label.applyStyle(.borderThinGray)
        label.shouldInsetText = true
        label.placeholder = "Select a date to filter by..."

        label.isUserInteractionEnabled = true
        label.addGestureRecognizer(
            dropDownManager.showHideDropDownGesture(
                identifier: LogsFilterDropDownTypes.filterTimeRange,
                delegate: self
            )
        )
        dropDownManager.register(identifier: .filterTimeRange, label: label, autoscroll: .always)

        return label
    }()

    private lazy var timeRangeFromDatePicker: HoundDatePicker = {
        let picker = HoundDatePicker.makePrewarmedPicker()
        picker.datePickerMode = .dateAndTime
        picker.minuteInterval = Constant.Development.minuteInterval
        picker.addTarget(self, action: #selector(didChangeFromDate(_:)), for: .valueChanged)
        return picker
    }()

    private let timeRangeToHeaderLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 300, compressionResistancePriority: 300)
        label.text = "to"
        label.font = Constant.Visual.Font.primaryRegularLabel
        label.textAlignment = .center
        return label
    }()

    private lazy var timeRangeToDatePicker: HoundDatePicker = {
        let picker = HoundDatePicker.makePrewarmedPicker()
        picker.datePickerMode = .dateAndTime
        picker.minuteInterval = Constant.Development.minuteInterval
        picker.addTarget(self, action: #selector(didChangeToDate(_:)), for: .valueChanged)
        return picker
    }()

    private lazy var timeRangeDateStack: HoundStackView = {
        let stack = HoundStackView()
        stack.addArrangedSubview(timeRangeFromDatePicker)
        stack.addArrangedSubview(timeRangeToHeaderLabel)
        stack.addArrangedSubview(timeRangeToDatePicker)
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = Constant.Constraint.Spacing.contentIntraVert
        return stack
    }()

    private lazy var timeRangeStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(timeRangeSectionLabel)
        stack.addArrangedSubview(timeRangeFieldLabel)
        stack.addArrangedSubview(timeRangeDateStack)
        stack.setCustomSpacing(Constant.Constraint.Spacing.contentIntraVert, after: timeRangeSectionLabel)
        stack.setCustomSpacing(Constant.Constraint.Spacing.contentIntraVert, after: timeRangeFieldLabel)
        return stack
    }()

    private let onlyShowMyLikesSectionLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 235, compressionResistancePriority: 235)
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        label.text = "Only Show My Likes"
        return label
    }()

    private lazy var onlyShowMyLikesSwitch: HoundSwitch = {
        let uiSwitch = HoundSwitch(huggingPriority: 230, compressionResistancePriority: 230)
        uiSwitch.addTarget(self, action: #selector(didToggleOnlyShowMyLikes), for: .valueChanged)
        return uiSwitch
    }()

    private let onlyShowMyLikesSpacerView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return view
    }()

    private lazy var onlyShowMyLikesStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .horizontal
        stack.alignment = .center
        stack.distribution = .fill
        stack.spacing = Constant.Constraint.Spacing.contentIntraHori
        stack.addArrangedSubview(onlyShowMyLikesSectionLabel)
        stack.addArrangedSubview(onlyShowMyLikesSpacerView)
        stack.addArrangedSubview(onlyShowMyLikesSwitch)
        return stack
    }()

    private let searchSectionLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 300, compressionResistancePriority: 300)
        label.text = "Search Text"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()

    private lazy var searchTextField: HoundTextField = {
        let textField = HoundTextField(huggingPriority: 295, compressionResistancePriority: 295)
        textField.delegate = self
        textField.placeholder = "Search notes, units, and more..."
        textField.shouldInsetText = true
        textField.backgroundColor = UIColor.systemBackground
        textField.applyStyle(.borderThinGray)
        textField.addTarget(self, action: #selector(didChangeSearchText(_:)), for: .editingChanged)
        textField.autocapitalizationType = .none
        textField.textContentType = .none
        return textField
    }()

    private lazy var searchStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(searchSectionLabel)
        stack.addArrangedSubview(searchTextField)
        stack.setCustomSpacing(Constant.Constraint.Spacing.contentIntraVert, after: searchSectionLabel)
        return stack
    }()

    private let dogsSectionLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 290, compressionResistancePriority: 290)
        label.text = "Pets"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()

    private lazy var filterDogsLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 280, compressionResistancePriority: 280)
        label.font = Constant.Visual.Font.primaryRegularLabel
        label.applyStyle(.borderThinGray)
        label.placeholder = "Select a pet (or pets)..."
        label.shouldInsetText = true

        label.isUserInteractionEnabled = true
        label.addGestureRecognizer(
            dropDownManager.showHideDropDownGesture(
                identifier: LogsFilterDropDownTypes.filterDogs,
                delegate: self
            )
        )
        dropDownManager.register(identifier: .filterDogs, label: label, autoscroll: .always)

        return label
    }()

    private lazy var dogsStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(dogsSectionLabel)
        stack.addArrangedSubview(filterDogsLabel)
        stack.setCustomSpacing(Constant.Constraint.Spacing.contentIntraVert, after: dogsSectionLabel)
        return stack
    }()

    private let logActionsSectionLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 270, compressionResistancePriority: 270)
        label.text = "Actions"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()

    private lazy var filterLogActionsSectionLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 260, compressionResistancePriority: 260)
        label.font = Constant.Visual.Font.primaryRegularLabel
        label.applyStyle(.borderThinGray)
        label.placeholder = "Select an action (or actions)..."
        label.shouldInsetText = true

        label.isUserInteractionEnabled = true
        label.addGestureRecognizer(
            dropDownManager.showHideDropDownGesture(
                identifier: LogsFilterDropDownTypes.filterLogActions,
                delegate: self
            )
        )
        dropDownManager.register(identifier: .filterLogActions, label: label, autoscroll: .always)

        return label
    }()

    private lazy var logActionsStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(logActionsSectionLabel)
        stack.addArrangedSubview(filterLogActionsSectionLabel)
        stack.setCustomSpacing(Constant.Constraint.Spacing.contentIntraVert, after: logActionsSectionLabel)
        return stack
    }()

    private let familyMembersSectionLabel: HoundLabel = {
        let label = HoundLabel()
        label.text = "Family Members"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()

    private lazy var filterFamilyMembersLabel: HoundLabel = {
        let label = HoundLabel(huggingPriority: 240, compressionResistancePriority: 240)
        label.font = Constant.Visual.Font.primaryRegularLabel
        label.applyStyle(.borderThinGray)
        label.placeholder = "Select a family member (or members)..."
        label.shouldInsetText = true

        label.isUserInteractionEnabled = true
        label.addGestureRecognizer(
            dropDownManager.showHideDropDownGesture(
                identifier: LogsFilterDropDownTypes.filterFamilyMembers,
                delegate: self
            )
        )
        dropDownManager.register(identifier: .filterFamilyMembers, label: label, autoscroll: .always)

        return label
    }()

    private lazy var familyMembersStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(familyMembersSectionLabel)
        stack.addArrangedSubview(filterFamilyMembersLabel)
        stack.setCustomSpacing(Constant.Constraint.Spacing.contentIntraVert, after: familyMembersSectionLabel)
        return stack
    }()

    private lazy var resetButton: HoundButton = {
        let button = HoundButton(huggingPriority: 220, compressionResistancePriority: 220)
        button.staticCornerRadius = nil

        button.setTitle("Reset", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton

        button.applyStyle(.buttonCancel)

        button.addTarget(self, action: #selector(didTapResetFilter), for: .touchUpInside)

        return button
    }()

    private lazy var applyButton: HoundButton = {
        let button = HoundButton(huggingPriority: 230, compressionResistancePriority: 230)
        button.staticCornerRadius = nil

        button.setTitle("Apply", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton

        button.applyStyle(.buttonDefault)

        button.addTarget(self, action: #selector(didTapApplyFilter), for: .touchUpInside)

        return button
    }()

    private lazy var buttonsStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.alignment = .fill
        stack.distribution = .fill
        stack.spacing = Constant.Constraint.Spacing.contentSectionVert
        stack.addArrangedSubview(applyButton)
        stack.addArrangedSubview(resetButton)
        return stack
    }()

    private lazy var contentStack: HoundStackView = {
        let stack = HoundStackView()
        stack.axis = .vertical
        stack.alignment = .fill
        stack.distribution = .fill
        stack.spacing = Constant.Constraint.Spacing.contentSectionVert
        stack.addArrangedSubview(timeRangeStack)
        stack.addArrangedSubview(onlyShowMyLikesStack)
        stack.addArrangedSubview(searchStack)
        stack.addArrangedSubview(dogsStack)
        stack.addArrangedSubview(logActionsStack)
        stack.addArrangedSubview(familyMembersStack)
        stack.addArrangedSubview(buttonsStack)
        stack.setCustomSpacing(Constant.Constraint.Spacing.contentTallIntraVert, after: familyMembersStack)
        return stack
    }()

    private lazy var dropDownManager = HoundDropDownManager<LogsFilterDropDownTypes>(
        rootView: containerView,
        dataSource: self,
        delegate: self
    )

    @objc private func didTapBack(_: Any) {
        guard didUpdateInitialFilter else {
            dismiss(animated: true)
            return
        }
        presentUnsavedChangesAlert()
    }

    @objc private func didChangeFromDate(_ sender: UIDatePicker) {
        guard let filter else { return }
        filter.setTimeRangeFromDate(sender.date)
        // timeRangeFromDate could have overwritten timeRangeToDate, so timeRangeToDate could have been rewritten
        timeRangeToDatePicker.setDate(filter.timeRangeToDate, animated: true)
    }

    @objc private func didChangeToDate(_ sender: UIDatePicker) {
        guard let filter else { return }
        filter.setTimeRangeToDate(sender.date)
        // timeRangeToDate could have overwritten timeRangeFromDate, so timeRangeFromDate could have been rewritten
        timeRangeFromDatePicker.setDate(filter.timeRangeFromDate, animated: true)
    }

    @objc private func didToggleOnlyShowMyLikes(_ sender: HoundSwitch) {
        filter?.onlyShowMyLikes = sender.isOn
    }

    @objc private func didChangeSearchText(_ sender: UITextField) {
        filter?.searchText = sender.text ?? ""
    }

    @objc private func didTapResetFilter(_: Any) {
        filter?.reset()
        if let filter {
            delegate?.didUpdateLogsFilter(logsFilter: filter)
        }
        dismiss(animated: true)
    }

    @objc private func didTapApplyFilter(_: Any) {
        guard let filter else { return }

        delegate?.didUpdateLogsFilter(logsFilter: filter)
        dismiss(animated: true)
    }

    // MARK: - Properties

    private weak var delegate: LogsFilterDelegate?

    private var filter: LogsFilter?
    private var initialFilter: LogsFilter?
    private var configuration: LogsFilterConfiguration = .chronological

    private var didUpdateInitialFilter: Bool {
        guard let filter, let initialFilter else { return false }
        return filter != initialFilter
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

        presentationController?.delegate = self
    }

    // MARK: - Setup

    func setup(delegate: LogsFilterDelegate, filter: LogsFilter, configuration: LogsFilterConfiguration) {
        self.delegate = delegate
        self.configuration = configuration

        let workingFilter = configuration.sanitizedCopy(from: filter)
        let initialFilterCopy = configuration.sanitizedCopy(from: filter)

        self.filter = workingFilter
        initialFilter = initialFilterCopy

        updateSectionVisibility()
        updateTimeRangeField(animated: false)

        if configuration.isEnabled(.timeRange) {
            timeRangeFromDatePicker.setDate(workingFilter.timeRangeFromDate, animated: false)
            timeRangeToDatePicker.setDate(workingFilter.timeRangeToDate, animated: false)
        }

        if configuration.isEnabled(.searchText) {
            searchTextField.text = workingFilter.searchText
        }
        else {
            searchTextField.text = nil
        }

        if configuration.isEnabled(.onlyShowMyLikes) {
            onlyShowMyLikesSwitch.setOn(workingFilter.onlyShowMyLikes, animated: false)
        }
        else {
            onlyShowMyLikesSwitch.setOn(false, animated: false)
        }

        updateFilterDogText()
        updateFilterLogActionsText()
        updateFilterFamilyMembersText()
    }

    // MARK: - Functions

    private func updateSectionVisibility() {
        updateTimeRangeVisibility()

        let shouldShowOnlyShowMyLikes = configuration.isEnabled(.onlyShowMyLikes)
        onlyShowMyLikesStack.isHidden = !shouldShowOnlyShowMyLikes
        onlyShowMyLikesStack.isUserInteractionEnabled = shouldShowOnlyShowMyLikes
        if shouldShowOnlyShowMyLikes == false {
            onlyShowMyLikesSwitch.setOn(false, animated: false)
        }

        let shouldShowSearch = configuration.isEnabled(.searchText)
        searchStack.isHidden = !shouldShowSearch
        searchStack.isUserInteractionEnabled = shouldShowSearch
        if shouldShowSearch == false {
            searchTextField.resignFirstResponder()
        }

        let shouldShowDogs = configuration.isEnabled(.dogs)
        dogsStack.isHidden = !shouldShowDogs
        dogsStack.isUserInteractionEnabled = shouldShowDogs
        if shouldShowDogs == false {
            dropDownManager.hide(identifier: .filterDogs, animated: false)
        }

        let shouldShowLogActions = configuration.isEnabled(.logActions)
        logActionsStack.isHidden = !shouldShowLogActions
        logActionsStack.isUserInteractionEnabled = shouldShowLogActions
        if shouldShowLogActions == false {
            dropDownManager.hide(identifier: .filterLogActions, animated: false)
        }

        let shouldShowFamilyMembers = configuration.isEnabled(.familyMembers)
        familyMembersStack.isHidden = !shouldShowFamilyMembers
        familyMembersStack.isUserInteractionEnabled = shouldShowFamilyMembers
        if shouldShowFamilyMembers == false {
            dropDownManager.hide(identifier: .filterFamilyMembers, animated: false)
        }
    }

    private func updateTimeRangeVisibility() {
        let shouldShow = configuration.isEnabled(.timeRange)
        timeRangeStack.isHidden = !shouldShow
        timeRangeStack.isUserInteractionEnabled = shouldShow
        if !shouldShow {
            dropDownManager.hide(identifier: .filterTimeRange, animated: false)
        }
    }

    private func updateTimeRangeField(animated _: Bool) {
        guard let filter else { return }
        timeRangeFieldLabel.text = filter.timeRangeField?.readableValue
        let isHidden = filter.timeRangeField == nil

        guard timeRangeDateStack.isHidden != isHidden else { return }
        if timeRangeDateStack.isHidden != isHidden {
            UIView.transition(
                with: timeRangeDateStack,
                duration: Constant.Visual.Animation.showOrHideSingleElement,
                options: [.transitionCrossDissolve, .showHideTransitionViews]
            ) {
                self.timeRangeDateStack.isHidden = isHidden
            }
        }
        else {
            timeRangeDateStack.isHidden = isHidden
        }

        remakeTimeRangeDateConstraints()

        let duration = isHidden
            ? Constant.Visual.Animation.hideMultipleElements
            : Constant.Visual.Animation.showMultipleElements
        view.performAnimatedLayoutIfNeeded(
            duration: duration,
            usingSpringWithDamping: Constant.Visual.Animation.defaultSpringDamping,
            initialSpringVelocity: Constant.Visual.Animation.defaultSpringVelocity,
            options: [.curveEaseInOut, .beginFromCurrentState],
        )
    }

    private func updateFilterDogText() {
        guard configuration.isEnabled(.dogs) else {
            filterDogsLabel.text = nil
            return
        }

        if let filter, filter.filteredDogsUUIDs.count >= 1 {
            filterDogsLabel.text = {
                if filter.filteredDogsUUIDs.count == 1, let dogUUID = filter.filteredDogsUUIDs.first {
                    // The user only has one dog selected to filter by
                    return filter.dogManagerForDogUUIDs.findDog(dogUUID: dogUUID)?.dogName ?? Constant.Visual.Text.unknownName
                }
                else if filter.filteredDogsUUIDs.count > 1, filter.filteredDogsUUIDs.count < filter.availableDogs.count {
                    // The user has multiple, but not all, dogs selected to filter by
                    return "Multiple"
                }

                // The user has all dogs selected to filter by
                return "All"
            }()
        }
        else {
            // The user has no dogs selected to filter by, so we interpret this as including all dogs in the filter
            filterDogsLabel.text = nil
        }
    }

    private func updateFilterLogActionsText() {
        guard configuration.isEnabled(.logActions) else {
            filterLogActionsSectionLabel.text = nil
            return
        }

        if let filter, filter.filteredLogActionActionTypeIds.count >= 1 {
            filterLogActionsSectionLabel.text = {
                if filter.filteredLogActionActionTypeIds.count == 1, let logActionTypeId = filter.filteredLogActionActionTypeIds.first {
                    // The user only has one log action selected to filter by
                    return LogActionType.find(logActionTypeId: logActionTypeId).convertToReadableName(customActionName: nil, includeMatchingEmoji: true)
                }
                else if filter.filteredLogActionActionTypeIds.count > 1, filter.filteredLogActionActionTypeIds.count < filter.availableLogActions.count {
                    // The user has multiple, but not all, log actions selected to filter by
                    return "Multiple"
                }

                // The user has all log actions selected to filter by
                return "All"
            }()
        }
        else {
            // The user has no log actions selected to filter by, so we interpret this as including all log actions in the filter
            filterLogActionsSectionLabel.text = nil
        }
    }

    private func updateFilterFamilyMembersText() {
        guard configuration.isEnabled(.familyMembers) else {
            filterFamilyMembersLabel.text = nil
            return
        }

        if let filter, filter.filteredFamilyMemberUserIds.count >= 1 {
            filterFamilyMembersLabel.text = {
                if filter.filteredFamilyMemberUserIds.count == 1, let userId = filter.filteredFamilyMemberUserIds.first {
                    // The user only has one family member selected to filter by
                    return FamilyInformation.findFamilyMember(userId: userId)?.displayFullName ?? Constant.Visual.Text.unknownName
                }
                else if filter.filteredFamilyMemberUserIds.count > 1, filter.filteredFamilyMemberUserIds.count < filter.availableFamilyMembers.count {
                    // The user has multiple, but not all, family members selected to filter by
                    return "Multiple"
                }

                // The user has all family members selected to filter by
                return "All"
            }()
        }
        else {
            // The user has no family member selected to filter by, so we interpret this as including all family members in the filter
            filterFamilyMembersLabel.text = nil
        }
    }

    // MARK: - Drop Down

    @objc private func didTapScreen(sender: UITapGestureRecognizer) {
        dropDownManager.hideDropDownIfNotTapped(sender: sender)
        if let senderView = sender.view {
            let point = sender.location(in: senderView)
            if let deepestTouchedView = senderView.hitTest(point, with: nil),
               deepestTouchedView.isDescendant(of: searchTextField) == false {
                dismissKeyboard()
            }
        }
    }

    func willShowDropDown(_ identifier: any HoundDropDownType, animated: Bool) {
        guard let type = identifier as? LogsFilterDropDownTypes else { return }

        let rows: CGFloat = { () -> CGFloat in
            switch type {
            case .filterTimeRange:
                guard configuration.isEnabled(.timeRange) else { return 0.0 }
                return CGFloat(filter?.availableTimeRangeFields.count ?? 0)
            case .filterDogs:
                guard configuration.isEnabled(.dogs) else { return 0.0 }
                return CGFloat(filter?.availableDogs.count ?? 0)
            case .filterLogActions:
                guard configuration.isEnabled(.logActions) else { return 0.0 }
                return CGFloat(filter?.availableLogActions.count ?? 0)
            case .filterFamilyMembers:
                guard configuration.isEnabled(.familyMembers) else { return 0.0 }
                return CGFloat(filter?.availableFamilyMembers.count ?? 0)
            }
        }()

        guard rows > 0 else {
            dropDownManager.hide(identifier: type, animated: animated)
            return
        }

        dropDownManager.show(
            identifier: type,
            numberOfRowsToShow: min(6.5, rows),
            animated: animated
        )
    }

    // MARK: - Drop Down Data Source

    func setupCellForDropDown(cell: HoundDropDownTVC, indexPath: IndexPath, identifier: any HoundDropDownType) {
        guard let filter else { return }
        guard let type = identifier as? LogsFilterDropDownTypes else { return }
        switch type {
        case .filterTimeRange:
            guard configuration.isEnabled(.timeRange) else { return }
            guard indexPath.row < filter.availableTimeRangeFields.count else { return }
            let timeRangeField = filter.availableTimeRangeFields[indexPath.row]
            cell.setCustomSelected(filter.timeRangeField == timeRangeField, animated: false)
            cell.label.text = timeRangeField.readableValue
        case .filterDogs:
            guard configuration.isEnabled(.dogs) else { return }
            guard indexPath.row < filter.availableDogs.count else { return }
            let dog = filter.availableDogs[indexPath.row]
            cell.setCustomSelected(filter.filteredDogsUUIDs.contains(dog.dogUUID), animated: false)
            cell.label.text = dog.dogName
        case .filterLogActions:
            guard configuration.isEnabled(.logActions) else { return }
            guard indexPath.row < filter.availableLogActions.count else { return }
            let logActionType = filter.availableLogActions[indexPath.row]
            cell.setCustomSelected(filter.filteredLogActionActionTypeIds.contains(logActionType.logActionTypeId), animated: false)
            cell.label.text = logActionType.convertToReadableName(customActionName: nil, includeMatchingEmoji: true)
        case .filterFamilyMembers:
            guard configuration.isEnabled(.familyMembers) else { return }
            guard indexPath.row < filter.availableFamilyMembers.count else { return }
            let familyMember = filter.availableFamilyMembers[indexPath.row]
            cell.setCustomSelected(filter.filteredFamilyMemberUserIds.contains(familyMember.userId), animated: false)
            cell.label.text = familyMember.displayFullName ?? Constant.Visual.Text.unknownName
        }
    }

    func numberOfRows(section _: Int, identifier: any HoundDropDownType) -> Int {
        guard let filter else {
            return 0
        }
        guard let type = identifier as? LogsFilterDropDownTypes else { return 0 }
        switch type {
        case .filterTimeRange:
            guard configuration.isEnabled(.timeRange) else { return 0 }
            return filter.availableTimeRangeFields.count
        case .filterDogs:
            guard configuration.isEnabled(.dogs) else { return 0 }
            return filter.availableDogs.count
        case .filterLogActions:
            guard configuration.isEnabled(.logActions) else { return 0 }
            return filter.availableLogActions.count
        case .filterFamilyMembers:
            guard configuration.isEnabled(.familyMembers) else { return 0 }
            return filter.availableFamilyMembers.count
        }
    }

    func numberOfSections(identifier: any HoundDropDownType) -> Int {
        guard let type = identifier as? LogsFilterDropDownTypes else { return 0 }
        switch type {
        case .filterTimeRange, .filterDogs, .filterLogActions, .filterFamilyMembers:
            return 1
        }
    }

    func selectItemInDropDown(indexPath: IndexPath, identifier: any HoundDropDownType) {
        guard let filter else { return }
        guard let type = identifier as? LogsFilterDropDownTypes else { return }
        guard let dropDown = dropDownManager.dropDown(for: type) else { return }
        guard let cell = dropDown.dropDownTableView?.cellForRow(at: indexPath) as? HoundDropDownTVC else { return }

        switch type {
        case .filterTimeRange:
        guard configuration.isEnabled(.timeRange) else { return }
            guard indexPath.row < filter.availableTimeRangeFields.count else { return }
            guard !cell.isCustomSelected else {
                cell.setCustomSelected(false, animated: true)
                filter.timeRangeField = nil
                updateTimeRangeField(animated: true)
                return
            }

            if let previouslySelected = filter.timeRangeField, let previouslySelectedIndex = filter.availableTimeRangeFields.firstIndex(of: previouslySelected) {
                let previouslySelectedIndexPath = IndexPath(row: previouslySelectedIndex, section: 0)
                let previousSelectedCell = dropDown.dropDownTableView?.cellForRow(at: previouslySelectedIndexPath) as? HoundDropDownTVC
                previousSelectedCell?.setCustomSelected(false, animated: true)
            }

            cell.setCustomSelected(true, animated: true)

            let type = filter.availableTimeRangeFields[indexPath.row]
            filter.timeRangeField = type
            updateTimeRangeField(animated: true)

            dropDown.hideDropDown(animated: true)
        case .filterDogs:
            guard configuration.isEnabled(.dogs) else { return }
            guard indexPath.row < filter.availableDogs.count else { return }
            let dogSelected = filter.availableDogs[indexPath.row]
            let beforeSelectNumberOfDogsSelected = filter.availableDogs.count
            if cell.isCustomSelected == true {
                filter.filteredDogsUUIDs.remove(dogSelected.dogUUID)
            }
            else {
                filter.filteredDogsUUIDs.insert(dogSelected.dogUUID)
            }
            cell.setCustomSelected(!cell.isCustomSelected, animated: true)
            updateFilterDogText()

            if beforeSelectNumberOfDogsSelected == 0 || filter.filteredDogsUUIDs.count == filter.availableDogs.count {
                dropDown.hideDropDown(animated: true)
            }
        case .filterLogActions:
            guard configuration.isEnabled(.logActions) else { return }
            guard indexPath.row < filter.availableLogActions.count else { return }
            let selectedLogAction = filter.availableLogActions[indexPath.row]
            let beforeSelectNumberOfLogActionsSelected = filter.availableLogActions.count
            if cell.isCustomSelected == true {
                filter.filteredLogActionActionTypeIds.remove(selectedLogAction.logActionTypeId)
            }
            else {
                filter.filteredLogActionActionTypeIds.insert(selectedLogAction.logActionTypeId)
            }

            cell.setCustomSelected(!cell.isCustomSelected, animated: true)
            updateFilterLogActionsText()

            if beforeSelectNumberOfLogActionsSelected == 0 || filter.filteredLogActionActionTypeIds.count == filter.availableLogActions.count {
                dropDown.hideDropDown(animated: true)
            }
        case .filterFamilyMembers:
            guard configuration.isEnabled(.familyMembers) else { return }
            guard indexPath.row < filter.availableFamilyMembers.count else { return }
            let familyMemberSelected = filter.availableFamilyMembers[indexPath.row]
            let beforeSelectNumberOfFamilyMembersSelected = filter.availableFamilyMembers.count
            if cell.isCustomSelected == true {
                filter.filteredFamilyMemberUserIds.remove(familyMemberSelected.userId)
            }
            else {
                filter.filteredFamilyMemberUserIds.insert(familyMemberSelected.userId)
            }
            cell.setCustomSelected(!cell.isCustomSelected, animated: true)
            updateFilterFamilyMembersText()

            if beforeSelectNumberOfFamilyMembersSelected == 0 || filter.filteredFamilyMemberUserIds.count == filter.availableFamilyMembers.count {
                dropDown.hideDropDown(animated: true)
            }
        }
    }

    func firstSelectedIndexPath(identifier: any HoundDropDownType) -> IndexPath? {
        guard let filter else { return nil }
        guard let type = identifier as? LogsFilterDropDownTypes else { return nil }
        switch type {
        case .filterTimeRange:
            guard configuration.isEnabled(.timeRange) else { return nil }
            if let idx = filter.availableTimeRangeFields
                .firstIndex(where: { $0 == filter.timeRangeField }) {
                return IndexPath(row: idx, section: 0)
            }
        case .filterDogs:
            guard configuration.isEnabled(.dogs) else { return nil }
            if let idx = filter.filteredDogsUUIDs
                .compactMap({ uuid in filter.availableDogs.firstIndex(where: { $0.dogUUID == uuid }) })
                .min() {
                return IndexPath(row: idx, section: 0)
            }
        case .filterLogActions:
            guard configuration.isEnabled(.logActions) else { return nil }
            if let idx = filter.filteredLogActionActionTypeIds
                .compactMap({ id in filter.availableLogActions.firstIndex(where: { $0.logActionTypeId == id }) })
                .min() {
                return IndexPath(row: idx, section: 0)
            }
        case .filterFamilyMembers:
            guard configuration.isEnabled(.familyMembers) else { return nil }
            if let idx = filter.filteredFamilyMemberUserIds
                .compactMap({ userId in filter.availableFamilyMembers.firstIndex(where: { $0.userId == userId }) })
                .min() {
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

        containerView.addSubview(contentStack)

        let didTapScreenGesture = UITapGestureRecognizer(target: self, action: #selector(didTapScreen(sender:)))
        didTapScreenGesture.delegate = self
        didTapScreenGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(didTapScreenGesture)
    }

    private func remakeTimeRangeDateConstraints() {
        timeRangeFromDatePicker.snp.remakeConstraints { make in
            if !timeRangeDateStack.isHidden, !timeRangeFromDatePicker.isHidden {
                make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Input.segmentedHeightMultiplier).priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Input.segmentedMaxHeight)
            }
        }

        timeRangeToDatePicker.snp.remakeConstraints { make in
            if !timeRangeDateStack.isHidden, !timeRangeToDatePicker.isHidden {
                make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Input.segmentedHeightMultiplier).priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Input.segmentedMaxHeight)
            }
        }
    }

    override func setupConstraints() {
        super.setupConstraints()

        pageHeaderView.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.top)
            make.leading.equalTo(containerView.snp.leading)
            make.trailing.equalTo(containerView.snp.trailing)
        }

        contentStack.snp.makeConstraints { make in
            make.top.equalTo(pageHeaderView.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.horizontalEdges.equalTo(containerView).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.equalTo(containerView.snp.bottom).offset(-Constant.Constraint.Spacing.absoluteVertInset * 2.0)
        }

        timeRangeFieldLabel.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        remakeTimeRangeDateConstraints()

        searchTextField.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        filterDogsLabel.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        filterLogActionsSectionLabel.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        filterFamilyMembersLabel.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        applyButton.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.regularHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }

        resetButton.snp.makeConstraints { make in
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.regularHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }
    }
}

// MARK: - PresentationQueueExclusive

extension LogsFilterVC: PresentationQueueExclusive {}
