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
        view.pageHeaderLabel.text = "Recommended Setup"
        view.pageDescriptionLabel.text = "We'll add recommended reminders and automations so your pet starts off strong. Want to use them?"
        return view
    }()

    private lazy var setUpRemindersButton: HoundButton = {
        let button = HoundButton(huggingPriority: 270, compressionResistancePriority: 270)

        button.setTitle("Use Recommended Setup", for: .normal)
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

    @available(*, unavailable, message: "Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
    required init?(coder _: NSCoder) {
        fatalError("Storyboard or XIB initialization is unsupported. Instantiate programmatically.")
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
            let recommendedPlans: [(dog: Dog, reminders: [Reminder], triggers: [Trigger])] = self.dogManager.dogs.map { dog in
                (dog: dog, reminders: Reminder.Default.reminders, triggers: Trigger.Default.triggers)
            }

            guard recommendedPlans.isEmpty == false else {
                self.dismiss(animated: true, completion: nil)
                return
            }

            var createdRemindersByDog: [UUID: [Reminder]] = [:]
            var createdTriggersByDog: [UUID: [Trigger]] = [:]
            PresentationManager.beginFetchingInformationIndicator()

            let numTasks = recommendedPlans.reduce(into: 0) { total, plan in
                if plan.reminders.isEmpty == false {
                    total += 1
                }
                if plan.triggers.isEmpty == false {
                    total += 1
                }
            }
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
                    for plan in recommendedPlans {
                        if let reminders = createdRemindersByDog[plan.dog.dogUUID] {
                            plan.dog.reminderManager.addReminders(reminders: reminders)
                        }
                        if let triggers = createdTriggersByDog[plan.dog.dogUUID] {
                            plan.dog.triggerManager.addTriggers(dogTriggers: triggers)
                        }
                    }
                    self.delegate?.didUpdateDogManager(sender: Sender(source: self, lastLocation: self), dogManager: self.dogManager)
                    self.dismiss(animated: true, completion: nil)
                }
            } failedTaskCompletionHandler: {
                PresentationManager.endFetchingInformationIndicator {
                    self.setUpRemindersButton.isEnabled = true
                    self.maybeLaterButton.isEnabled = true
                }
            }

            recommendedPlans.forEach { plan in
                if plan.reminders.isEmpty == false {
                    RemindersRequest.create(
                        dogUUID: plan.dog.dogUUID,
                        dogReminders: plan.reminders,
                        errorAlert: .automaticallyAlertOnlyForFailure
                    ) { reminders, responseStatus, _ in
                        guard responseStatus != .failureResponse else {
                            completionTracker.failedTask()
                            return
                        }
                        createdRemindersByDog[plan.dog.dogUUID] = reminders
                        completionTracker.completedTask()
                    }
                }
                if plan.triggers.isEmpty == false {
                    TriggersRequest.create(
                        dogUUID: plan.dog.dogUUID,
                        dogTriggers: plan.triggers,
                        errorAlert: .automaticallyAlertOnlyForFailure
                    ) { triggers, responseStatus, _ in
                        guard responseStatus != .failureResponse else {
                            completionTracker.failedTask()
                            return
                        }
                        createdTriggersByDog[plan.dog.dogUUID] = triggers
                        completionTracker.completedTask()
                    }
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

// MARK: - PresentationQueueExclusive

extension RemindersIntroductionVC: PresentationQueueExclusive {}
