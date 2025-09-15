//
//  RemindersIntroductionVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 5/6/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

protocol RemindersIntroductionVCDelegate: AnyObject {
    func didUpdateDogManager(sender: Sender, dogManager: DogManager)
}

final class RemindersIntroductionVC: HoundViewController {
    // MARK: - Elements

    private lazy var introductionView: HoundIntroductionView = {
        let view = HoundIntroductionView()
        view.backgroundImageView.image = UIImage(named: "creamBackyardCoupleTeachingDogTrick")
        view.pageHeaderLabel.text = "Reminders"
        view.pageDescriptionLabel.text = "We'll create reminders (and automations) that are useful for most dogs. Do you want to use them?"
        return view
    }()

    private lazy var setUpRemindersButton: HoundButton = {
        let button = HoundButton(huggingPriority: 270, compressionResistancePriority: 270)

        // TODO i dont like this working for "Reminders" and "Set Up Reminders" as it over looks the fact that we add other defaults as well. we can't say Reminders & Automations as thats too wordy and long, but we need a better wording to indicate this
        button.setTitle("Set Up Reminders", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton
        button.applyStyle(.buttonDefault)
        button.addTarget(self, action: #selector(didTouchUpInsideSetUpReminders), for: .touchUpInside)

        return button
    }()

    private lazy var maybeLaterButton: HoundButton = {
        let button = HoundButton(huggingPriority: 260, compressionResistancePriority: 260)

        button.setTitle("Maybe Later", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton
        button.applyStyle(.buttonCancel)
        button.addTarget(self, action: #selector(didTouchUpInsideMaybeLater), for: .touchUpInside)

        return button
    }()

    /// Stack view containing the two buttons
    private var buttonStack: UIStackView!

    // MARK: - Properties

    private weak var delegate: RemindersIntroductionVCDelegate?
    private var dogManager = DogManager()

    // MARK: - Main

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
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        LocalConfiguration.localHasCompletedRemindersIntroductionViewController = true
    }

    // MARK: - Setup

    func setup(delegate: RemindersIntroductionVCDelegate, dogManager: DogManager) {
        self.delegate = delegate
        self.dogManager = dogManager
    }

    // MARK: - Functions

    @objc private func didTouchUpInsideSetUpReminders(_: Any) {
        setUpRemindersButton.isEnabled = false
        maybeLaterButton.isEnabled = false

        NotificationPermissionsManager.shared.requestNotificationAuthorization(shouldAdviseUserBeforeRequestingNotifications: true) {
            guard let dog = self.dogManager.dogs.first else {
                self.dismiss(animated: true, completion: nil)
                return
            }

            let remindersToCreate = Reminder.Default.reminders
            var createdReminders: [Reminder] = []
            let triggersToCreate = Trigger.Default.triggers
            var createdTriggers: [Trigger] = []
            PresentationManager.beginFetchingInformationIndicator()

            let numTasks = (remindersToCreate.isEmpty ? 0 : 1) + (triggersToCreate.isEmpty ? 0 : 1)
            guard numTasks > 0 else {
                PresentationManager.endFetchingInformationIndicator {
                    self.dismiss(animated: true, completion: nil)
                }
                return
            }

            let completionTracker = CompletionTracker(numberOfTasks: numTasks) {
                // do nothing when an individual task completes
            } completedAllTasksCompletionHandler: {
                PresentationManager.endFetchingInformationIndicator {
                    dog.reminderManager.addReminders(reminders: createdReminders)
                    dog.triggerManager.addTriggers(dogTriggers: createdTriggers)
                    self.delegate?.didUpdateDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                    self.dismiss(animated: true, completion: nil)
                }
            } failedTaskCompletionHandler: {
                PresentationManager.endFetchingInformationIndicator {
                    self.setUpRemindersButton.isEnabled = true
                    self.maybeLaterButton.isEnabled = true
                }
            }

            if !remindersToCreate.isEmpty {
                RemindersRequest.create(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dog.dogUUID, dogReminders: remindersToCreate) { r, responseStatus, _ in
                    guard responseStatus != .failureResponse else {
                        completionTracker.failedTask()
                        return
                    }
                    createdReminders = r
                    completionTracker.completedTask()
                }
            }
            if !triggersToCreate.isEmpty {
                TriggersRequest.create(errorAlert: .automaticallyAlertOnlyForFailure, dogUUID: dog.dogUUID, dogTriggers: triggersToCreate) { t, responseStatus, _ in
                    guard responseStatus != .failureResponse else {
                        completionTracker.failedTask()
                        return
                    }
                    createdTriggers = t
                    completionTracker.completedTask()
                }
            }
        }
    }

    @objc private func didTouchUpInsideMaybeLater(_: Any) {
        setUpRemindersButton.isEnabled = false
        maybeLaterButton.isEnabled = false

        NotificationPermissionsManager.shared.requestNotificationAuthorization(shouldAdviseUserBeforeRequestingNotifications: true) {
            self.dismiss(animated: true, completion: nil)
        }
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBackground
        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        view.addSubview(introductionView)

        buttonStack = UIStackView(arrangedSubviews: [setUpRemindersButton, maybeLaterButton])
        buttonStack.axis = .vertical
        buttonStack.spacing = Constant.Constraint.Spacing.contentSectionVert
        buttonStack.translatesAutoresizingMaskIntoConstraints = false

        introductionView.contentView.addSubview(buttonStack)
    }

    override func setupConstraints() {
        super.setupConstraints()

        NSLayoutConstraint.activate([
            introductionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            introductionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            introductionView.topAnchor.constraint(equalTo: view.topAnchor),
            introductionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            buttonStack.centerXAnchor.constraint(equalTo: introductionView.contentView.centerXAnchor),
            buttonStack.centerYAnchor.constraint(equalTo: introductionView.contentView.centerYAnchor),
            buttonStack.leadingAnchor.constraint(equalTo: introductionView.contentView.leadingAnchor),
            buttonStack.trailingAnchor.constraint(equalTo: introductionView.contentView.trailingAnchor),

            setUpRemindersButton.createHeightMultiplier(Constant.Constraint.Button.regularHeightMultiplier, relativeToWidthOf: view),
            setUpRemindersButton.createMaxHeight(Constant.Constraint.Button.regularMaxHeight),

            maybeLaterButton.heightAnchor.constraint(equalTo: setUpRemindersButton.heightAnchor)
        ])
    }
}
