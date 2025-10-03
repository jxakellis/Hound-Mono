//
//  SettingsGenerationVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/13/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

protocol SettingsGenerationVCDelegate: AnyObject {
    func didUpdateDogManager(sender: Sender, dogManager: DogManager)
}

final class SettingsGenerationVC: HoundScrollViewController {
    // MARK: - Elements

    private let pageHeaderView: HoundViewPageHeaderView = {
        let view = HoundViewPageHeaderView()
        view.pageHeaderLabel.text = "Generation"
        view.isDescriptionEnabled = true
        view.pageDescriptionLabel.text = "Do NOT use Hound's Development Tools unless you are debugging Hound. These actions overwrite local data and can create unstable states"
        return view
    }()

    private lazy var generateLogsButton: HoundButton = {
        let button = HoundButton()
        button.staticCornerRadius = nil
        button.setTitle("Generate Logs", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton
        button.applyStyle(.buttonDefault)
        button.addTarget(self, action: #selector(didTapGenerateLogs), for: .touchUpInside)
        return button
    }()

    private lazy var replaceWithScreenshotButton: HoundButton = {
        let button = HoundButton()
        button.staticCornerRadius = nil
        button.setTitle("Replace with Screenshot", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton
        button.applyStyle(.buttonDestructive)
        button.addTarget(self, action: #selector(didTapReplaceWithScreenshot), for: .touchUpInside)
        return button
    }()

    private lazy var buttonStack: HoundStackView = {
        let stack = HoundStackView(arrangedSubviews: [generateLogsButton, replaceWithScreenshotButton])
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTallIntraVert
        return stack
    }()

    // MARK: - Properties

    private weak var delegate: SettingsGenerationVCDelegate?
    private var dogManager: DogManager = .init()
    private var generateLogsStartDatePicker: HoundDatePicker?
    private var generateLogsEndDatePicker: HoundDatePicker?

    // MARK: - Setup

    func setup(dogManager: DogManager, delegate: SettingsGenerationVCDelegate) {
        self.dogManager = dogManager
        self.delegate = delegate
    }

    // MARK: - Actions

    @objc private func didTapGenerateLogs(_: Any) {
        var numberTextField: HoundTextField?
        let alert = HoundAlertController(title: "Generate Logs", message: nil)
        alert.addTextField { textField in
            textField.placeholder = "Number of logs"
            textField.keyboardType = .numberPad
            numberTextField = textField
        }

        let defaultEndDate = Date()
        let defaultStartDate = Calendar.user.date(byAdding: .month, value: -1, to: defaultEndDate) ?? defaultEndDate

        let startHeaderLabel = HoundLabel()
        startHeaderLabel.text = "Start Date"
        startHeaderLabel.font = Constant.Visual.Font.secondaryHeaderLabel

        let endHeaderLabel = HoundLabel()
        endHeaderLabel.text = "End Date"
        endHeaderLabel.font = Constant.Visual.Font.secondaryHeaderLabel

        let startDatePicker = HoundDatePicker.makePrewarmedPicker(style: .wheels)
        startDatePicker.datePickerMode = .dateAndTime
        startDatePicker.minuteInterval = Constant.Development.minuteInterval
        startDatePicker.maximumDate = defaultEndDate
        startDatePicker.setDate(defaultStartDate, animated: false)
        startDatePicker.addTarget(self, action: #selector(didChangeGenerateLogsStartDate(_:)), for: .valueChanged)

        let endDatePicker = HoundDatePicker.makePrewarmedPicker(style: .wheels)
        endDatePicker.datePickerMode = .dateAndTime
        endDatePicker.minuteInterval = Constant.Development.minuteInterval
        endDatePicker.minimumDate = defaultStartDate
        endDatePicker.maximumDate = Date()
        endDatePicker.setDate(defaultEndDate, animated: false)
        endDatePicker.addTarget(self, action: #selector(didChangeGenerateLogsEndDate(_:)), for: .valueChanged)

        startDatePicker.preferredDatePickerStyle = .wheels
        endDatePicker.preferredDatePickerStyle = .wheels

        let startStack = HoundStackView.inputFieldStack(startHeaderLabel)
        startStack.addArrangedSubview(startDatePicker)
        startStack.setCustomSpacing(Constant.Constraint.Spacing.contentIntraVert, after: startHeaderLabel)

        let endStack = HoundStackView.inputFieldStack(endHeaderLabel)
        endStack.addArrangedSubview(endDatePicker)
        endStack.setCustomSpacing(Constant.Constraint.Spacing.contentIntraVert, after: endHeaderLabel)

        let dateStack = HoundStackView()
        dateStack.axis = .vertical
        dateStack.spacing = Constant.Constraint.Spacing.contentIntraVert
        dateStack.addArrangedSubview(startStack)
        dateStack.addArrangedSubview(endStack)

        alert.addView(dateStack)

        generateLogsStartDatePicker = startDatePicker
        generateLogsEndDatePicker = endDatePicker

        let generateAction = HoundAlertController.Action(title: "Generate", style: .default) { [weak self] _ in
            guard let self else { return }
            defer {
                self.generateLogsStartDatePicker = nil
                self.generateLogsEndDatePicker = nil
            }

            guard let text = numberTextField?.text,
                  let numberOfLogs = Int(text),
                  numberOfLogs > 0,
                  let startDate = self.generateLogsStartDatePicker?.date,
                  let endDate = self.generateLogsEndDatePicker?.date else { return }

            guard startDate <= endDate else {
                let errorAlert = HoundAlertController(title: "Invalid Dates", message: "The start date must be earlier than the end date.")
                errorAlert.addAction(HoundAlertController.Action(title: "OK", style: .cancel, handler: nil))
                PresentationManager.enqueueViewController(errorAlert)
                return
            }

            PresentationManager.beginFetchingInformationIndicator()
            GenerationManager.generateRandomLogs(
                toDogManager: self.dogManager,
                numberOfLogs: numberOfLogs,
                startDate: startDate,
                endDate: endDate
            ) {
                PresentationManager.endFetchingInformationIndicator {
                    self.delegate?.didUpdateDogManager(
                        sender: Sender(source: self, lastLocation: self),
                        dogManager: self.dogManager
                    )
                }
            }
        }

        alert.addAction(generateAction)
        let cancelAction = HoundAlertController.Action(title: "Cancel", style: .cancel) { [weak self] _ in
            self?.generateLogsStartDatePicker = nil
            self?.generateLogsEndDatePicker = nil
        }
        alert.addAction(cancelAction)

        PresentationManager.enqueueViewController(alert)
    }

    @objc private func didChangeGenerateLogsStartDate(_ sender: UIDatePicker) {
        guard let endPicker = generateLogsEndDatePicker else { return }
        endPicker.minimumDate = sender.date
        if endPicker.date < sender.date {
            endPicker.setDate(sender.date, animated: true)
        }
    }

    @objc private func didChangeGenerateLogsEndDate(_ sender: UIDatePicker) {
        guard let startPicker = generateLogsStartDatePicker else { return }
        startPicker.maximumDate = sender.date
        if startPicker.date > sender.date {
            startPicker.setDate(sender.date, animated: true)
        }
    }

    @objc private func didTapReplaceWithScreenshot(_: Any) {
        PresentationManager.beginFetchingInformationIndicator()
        GenerationManager.generateScreenshotDogManager(currentDogManager: dogManager) { [weak self] generated in
            PresentationManager.endFetchingInformationIndicator {
                guard let self else { return }
                guard let generated else {
                    let alert = HoundAlertController(
                        title: "Generation Failed",
                        message: "Hound could not replace your pets with the screenshot demo. Please try again."
                    )
                    alert.addAction(HoundAlertController.Action(title: "OK", style: .cancel, handler: nil))
                    PresentationManager.enqueueViewController(alert)
                    return
                }

                LocalConfiguration.globalDogManager = generated
                LocalConfiguration.previousDogManagerSynchronization = Date()
                PersistenceManager.persistAllUserDefaults()

                self.dogManager = generated
                self.delegate?.didUpdateDogManager(
                    sender: Sender(source: self, lastLocation: self),
                    dogManager: generated
                )
            }
        }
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
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBackground
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        containerView.addSubview(pageHeaderView)
        containerView.addSubview(buttonStack)
    }

    override func setupConstraints() {
        super.setupConstraints()

        pageHeaderView.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.top)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges)
        }

        generateLogsButton.snp.makeConstraints { make in
            make.height.equalTo(containerView.snp.width).multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }

        replaceWithScreenshotButton.snp.makeConstraints { make in
            make.height.equalTo(containerView.snp.width).multipliedBy(Constant.Constraint.Button.regularHeightMultiplier)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
        }

        buttonStack.snp.makeConstraints { make in
            make.top.equalTo(pageHeaderView.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.horizontalEdges.equalTo(containerView.snp.horizontalEdges).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.bottom.lessThanOrEqualTo(containerView.snp.bottom).inset(Constant.Constraint.Spacing.absoluteVertInset)
        }
    }
}

// MARK: - PresentationQueueExclusive

extension SettingsGenerationVC: PresentationQueueExclusive {}
