//
//  HoundTableViewController.swift
//  Hound
//
//  Created by Jonathan Xakellis on 11/21/23.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

class HoundTableViewController: UITableViewController, HoundUIProtocol, HoundUIKitProtocol {
    // MARK: - HoundUIProtocol

    var properties: JSONRequestBody = [:]

    // MARK: - HoundUIProtocol

    private var didSetupGeneratedViews = false
    func setupGeneratedViews() {
        guard !didSetupGeneratedViews else {
            HoundLogger.UI.controllers.warning("SomeHoundView.setupGeneratedViews: Attempting to re-invoke setupGeneratedViews for \(String(describing: type(of: self)))")
            return
        }
        didSetupGeneratedViews = true

        addSubViews()
        setupConstraints()
    }

    private var didAddSubViews = false
    func addSubViews() {
        guard !didAddSubViews else {
            HoundLogger.UI.controllers.warning("SomeHoundView.addSubViews: Attempting to re-invoke addSubViews for \(String(describing: type(of: self)))")
            return
        }
        didAddSubViews = true
    }

    private var didSetupConstraints = false
    func setupConstraints() {
        guard !didSetupConstraints else {
            HoundLogger.UI.controllers.warning("SomeHoundView.setupConstraints: Attempting to re-invoke setupConstraints for \(String(describing: type(of: self)))")
            return
        }
        didSetupConstraints = true
    }

    // MARK: - Properties

    /// If true, upon viewIsAppearing and viewDidDisappear, the viewController will add or remove itself from the presentation manager's global presenter stack
    var eligibleForGlobalPresenter: Bool = false {
        didSet {
            if eligibleForGlobalPresenter == false {
                PresentationManager.removeGlobalPresenterFromStack(self)
            }
        }
    }

    var referenceContentOffsetY: CGFloat?

    private var timeZoneObserver: NSObjectProtocol?

    // MARK: - Main

    override func loadView() {
        super.loadView()
        applyDefaultSetup()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        timeZoneObserver = NotificationCenter.default.addObserver(
            forName: .didUpdateUserTimeZone,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.didUpdateUserTimeZone()
        }
    }
    
    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)
        if eligibleForGlobalPresenter {
            PresentationManager.addGlobalPresenterToStack(self)
        }

        if referenceContentOffsetY == nil {
            referenceContentOffsetY = tableView.contentOffset.y
        }
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        // Only remove from the global presenter stack when this view controller
        // is actually being dismissed or moved away. Presenting another view
        // controller triggers `viewDidDisappear` on the presenter even though
        // it remains part of the hierarchy
        if eligibleForGlobalPresenter, isBeingDismissed || isMovingFromParent {
            PresentationManager.removeGlobalPresenterFromStack(self)
        }
    }
    
    deinit {
        if let timeZoneObserver {
            NotificationCenter.default.removeObserver(timeZoneObserver)
        }
    }

    // MARK: - Functions

    private func applyDefaultSetup() {
        tableView.contentMode = .scaleToFill
        tableView.showsHorizontalScrollIndicator = false
        tableView.showsVerticalScrollIndicator = false
        tableView.separatorStyle = .none
        tableView.translatesAutoresizingMaskIntoConstraints = false

        setupGeneratedViews()
    }

    func didUpdateUserTimeZone() {}
}
