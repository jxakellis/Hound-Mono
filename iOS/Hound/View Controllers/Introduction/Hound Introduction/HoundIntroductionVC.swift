//
//  HoundIntroductionVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 4/26/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class HoundIntroductionVC: HoundViewController,
    UIScrollViewDelegate,
    HoundIntroductionDogNameViewDelegate,
    HoundIntroductionDogIconViewDelegate {
    // MARK: - Elements

    private let scrollView: HoundScrollView = {
        let scrollView = HoundScrollView()
        scrollView.isPagingEnabled = true
        scrollView.isScrollEnabled = false
        return scrollView
    }()

    private let dogNamePage: HoundIntroductionDogNameView = {
        let page = HoundIntroductionDogNameView(frame: .zero)
        return page
    }()

    private let dogIconPage: HoundIntroductionDogIconView = {
        let page = HoundIntroductionDogIconView(frame: .zero)
        return page
    }()

    // MARK: - Properties

    private var didSetupCustomSubviews: Bool = false
    private var pages: [HoundView] { [dogNamePage, dogIconPage] }
    private var currentPageIndex: Int = 0

    private enum PageDirection {
        case next
        case previous
    }

    /// The dogName that was entered by the user on dogNamePage. nil if the family already had a dog and the user wasn't allowed to input a dogName
    private var dogNameInput: String?
    /// The dogIcon that was entered by the user on dogIconPage. nil if user didn't input a dogIcon
    private var dogIconInput: UIImage?

    // MARK: Dog Manager

    private var dogManager: DogManager = LocalConfiguration.globalDogManager ?? DogManager()

    func setDogManager(sender _: Sender, dogManager: DogManager) {
        self.dogManager = dogManager
    }

    // MARK: - HoundIntroductionDogNameViewDelegate

    func willContinue(dogName: String?) {
        // Store the entered dog name
        dogNameInput = dogName

        // Configure the dogIconPage for the next step
        let defaultName = dogManager.dogs.first?.dogName ?? Dog.Default.name
        let nameToUse = dogName ?? defaultName
        dogIconPage.setup(delegate: self, dogName: nameToUse)

        // Advance the scroll view to the next page
        goToPage(pageDirection: .next, animated: true)
    }

    // MARK: - HoundIntroductionDogIconViewDelegate

    func willFinish(dogIcon: UIImage?) {
        dogIconInput = dogIcon

        // If the family already has at least one dog, simply update its icon
        if let existingDog = dogManager.dogs.first {
            existingDog.dogIcon = dogIconInput

            // Persist the new dog icon locally
            if let icon = existingDog.dogIcon {
                DogIconManager.shared.addIcon(dogUUID: existingDog.dogUUID, dogIcon: icon)
            }

            // Manually present MainTabBarController
            let mainTabBarController = MainTabBarController()
            mainTabBarController.setDogManager(sender: Sender(source: self, lastLocation: self),
                                               dogManager: dogManager)
            PresentationManager.enqueueViewController(mainTabBarController)
        }
        else {
            let dogToCreate = Dog()
            dogToCreate.changeDogName(dogName: dogNameInput ?? Dog.Default.name)
            dogToCreate.dogIcon = dogIconInput

            PresentationManager.beginFetchingInformationIndicator()
            DogsRequest.create(
                dog: dogToCreate,
                errorAlert: .automaticallyAlertOnlyForFailure
            ) { createdDog, responseStatus, _ in
                PresentationManager.endFetchingInformationIndicator {
                    guard responseStatus != .failureResponse else {
                        return
                    }

                    if let createdDog {
                        self.dogManager.addDog(dog: createdDog)
                    }

                    // Manually present MainTabBarController
                    let mainTabBarController = MainTabBarController()
                    mainTabBarController.setDogManager(sender: Sender(source: self, lastLocation: self),
                                                       dogManager: self.dogManager)
                    PresentationManager.enqueueViewController(mainTabBarController)
                }
            }
        }
    }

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

        scrollView.delegate = self
    }

    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)

        guard didSetupCustomSubviews == false else { return }

        didSetupCustomSubviews = true

        dogNamePage.setup(delegate: self, dogManager: dogManager)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // Mark the introduction as completed locally
        LocalConfiguration.localHasCompletedHoundIntroductionViewController = true
    }

    // MARK: - Functions

    private func goToPage(pageDirection: PageDirection, animated: Bool) {
        let delta = (pageDirection == .next ? 1 : -1)
        let targetIndex = min(max(currentPageIndex + delta, 0), pages.count - 1)
        currentPageIndex = targetIndex

        let offset = CGPoint(
            x: scrollView.frame.width * CGFloat(targetIndex),
            y: 0
        )
        scrollView.isScrollEnabled = true
        scrollView.setContentOffset(offset, animated: animated)
        scrollView.isScrollEnabled = false
    }

    // MARK: - Setup Elements

    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBackground

        super.setupGeneratedViews()
    }

    override func addSubViews() {
        super.addSubViews()
        view.addSubview(scrollView)
        pages.forEach { scrollView.addSubview($0) }
    }

    override func setupConstraints() {
        super.setupConstraints()

        scrollView.snp.makeConstraints { make in
            make.edges.equalTo(view.snp.edges)
        }

        dogNamePage.snp.makeConstraints { make in
            make.top.equalTo(scrollView.contentLayoutGuide.snp.top)
            make.bottom.equalTo(scrollView.contentLayoutGuide.snp.bottom)
            make.leading.equalTo(scrollView.contentLayoutGuide.snp.leading)
            make.width.equalTo(scrollView.frameLayoutGuide.snp.width)
            make.height.equalTo(scrollView.frameLayoutGuide.snp.height)
        }

        dogIconPage.snp.makeConstraints { make in
            make.top.equalTo(scrollView.contentLayoutGuide.snp.top)
            make.bottom.equalTo(scrollView.contentLayoutGuide.snp.bottom)
            make.leading.equalTo(dogNamePage.snp.trailing)
            make.width.equalTo(scrollView.frameLayoutGuide.snp.width)
            make.height.equalTo(scrollView.frameLayoutGuide.snp.height)
            make.trailing.equalTo(scrollView.contentLayoutGuide.snp.trailing)
        }
    }
}

// MARK: - PresentationQueueExclusive

extension HoundIntroductionVC: PresentationQueueExclusive {}
