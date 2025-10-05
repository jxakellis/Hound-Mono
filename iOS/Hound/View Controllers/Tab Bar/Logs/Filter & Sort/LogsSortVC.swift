//
//  LogsSortVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/4/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol LogsSortDelegate: AnyObject {
    func didUpdateLogsSort(logsSort: LogsSort)
}

enum LogsSortDropDownTypes: String, HoundDropDownType {
    case dateType = "DateType"
    case sortDirection = "SortDirection"
}

class LogsSortVC: HoundScrollViewController,
    HoundDropDownDataSource,
    HoundDropDownManagerDelegate,
    UIAdaptivePresentationControllerDelegate {
    // MARK: - UIGestureRecognizerDelegate

    override func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith _: UIGestureRecognizer) -> Bool {
        return true
    }

    // MARK: - UIAdaptivePresentationControllerDelegate

    func presentationControllerShouldDismiss(_: UIPresentationController) -> Bool {
        return !didUpdateInitialSort
    }

    func presentationControllerDidAttemptToDismiss(_: UIPresentationController) {
        if didUpdateInitialSort {
            presentUnsavedChangesAlert()
        }
    }

    // MARK: - Elements

    private lazy var pageHeaderView: HoundViewPageHeaderView = {
        let view = HoundViewPageHeaderView(huggingPriority: 350, compressionResistancePriority: 350)
        view.pageHeaderLabel.text = "Sort"
        view.backButton.shouldDismissParentViewController = false

        view.backButton.addTarget(self, action: #selector(didTapBack), for: .touchUpInside)

        return view
    }()

    private let dateTypeHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.text = "Sort By"
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()

    private lazy var dateTypeLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.primaryRegularLabel
        label.applyStyle(.borderThinGray)
        label.shouldInsetText = true

        label.isUserInteractionEnabled = true
        label.addGestureRecognizer(
            dropDownManager.showHideDropDownGesture(
                identifier: LogsSortDropDownTypes.dateType,
                delegate: self
            )
        )
        dropDownManager.register(identifier: .dateType, label: label, autoscroll: .always)

        return label
    }()

    private lazy var dateTypeStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(dateTypeHeaderLabel)
        stack.addArrangedSubview(dateTypeLabel)
        return stack
    }()

    private let sortDirectionHeaderLabel: HoundLabel = {
        let label = HoundLabel()
        label.text = "Order"
        // could also be Order/Direction
        label.font = Constant.Visual.Font.secondaryHeaderLabel
        return label
    }()

    private lazy var sortDirectionLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.primaryRegularLabel
        label.applyStyle(.borderThinGray)
        label.shouldInsetText = true

        label.isUserInteractionEnabled = true
        label.addGestureRecognizer(
            dropDownManager.showHideDropDownGesture(
                identifier: LogsSortDropDownTypes.sortDirection,
                delegate: self
            )
        )
        dropDownManager.register(identifier: .sortDirection, label: label, autoscroll: .always)

        return label
    }()

    private lazy var sortDirectionStack: HoundStackView = {
        let stack = HoundStackView.inputFieldStack(sortDirectionHeaderLabel)
        stack.addArrangedSubview(sortDirectionLabel)
        return stack
    }()

    private lazy var applyButton: HoundButton = {
        let button = HoundButton(huggingPriority: 230, compressionResistancePriority: 230)
        button.staticCornerRadius = nil

        button.setTitle("Apply", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton

        button.applyStyle(.buttonDefault)

        button.shouldDismissParentViewController = true

        button.addTarget(self, action: #selector(didTapApply), for: .touchUpInside)

        return button
    }()

    private lazy var resetButton: HoundButton = {
        let button = HoundButton(huggingPriority: 220, compressionResistancePriority: 220)
        button.staticCornerRadius = nil

        button.setTitle("Reset", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton

        button.applyStyle(.buttonCancel)

        button.shouldDismissParentViewController = true

        button.addTarget(self, action: #selector(didTapReset), for: .touchUpInside)

        return button
    }()

    private lazy var dropDownManager = HoundDropDownManager<LogsSortDropDownTypes>(
        rootView: containerView,
        dataSource: self,
        delegate: self
    )

    @objc private func didTapApply(_: Any) {
        guard let sort else { return }
        delegate?.didUpdateLogsSort(logsSort: sort)
    }

    @objc private func didTapReset(_: Any) {
        sort?.reset()
        if let sort {
            delegate?.didUpdateLogsSort(logsSort: sort)
        }
    }

    @objc private func didTapBack(_: Any) {
        guard didUpdateInitialSort else {
            dismiss(animated: true)
            return
        }
        presentUnsavedChangesAlert()
    }

    // MARK: - Properties

    private weak var delegate: LogsSortDelegate?

    private var sort: LogsSort?
    private var initialSort: LogsSort?
    private var configuration: LogsSortConfiguration = .default

    private var didUpdateInitialSort: Bool {
        guard let sort, let initialSort else { return false }
        return sort != initialSort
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

        updateDynamicUIElements()
    }

    private var didSetupCustomSubviews: Bool = false

    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)

        guard didSetupCustomSubviews == false else { return }

        didSetupCustomSubviews = true

        updateDynamicUIElements()
    }

    // MARK: - Setup

    func setup(delegate: LogsSortDelegate, sort: LogsSort, configuration: LogsSortConfiguration) {
        self.delegate = delegate
        self.configuration = configuration

        let workingSort = configuration.sanitizedCopy(from: sort)
        let initialSortCopy = configuration.sanitizedCopy(from: sort)

        self.sort = workingSort
        initialSort = initialSortCopy

        updateSectionVisibility()
        updateDynamicUIElements()
    }

    // MARK: - Functions

    private func updateDynamicUIElements() {
        if let sort {
            dateTypeLabel.text = sort.dateType.readableValue
            sortDirectionLabel.text = sort.sortDirection.readableValue
        }
    }

    private func updateSectionVisibility() {
        let shouldShowDateType = configuration.availableDateTypes.count > 1
        dateTypeStack.isHidden = !shouldShowDateType
        dateTypeStack.isUserInteractionEnabled = shouldShowDateType
        if shouldShowDateType == false {
            dropDownManager.hide(identifier: .dateType, animated: false)
        }

        let shouldShowSortDirection = configuration.availableDirections.count > 1
        sortDirectionStack.isHidden = !shouldShowSortDirection
        sortDirectionStack.isUserInteractionEnabled = shouldShowSortDirection
        if shouldShowSortDirection == false {
            dropDownManager.hide(identifier: .sortDirection, animated: false)
        }
    }

    // MARK: - Drop Down

    @objc private func didTapScreen(sender: UITapGestureRecognizer) {
        dropDownManager.hideDropDownIfNotTapped(sender: sender)
    }

    func willShowDropDown(_ identifier: any HoundDropDownType, animated: Bool) {
        guard let type = identifier as? LogsSortDropDownTypes else { return }

        let rows: CGFloat = {
            switch type {
            case .dateType:
                return CGFloat(configuration.availableDateTypes.count)
            case .sortDirection:
                return CGFloat(configuration.availableDirections.count)
            }
        }()

        guard rows > 0 else {
            dropDownManager.hide(identifier: type, animated: animated)
            return
        }

        dropDownManager.show(
            identifier: type,
            numberOfRowsToShow: min(HoundDropDown<LogsSortDropDownTypes>.LocalConstant.maximumVisibleRows, rows),
            animated: animated
        )
    }

    // MARK: - Drop Down Data Source

    func setupCellForDropDown(cell: HoundDropDownTVC, indexPath: IndexPath, identifier: any HoundDropDownType) {
        guard let type = identifier as? LogsSortDropDownTypes else { return }
        switch type {
        case .dateType:
            guard indexPath.row < configuration.availableDateTypes.count else { return }
            let field = configuration.availableDateTypes[indexPath.row]
            cell.setCustomSelected(sort?.dateType == field, animated: false)
            cell.label.text = field.readableValue
        case .sortDirection:
            guard indexPath.row < configuration.availableDirections.count else { return }
            let direction = configuration.availableDirections[indexPath.row]
            cell.setCustomSelected(sort?.sortDirection == direction, animated: false)
            cell.label.text = direction.readableValue
        }
    }

    func numberOfRows(section _: Int, identifier: any HoundDropDownType) -> Int {
        guard let type = identifier as? LogsSortDropDownTypes else { return 0 }
        switch type {
        case .dateType:
            return configuration.availableDateTypes.count
        case .sortDirection:
            return configuration.availableDirections.count
        }
    }

    func numberOfSections(identifier: any HoundDropDownType) -> Int {
        guard let type = identifier as? LogsSortDropDownTypes else { return 0 }
        switch type {
        case .dateType, .sortDirection:
            return 1
        }
    }

    func selectItemInDropDown(indexPath: IndexPath, identifier: any HoundDropDownType) {
        guard let type = identifier as? LogsSortDropDownTypes else { return }
        guard let dropDown = dropDownManager.dropDown(for: type) else { return }
        guard let cell = dropDown.dropDownTableView?.cellForRow(at: indexPath) as? HoundDropDownTVC else { return }

        switch type {
        case .dateType:
            guard let sort else { return }
            guard indexPath.row < configuration.availableDateTypes.count else { return }
            let type = configuration.availableDateTypes[indexPath.row]

            // prevent deselection. we shuld always have one selected
            guard type != sort.dateType else {
                return
            }

            cell.setCustomSelected(true, animated: true)
            sort.dateType = type
            dropDown.hideDropDown(animated: true)
        case .sortDirection:
            guard let sort else { return }
            guard indexPath.row < configuration.availableDirections.count else { return }
            let type = configuration.availableDirections[indexPath.row]

            // prevent deselection. we shuld always have one selected
            guard type != sort.sortDirection else {
                return
            }

            cell.setCustomSelected(true, animated: true)
            sort.sortDirection = type
            dropDown.hideDropDown(animated: true)
        }
        updateDynamicUIElements()
    }

    func firstSelectedIndexPath(identifier: any HoundDropDownType) -> IndexPath? {
        guard let sort else { return nil }
        guard let type = identifier as? LogsSortDropDownTypes else { return nil }
        switch type {
        case .dateType:
            if let idx = configuration.availableDateTypes
                .firstIndex(where: { $0 == sort.dateType }) {
                return IndexPath(row: idx, section: 0)
            }
        case .sortDirection:
            if let idx = configuration.availableDirections
                .firstIndex(where: { $0 == sort.sortDirection }) {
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

        containerView.addSubview(dateTypeStack)

        containerView.addSubview(sortDirectionStack)

        containerView.addSubview(applyButton)
        containerView.addSubview(resetButton)

        let didTapScreenGesture = UITapGestureRecognizer(target: self, action: #selector(didTapScreen(sender:)))
        didTapScreenGesture.delegate = self
        didTapScreenGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(didTapScreenGesture)
    }

    override func setupConstraints() {
        super.setupConstraints()

        pageHeaderView.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.top)
            make.leading.equalTo(containerView.snp.leading)
            make.trailing.equalTo(containerView.snp.trailing)
        }

        dateTypeStack.snp.makeConstraints { make in
            make.top.equalTo(pageHeaderView.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.horizontalEdges.equalTo(containerView).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }
        dateTypeLabel.snp.makeConstraints { make in
            make.height.equalTo(containerView.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        sortDirectionStack.snp.makeConstraints { make in
            make.top.equalTo(dateTypeStack.snp.bottom).offset(Constant.Constraint.Spacing.contentSectionVert)
            make.horizontalEdges.equalTo(containerView).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }
        sortDirectionLabel.snp.makeConstraints { make in
            make.height.equalTo(containerView.snp.width).multipliedBy(Constant.Constraint.Input.textFieldHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Input.textFieldMaxHeight)
        }

        applyButton.snp.makeConstraints { make in
            make.top.equalTo(sortDirectionStack.snp.bottom).offset(Constant.Constraint.Spacing.contentSectionVert)
            make.horizontalEdges.equalTo(containerView).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.height.equalTo(containerView.snp.width).multipliedBy(Constant.Constraint.Button.regularHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }

        resetButton.snp.makeConstraints { make in
            make.top.equalTo(applyButton.snp.bottom).offset(Constant.Constraint.Spacing.contentSectionVert)
            make.bottom.equalTo(containerView.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
            make.horizontalEdges.equalTo(containerView).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.height.equalTo(containerView.snp.width).multipliedBy(Constant.Constraint.Button.regularHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }
    }
}

// MARK: - PresentationQueueExclusive

extension LogsSortVC: PresentationQueueExclusive {}
