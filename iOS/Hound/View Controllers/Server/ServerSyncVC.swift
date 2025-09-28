//
//  ServerSyncVC.swift
//  Hound
//
//  Created by Jonathan Xakellis on 3/3/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import SnapKit
import UIKit

final class ServerSyncVC: HoundViewController, ServerFamilyIntroductionVCDelegate, ServerMissingNameVCDelegate {
    private enum ProgressSegment: CaseIterable {
        case prewarm
        case latestVersion
        case globalTypes
        case user
        case family
        case dogs
        case offlineSync
        
        var weight: Double {
            switch self {
            case .prewarm:
                return LocalConstant.prewarmWeight
            case .latestVersion, .globalTypes, .user, .family:
                return LocalConstant.generalRequestWeight
            case .dogs:
                return LocalConstant.dogRequestWeight
            case .offlineSync:
                return LocalConstant.offlineModeSyncWeight
            }
        }
        
        static var totalWeight: Double {
            return allCases.reduce(0.0) { partialResult, segment in
                return partialResult + segment.weight
            }
        }
    }
    
    private enum LocalConstant {
        static let prewarmWeight: Double = 1.0
        static let generalRequestWeight: Double = 1.0
        static let dogRequestWeight: Double = 3.0
        static let offlineModeSyncWeight: Double = 2.0
        static let offlineModeSyncTotalUnitCount: Int64 = 1
        static let singleUnitProgressTotalUnitCount: Int64 = 1
        static let prewarmFetchingLabel = "Preparing Your Experience..."
        static let waitingForActiveFetchingLabel = "Preparing Your App..."
        static let latestVersionFetchingLabel = "Fetching Latest Version..."
        static let typesFetchingLabel = "Fetching Types..."
        static let userFetchingLabel = "Fetching User..."
        static let familyFetchingLabel = "Fetching Family..."
        static let dogsLogsRemindersFetchingLabel = "Fetching Pets, Logs, and Reminders..."
        static let finalSyncFetchingLabel = "Syncing Offline Changes..."
    }
    
    // MARK: - ServerFamilyIntroductionVCDelegate
    
    func didCreateOrJoinFamily() {
        LocalConfiguration.globalDogManager = nil
    }
    
    // MARK: - ServerMissingNameVCDelegate
    
    func serverMissingNameVC(_: ServerMissingNameVC, didUpdateWith firstName: String, lastName: String) {
        UserInformation.userFirstName = firstName
        UserInformation.userLastName = lastName
        UserInformation.persistNames()
        isAwaitingNameUpdate = false
        getUser()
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
    
    private var progressBySegment: [ProgressSegment: Progress] = [:]
    private var progressObservers: [ProgressSegment: NSKeyValueObservation] = [:]
    private var isAwaitingNameUpdate: Bool = false
    private var didPresentNextViewController: Bool = false
    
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
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        repeatableSetup()
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        
        invalidateProgressObservers()
    }
    
    // MARK: - Functions
    
    private func repeatableSetup() {
        didPresentNextViewController = false
        
        // if no stored user info, then they need to sign in so don't show welcome back
        welcomeBackLabel.isHidden = (UserInformation.userFirstName == nil && UserInformation.userLastName == nil)
        welcomeBackLabel.text = "Welcome Back, \(UserInformation.userFirstName ?? UserInformation.userLastName ?? Constant.Visual.Text.unknownName)"
        
        // reset buttons incase they are needed again for another issue
        retryConnectionButton.isHidden = true
        retryLoginButton.isHidden = true
        goToLoginPageButton.isHidden = true
        fetchingRequestLabel.isHidden = true
        
        // reset progress view so repeated appearances start fresh
        resetProgressTracking()
        
        beginPrewarmIfNeeded()
    }
    
    private func beginPrewarmIfNeeded() {
        let didRequirePrewarm = HoundDatePicker.prewarmIfNeeded(behavior: .blocking, completionQueue: DispatchQueue.main) { [weak self] didPrewarm in
            guard didPrewarm, let self else { return }
            self.markSegmentComplete(.prewarm)
            self.beginRequestsWhenAppIsActive()
        }
        
        if didRequirePrewarm {
            updateFetchingLabel(LocalConstant.prewarmFetchingLabel)
        }
        else {
            markSegmentComplete(.prewarm)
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
        let progress = LatestAppVersionRequest.get(errorAlert: .automaticallyAlertOnlyForFailure) { responseStatus, _ in
            guard responseStatus != .failureResponse else {
                self.failureResponseForRequest()
                return
            }
            self.markSegmentComplete(.latestVersion)
            self.getGlobalTypes()
        }
        register(progress: progress, for: .latestVersion)
    }
    
    private func getGlobalTypes() {
        updateFetchingLabel(LocalConstant.typesFetchingLabel)
        let progress = GlobalTypesRequest.get(errorAlert: .automaticallyAlertOnlyForFailure) { responseStatus, houndError in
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
            
            self.markSegmentComplete(.globalTypes)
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
        register(progress: progress, for: .globalTypes)
    }
    
    private func getUser() {
        updateFetchingLabel(LocalConstant.userFetchingLabel)
        let progress = UserRequest.get(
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
            
            let shouldRequestMissingNameUpdate = responseStatus == .successResponse
            && UserInformation.isMissingFirstAndLastName
            && self.isAwaitingNameUpdate == false
            
            if shouldRequestMissingNameUpdate {
                self.isAwaitingNameUpdate = true
                DispatchQueue.main.async { [weak self] in
                    guard let self else { return }
                    let vc = ServerMissingNameVC()
                    vc.setup(
                        delegate: self,
                        firstName: UserInformation.userFirstName,
                        lastName: UserInformation.userLastName
                    )
                    PresentationManager.enqueueViewController(vc)
                }
                return
            }
            
            self.markSegmentComplete(.user)
            self.getFamilyInformation()
        }
        register(progress: progress, for: .user)
    }
    
    private func getFamilyInformation() {
        updateFetchingLabel(LocalConstant.familyFetchingLabel)
        let progress = FamilyRequest.get(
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
            
            self.markSegmentComplete(.family)
            self.getDogs()
        }
        register(progress: progress, for: .family)
    }
    
    private func getDogs() {
        updateFetchingLabel(LocalConstant.dogsLogsRemindersFetchingLabel)
        let dogManager = LocalConfiguration.globalDogManager ?? DogManager()
        // we want to use our own custom error message
        let progress = DogsRequest.get(
            dogManager: dogManager,
            errorAlert: .automaticallyAlertOnlyForFailure
        ) { fetchedDogManager, responseStatus, _ in
            guard responseStatus != .failureResponse else {
                self.failureResponseForRequest()
                return
            }
            
            LocalConfiguration.globalDogManager = fetchedDogManager
            
            self.markSegmentComplete(.dogs)
            self.performFinalOfflineSyncStep()
        }
        register(progress: progress, for: .dogs)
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
        
        let progress = Progress(totalUnitCount: LocalConstant.offlineModeSyncTotalUnitCount)
        register(progress: progress, for: .offlineSync)
        
        OfflineModeManager.shared.checkForSync(
            behavior: .waitForSyncCompletionOrSyncNotNeededOrConnectivityUnavailable
        ) { [weak self] _ in
            DispatchQueue.main.async {
                guard let self else { return }
                
                self.markSegmentComplete(.offlineSync)
                self.presentNextViewController()
            }
        }
    }
    
    private func presentNextViewController() {
        guard didPresentNextViewController == false else { return }
        didPresentNextViewController = true
        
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
    // MARK: - Progress Tracking
    
    private func invalidateProgressObservers() {
        progressObservers.values.forEach { observer in
            observer.invalidate()
        }
        progressObservers.removeAll()
    }
    
    private func resetProgressTracking() {
        invalidateProgressObservers()
        progressBySegment.removeAll()
        getRequestsProgressView.setProgress(0.0, animated: false)
    }
    
    private func register(progress: Progress?, for segment: ProgressSegment) {
        progressObservers[segment]?.invalidate()
        progressObservers.removeValue(forKey: segment)
        
        guard let progress else {
            progressBySegment.removeValue(forKey: segment)
            return
        }
        
        progressBySegment[segment] = progress
        progressObservers[segment] = progress.observe(\.fractionCompleted, options: [.new]) { [weak self] _, _ in
            self?.updateProgressView()
        }
        updateProgressView()
    }
    
    private func markSegmentComplete(_ segment: ProgressSegment) {
        if let progress = progressBySegment[segment] {
            progress.completedUnitCount = progress.totalUnitCount
        }
        else {
            let progress = Progress(totalUnitCount: LocalConstant.singleUnitProgressTotalUnitCount)
            progress.completedUnitCount = progress.totalUnitCount
            progressBySegment[segment] = progress
        }
        
        progressObservers[segment]?.invalidate()
        progressObservers.removeValue(forKey: segment)
        updateProgressView()
    }
    
    private func updateProgressView() {
        DispatchQueue.main.async { [weak self] in
            // Avoid retaining self while waiting to update progress view
            guard let self else { return }
            let completedWeight = ProgressSegment.allCases.reduce(0.0) { partialResult, segment in
                let fractionCompleted = self.progressBySegment[segment]?.fractionCompleted ?? 0.0
                return partialResult + (fractionCompleted * segment.weight)
            }
            
            guard ProgressSegment.totalWeight > 0 else {
                self.getRequestsProgressView.setProgress(0.0, animated: true)
                return
            }
            
            let normalizedProgress = completedWeight / ProgressSegment.totalWeight
            self.getRequestsProgressView.setProgress(Float(normalizedProgress), animated: true)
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

// MARK: - PresentationQueueExclusive

extension ServerSyncVC: PresentationQueueExclusive {}
