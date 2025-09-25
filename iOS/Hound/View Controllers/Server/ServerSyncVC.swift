//
//  ServerSyncVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/3/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class ServerSyncVC: HoundViewController, ServerFamilyIntroductionVCDelegate {
    private enum LocalConstant {
        static let progressUnit: Double = 1.0 / 10.0
        static let preSyncRequestWeightMultiplier: Double = 1.0
        static let dogRequestWeightMultiplier: Double = 4.0
        static let finalSyncWeightMultiplier: Double = 2.0
        static let offlineSyncTotalUnitCount: Int64 = 1
        static let prewarmFetchingLabel = "Preparing Your Experience..."
        static let waitingForActiveFetchingLabel = "Preparing Your App..."
        static let latestVersionFetchingLabel = "Fetching Latest Version..."
        static let typesFetchingLabel = "Fetching Types..."
        static let userFetchingLabel = "Fetching User..."
        static let familyFetchingLabel = "Fetching Family..."
        static let dogsLogsRemindersFetchingLabel = "Fetching Dogs, Logs, and Reminders..."
        static let finalSyncFetchingLabel = "Syncing Offline Changes..."
    }

    // MARK: - ServerFamilyIntroductionVCDelegate
    
    func didCreateOrJoinFamily() {
        LocalConfiguration.globalDogManager = nil
    }
    
    // MARK: - Elements
    
    private let welcomeBackLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.primaryHeaderLabel
        label.textColor = .systemBackground
        label.numberOfLines = 0
        label.textAlignment = .center
        return label
    }()
    
    private let houndPaw: HoundPawImageView = {
        let imageView = HoundPawImageView(huggingPriority: 300, compressionResistancePriority: 300)
        
        return imageView
    }()
    
    private let getRequestsProgressView: HoundProgressView = {
        let progressView = HoundProgressView()
        progressView.progressTintColor = UIColor.systemBackground
        progressView.trackTintColor = UIColor.systemGray2
        return progressView
    }()
    
    private let retryConnectionButton: HoundButton = {
        let button = HoundButton()
        button.isHidden = true
        
        button.setTitle("Retry Connection", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton

        button.applyStyle(.buttonCancel)
        
        return button
    }()
    
    private let retryLoginButton: HoundButton = {
        let button = HoundButton()
        button.isHidden = true
        
        button.setTitle("Retry Login", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton

        button.applyStyle(.buttonCancel)
        
        return button
    }()
    
    private let goToLoginPageButton: HoundButton = {
        let button = HoundButton()
        button.isHidden = true
        
        button.setTitle("Go to Login Page", for: .normal)
        button.titleLabel?.font = Constant.Visual.Font.regularButton

        button.applyStyle(.buttonCancel)
        
        return button
    }()
    
    private let fetchingRequestLabel: HoundLabel = {
        let label = HoundLabel()
        label.font = Constant.Visual.Font.emphasizedPrimaryRegularLabel
        label.textColor = .systemBackground
        label.numberOfLines = 0
        label.textAlignment = .center
        
        label.isHidden = true
        return label
    }()
    
    private lazy var buttonStack: HoundStackView = {
        let stack = HoundStackView(arrangedSubviews: [fetchingRequestLabel, retryConnectionButton, retryLoginButton, goToLoginPageButton])
        stack.axis = .vertical
        stack.spacing = Constant.Constraint.Spacing.contentTallIntraVert
        return stack
    }()
    
    @objc private func didTapRetryConnection(_: Any) {
        repeatableSetup()
    }
    
    @objc private func didTapRetryLogin(_: Any) {
        repeatableSetup()
    }
    
    @objc private func didTapGoToLoginPage(_: Any) {
        let vc = ServerLoginIntroductionVC()
        PresentationManager.enqueueViewController(vc)
    }
    
    private var areButtonsHidden: Bool {
        return retryConnectionButton.isHidden && retryLoginButton.isHidden && goToLoginPageButton.isHidden
    }

    private var serverSyncAuthFailureBehavior: RequestUtils.RequestAuthType {
        let handler = RequestUtils.RequestAuthFailureCustomHandler(perform: { [weak self] _, _ in
            guard let self else { return }
            DispatchQueue.main.async { [weak self] in
                self?.failureResponseForRequest()
            }
        })

        return .require(customFailureHandler: handler)
    }

    private func updateFetchingLabel(_ text: String) {
        DispatchQueue.main.async { [weak self] in
            // Avoid retaining the view controller while waiting for main queue
            guard let self, self.areButtonsHidden else { return }
            self.fetchingRequestLabel.isHidden = false
            self.fetchingRequestLabel.text = text
        }
    }
    
    // MARK: - Properties
    
    /// What fraction of the loading/progress bar the latest app version request is worth when completed
    private var getLatestAppVersionProgressFractionOfWhole =
        LocalConstant.progressUnit * LocalConstant.preSyncRequestWeightMultiplier
    @objc private dynamic var getLatestAppVersionProgress: Progress?
    private var getLatestAppVersionProgressObserver: NSKeyValueObservation?

    /// What fraction of the loading/progress bar the types request is worth when completed
    private var getGlobalTypesProgressFractionOfWhole =
        LocalConstant.progressUnit * LocalConstant.preSyncRequestWeightMultiplier
    @objc private dynamic var getGlobalTypesProgress: Progress?
    private var getGlobalTypesProgressObserver: NSKeyValueObservation?

    /// What fraction of the loading/progress bar the user request is worth when completed
    private var getUserProgressFractionOfWhole =
        LocalConstant.progressUnit * LocalConstant.preSyncRequestWeightMultiplier
    @objc private dynamic var getUserProgress: Progress?
    private var getUserProgressObserver: NSKeyValueObservation?

    /// What fraction of the loading/progress bar the family request is worth when completed
    private var getFamilyProgressFractionOfWhole =
        LocalConstant.progressUnit * LocalConstant.preSyncRequestWeightMultiplier
    @objc private dynamic var getFamilyProgress: Progress?
    private var getFamilyProgressObserver: NSKeyValueObservation?

    /// What fraction of the loading/progress bar the dogs request is worth when completed
    private var getDogsProgressFractionOfWhole =
        LocalConstant.progressUnit * LocalConstant.dogRequestWeightMultiplier
    @objc private dynamic var getDogsProgress: Progress?
    private var getDogsProgressObserver: NSKeyValueObservation?

    /// What fraction of the loading/progress bar the offline sync step is worth when completed
    private var offlineSyncProgressFractionOfWhole =
        LocalConstant.progressUnit * LocalConstant.finalSyncWeightMultiplier
    @objc private dynamic var offlineSyncProgress: Progress?
    private var offlineSyncProgressObserver: NSKeyValueObservation?
    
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
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        repeatableSetup()
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        
        // As soon as this view disappears, we want to halt the observers to clean up / deallocate resources.
        getLatestAppVersionProgressObserver?.invalidate()
        getLatestAppVersionProgressObserver = nil
        getGlobalTypesProgressObserver?.invalidate()
        getGlobalTypesProgressObserver = nil
        getUserProgressObserver?.invalidate()
        getUserProgressObserver = nil
        getFamilyProgressObserver?.invalidate()
        getFamilyProgressObserver = nil
        getDogsProgressObserver?.invalidate()
        getDogsProgressObserver = nil
        offlineSyncProgressObserver?.invalidate()
        offlineSyncProgressObserver = nil
    }
    
    // MARK: - Functions
    
    private func repeatableSetup() {
        // if no stored user info, then they need to sign in so don't show welcome back
        welcomeBackLabel.isHidden = (UserInformation.userFirstName == nil && UserInformation.userLastName == nil)
        welcomeBackLabel.text = "Welcome Back, \(UserInformation.userFirstName ?? UserInformation.userLastName ?? Constant.Visual.Text.unknownName)"
        
        // reset buttons incase they are needed again for another issue
        retryConnectionButton.isHidden = true
        retryLoginButton.isHidden = true
        goToLoginPageButton.isHidden = true
        fetchingRequestLabel.isHidden = true

        // reset progress view so repeated appearances start fresh
        getRequestsProgressView.setProgress(0.0, animated: false)

        getLatestAppVersionProgress = nil
        getLatestAppVersionProgressObserver = nil
        getGlobalTypesProgress = nil
        getGlobalTypesProgressObserver = nil
        getUserProgress = nil
        getUserProgressObserver = nil
        getFamilyProgress = nil
        getFamilyProgressObserver = nil
        getDogsProgress = nil
        getDogsProgressObserver = nil
        offlineSyncProgress = nil
        offlineSyncProgressObserver = nil

        beginPrewarmIfNeeded()
    }

    private func beginPrewarmIfNeeded() {
        let didRequirePrewarm = HoundDatePicker.prewarmIfNeeded(behavior: .blocking, completionQueue: DispatchQueue.main) { [weak self] didPrewarm in
            guard didPrewarm, let self else { return }
            self.beginRequestsWhenAppIsActive()
        }

        if didRequirePrewarm {
            updateFetchingLabel(LocalConstant.prewarmFetchingLabel)
        }
        else {
            beginRequestsWhenAppIsActive()
        }
    }

    private func beginRequestsWhenAppIsActive() {
        guard UIApplication.shared.applicationState == .active else {
            updateFetchingLabel(LocalConstant.waitingForActiveFetchingLabel)
            // Before fetching user or any other information, retrieve the latest app version then types from the server
            AppStateQueueManager.shared.enqueue(behavior: .requireAppActive) { [weak self] in
                guard let self else { return }

                self.getLatestAppVersion()
            }
            return
        }

        getLatestAppVersion()
    }
    
    /// If we recieved a failure response from a request, redirect the user to the login page in an attempt to recover
    private func failureResponseForRequest() {
        DispatchQueue.main.async { [weak self] in
            // UI update is delayed; capture weak to prevent retain cycle if VC is dismissed
            guard let self else { return }
            self.retryConnectionButton.isHidden = true
            self.retryLoginButton.isHidden = false
            self.goToLoginPageButton.isHidden = false
            self.fetchingRequestLabel.isHidden = true
        }
    }

    private func noResponseForRequest() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.retryConnectionButton.isHidden = false
            self.retryLoginButton.isHidden = true
            self.goToLoginPageButton.isHidden = true
            self.fetchingRequestLabel.isHidden = true
        }
    }
    
    // MARK: Get Functions
    
    private func getLatestAppVersion() {
        updateFetchingLabel(LocalConstant.latestVersionFetchingLabel)
        getLatestAppVersionProgress = LatestAppVersionRequest.get(errorAlert: .automaticallyAlertOnlyForFailure) { responseStatus, _ in
            guard responseStatus != .failureResponse else {
                self.failureResponseForRequest()
                return
            }
            self.getGlobalTypes()
        }
        
        if getLatestAppVersionProgress != nil {
            getLatestAppVersionProgressObserver = observe(\.getLatestAppVersionProgress?.fractionCompleted, options: [.new]) { _, change in
                self.didObserveProgressChange()
                
                if let optionalNewValue = change.newValue, let newValue = optionalNewValue, newValue == 1.0 {
                    self.getLatestAppVersionProgressObserver?.invalidate()
                }
            }
        }
    }
    
    private func getGlobalTypes() {
        updateFetchingLabel(LocalConstant.typesFetchingLabel)
        getGlobalTypesProgress = GlobalTypesRequest.get(errorAlert: .automaticallyAlertOnlyForFailure) { responseStatus, houndError in
            guard responseStatus != .failureResponse else {
                self.failureResponseForRequest()
                return
            }
            
            guard GlobalTypes.shared != nil else {
                // Hound NEEDS NEEDS NEEDS GlobalTypes.shared otherwise nothing can load (how do you convert type id to actual displayable info, etc...)
                if responseStatus == .noResponse {
                    houndError?.alert()
                    self.noResponseForRequest()
                }
                else {
                    self.failureResponseForRequest()
                }
                return
            }
            
            if AuthManager.hasRequiredInformationToAuth {
                self.getUser()
            }
            else {
                // we have the user sign into their apple id, then attempt to first create an account then get an account (if the creates fails) then throw an error message (if the get fails too).
                // if all succeeds, then the user information and user configuration is loaded
                let vc = ServerLoginIntroductionVC()
                PresentationManager.enqueueViewController(vc)
            }
        }
        
        if getGlobalTypesProgress != nil {
            // We can't use if let getGlobalTypesProgress = getGlobalTypesProgress here. We need to observe the actual getUserProgress (not an if let "copy" of it) variable that is defined in this class for the KeyValueObservation to work.
            getGlobalTypesProgressObserver = observe(\.getGlobalTypesProgress?.fractionCompleted, options: [.new]) { _, change in
                self.didObserveProgressChange()
                
                // If the get request progress is complete (indicated by the fractionCompleted being 1.0), then we can invalidate the observer as it is no longer needed
                if let optionalNewValue = change.newValue, let newValue = optionalNewValue, newValue == 1.0 {
                    self.getGlobalTypesProgressObserver?.invalidate()
                }
            }
        }
    }
    
    private func getUser() {
        updateFetchingLabel(LocalConstant.userFetchingLabel)
        getUserProgress = UserRequest.get(
            errorAlert: .automaticallyAlertOnlyForFailure,
            authBehavior: serverSyncAuthFailureBehavior
        ) { responseStatus, houndError in
            guard responseStatus != .failureResponse else {
                self.failureResponseForRequest()
                return
            }
            
            if responseStatus == .noResponse, LocalConfiguration.previousDogManagerSynchronization == nil {
                // This is a special case. If previousDogManagerSynchronization is nil, the user's local data was cleared. This, in conjunction with no response, would mean we would open the app up to a blank screen. This would terrify the user that their data is lost. Therefore, force them to wait for a connection
                houndError?.alert()
                self.noResponseForRequest()
                return
            }
            
            guard UserInformation.hasRequiredInformation else {
                // If the user just has no internet, then show a button that lets them try again
                if responseStatus == .noResponse {
                    houndError?.alert()
                    self.noResponseForRequest()
                }
                // If the suer has internet and still no userId, they need to login
                else {
                    self.failureResponseForRequest()
                }
                return
            }
            
            self.getFamilyInformation()
        }
        
        if getUserProgress != nil {
            // We can't use if let getUserProgress = getUserProgress here. We need to observe the actual getUserProgress (not an if let "copy" of it) variable that is defined in this class for the KeyValueObservation to work.
            getUserProgressObserver = observe(\.getUserProgress?.fractionCompleted, options: [.new]) { _, change in
                self.didObserveProgressChange()
                
                // If the get request progress is complete (indicated by the fractionCompleted being 1.0), then we can invalidate the observer as it is no longer needed
                if let optionalNewValue = change.newValue, let newValue = optionalNewValue, newValue == 1.0 {
                    self.getUserProgressObserver?.invalidate()
                }
            }
        }
    }
    
    private func getFamilyInformation() {
        updateFetchingLabel(LocalConstant.familyFetchingLabel)
        getFamilyProgress = FamilyRequest.get(
            errorAlert: .automaticallyAlertForNone,
        ) { responseStatus, houndError in
            guard responseStatus != .failureResponse else {
                if houndError?.code == Constant.Error.APIPermissionResponse.noFamily.error(requestId: -1).code {
                    let vc = ServerFamilyIntroductionVC()
                    vc.setup(delegate: self)
                    PresentationManager.enqueueViewController(vc)
                }
                else {
                    houndError?.alert()
                    self.failureResponseForRequest()
                }
                return
            }
            
            guard FamilyInformation.hasRequiredInformation else {
                if responseStatus == .noResponse {
                    houndError?.alert()
                    self.noResponseForRequest()
                }
                else {
                    self.failureResponseForRequest()
                }
                return
            }
            
            self.getDogs()
        }
        
        if getFamilyProgress != nil {
            // We can't use if let getFamilyProgress = getFamilyProgress here. We need to observe the actual getFamilyProgress (not an if let "copy" of it) variable that is defined in this class for the KeyValueObservation to work.
            getFamilyProgressObserver = observe(\.getFamilyProgress?.fractionCompleted, options: [.new]) { _, change in
                self.didObserveProgressChange()
                
                // If the get request progress is complete (indicated by the fractionCompleted being 1.0), then we can invalidate the observer as it is no longer needed
                if let optionalNewValue = change.newValue, let newValue = optionalNewValue, newValue == 1.0 {
                    self.getFamilyProgressObserver?.invalidate()
                }
            }
        }
    }
    
    private func getDogs() {
        updateFetchingLabel(LocalConstant.dogsLogsRemindersFetchingLabel)
        let dogManager = LocalConfiguration.globalDogManager ?? DogManager()
        // we want to use our own custom error message
        getDogsProgress = DogsRequest.get(
            dogManager: dogManager,
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { fetchedDogManager, responseStatus, _ in
            guard responseStatus != .failureResponse else {
                self.failureResponseForRequest()
                return
            }
            
            LocalConfiguration.globalDogManager = fetchedDogManager

            self.performFinalOfflineSyncStep()
        }

        if getDogsProgress != nil {
            // We can't use if let getDogsProgress = getDogsProgress here. We need to observe the actual getDogsProgress (not an if let "copy" of it) variable that is defined in this class for the KeyValueObservation to work.
            getDogsProgressObserver = observe(\.getDogsProgress?.fractionCompleted, options: [.new]) { _, change in
                self.didObserveProgressChange()

                // If the get request progress is complete (indicated by the fractionCompleted being 1.0), then we can invalidate the observer as it is no longer needed
                if let optionalNewValue = change.newValue, let newValue = optionalNewValue, newValue == 1.0 {
                    self.getDogsProgressObserver?.invalidate()
                }
            }
        }
    }

    // MARK: - Final Sync

    private func performFinalOfflineSyncStep() {
        guard Thread.isMainThread else {
            DispatchQueue.main.async { [weak self] in
                self?.performFinalOfflineSyncStep()
            }
            return
        }

        let shouldDisplayFinalSyncLabel =
            OfflineModeManager.shared.hasActiveOrPendingSync ||
            ConnectivityManager.shared.connectivityStatus != .connected

        if shouldDisplayFinalSyncLabel {
            updateFetchingLabel(LocalConstant.finalSyncFetchingLabel)
        }

        offlineSyncProgressObserver?.invalidate()
        offlineSyncProgressObserver = nil
        offlineSyncProgress = Progress(totalUnitCount: LocalConstant.offlineSyncTotalUnitCount)

        if offlineSyncProgress != nil {
            offlineSyncProgressObserver = observe(\.offlineSyncProgress?.fractionCompleted, options: [.new]) { _, change in
                self.didObserveProgressChange()

                if let optionalNewValue = change.newValue,
                   let newValue = optionalNewValue,
                   newValue == 1.0 {
                    self.offlineSyncProgressObserver?.invalidate()
                }
            }
        }

        didObserveProgressChange()

        OfflineModeManager.shared.checkForSync(
            behavior: .waitForSyncCompletionOrSyncNotNeededOrConnectivityUnavailable
        ) { [weak self] _ in
            DispatchQueue.main.async {
                guard let self else { return }

                self.offlineSyncProgress?.completedUnitCount = LocalConstant.offlineSyncTotalUnitCount
                self.didObserveProgressChange()
                self.offlineSyncProgressObserver?.invalidate()
                self.offlineSyncProgressObserver = nil
                self.presentNextViewController()
            }
        }
    }

    private func presentNextViewController() {
        // hasn't shown configuration to create/update dog
        if LocalConfiguration.localHasCompletedHoundIntroductionViewController == false {
            // Created family, no dogs present
            // OR joined family, no dogs present
            // OR joined family, dogs already present
            let vc = HoundIntroductionVC()
            PresentationManager.enqueueViewController(vc)
        }
        // has shown configuration before
        else {
            let vc = MainTabBarController()
            PresentationManager.enqueueViewController(vc)
        }
    }
    
    // The .fractionCompleted variable on one of the progress objects was updated. Therefore, we must update our loading bar
    private func didObserveProgressChange() {
        DispatchQueue.main.async { [weak self] in
            // Avoid retaining self while waiting to update progress view
            guard let self else { return }
            let latestVersionProgress = (self.getLatestAppVersionProgress?.fractionCompleted ?? 0.0) * self.getLatestAppVersionProgressFractionOfWhole

            let globalTypesProgress = (self.getGlobalTypesProgress?.fractionCompleted ?? 0.0) * self.getGlobalTypesProgressFractionOfWhole

            let userProgress = (self.getUserProgress?.fractionCompleted ?? 0.0) * self.getUserProgressFractionOfWhole

            let familyProgress =
            (self.getFamilyProgress?.fractionCompleted ?? 0.0) * self.getFamilyProgressFractionOfWhole

            let dogsProgress =
            (self.getDogsProgress?.fractionCompleted ?? 0.0) * self.getDogsProgressFractionOfWhole

            let offlineSyncProgress =
            (self.offlineSyncProgress?.fractionCompleted ?? 0.0) * self.offlineSyncProgressFractionOfWhole

            self.getRequestsProgressView.setProgress(Float(latestVersionProgress + globalTypesProgress + userProgress + familyProgress + dogsProgress + offlineSyncProgress), animated: true)
        }
    }
    
    // MARK: - Setup Elements
    
    override func setupGeneratedViews() {
        view.backgroundColor = UIColor.systemBlue
        
        super.setupGeneratedViews()
    }
    
    override func addSubViews() {
        super.addSubViews()
        view.addSubview(welcomeBackLabel)
        view.addSubview(houndPaw)
        view.addSubview(getRequestsProgressView)
        view.addSubview(buttonStack)
        retryConnectionButton.addTarget(self, action: #selector(didTapRetryConnection), for: .touchUpInside)
        retryLoginButton.addTarget(self, action: #selector(didTapRetryLogin), for: .touchUpInside)
        goToLoginPageButton.addTarget(self, action: #selector(didTapGoToLoginPage), for: .touchUpInside)
    }
    
    override func setupConstraints() {
        super.setupConstraints()
        
        welcomeBackLabel.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide).offset(Constant.Constraint.Spacing.absoluteVertInset)
            make.bottom.equalTo(houndPaw.snp.top).offset(-Constant.Constraint.Spacing.contentIntraVert)
            make.horizontalEdges.equalTo(view).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }
        
        houndPaw.snp.makeConstraints { make in
            make.centerX.equalTo(view.safeAreaLayoutGuide.snp.centerX)
            make.centerY.equalTo(view.snp.centerY)
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.megaHeightMultiplier).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.megaMaxHeight)
            make.width.equalTo(houndPaw.snp.height)
        }
        
        getRequestsProgressView.snp.makeConstraints { make in
            make.top.equalTo(houndPaw.snp.bottom).offset(Constant.Constraint.Spacing.contentTallIntraVert)
            make.horizontalEdges.equalTo(view.safeAreaLayoutGuide).inset(Constant.Constraint.Spacing.absoluteHoriInset)
            make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.regularHeightMultiplier * 0.1).priority(.high)
            make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight * 0.1)
        }
        
        buttonStack.snp.makeConstraints { make in
            make.top.equalTo(getRequestsProgressView.snp.bottom).offset(Constant.Constraint.Spacing.contentSectionVert)
            make.horizontalEdges.equalTo(view.safeAreaLayoutGuide).inset(Constant.Constraint.Spacing.absoluteHoriInset)
        }
        
        [retryConnectionButton, retryLoginButton, goToLoginPageButton].forEach { button in
            button.snp.makeConstraints { make in
                make.height.equalTo(view.snp.width).multipliedBy(Constant.Constraint.Button.regularHeightMultiplier).priority(.high)
                make.height.lessThanOrEqualTo(Constant.Constraint.Button.regularMaxHeight)
            }
        }
    }
}
