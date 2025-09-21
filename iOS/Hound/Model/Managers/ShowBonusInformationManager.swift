//
//  ShowBonusInformationManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 2/10/21.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import CallKit
import StoreKit
import UIKit

final class ShowBonusInformationManager: HoundManagerProtocol {

    // MARK: - HoundManagerProtocol

    func initialize() {
        guard didInitialize == false else {
            HoundLogger.general.warning("\(String(describing: type(of: self))).initialize: Attempting to re-invoke initialize")
            return
        }

        didInitialize = true
        showOutdatedAppVersionBannerIfNeeded()
        showReleaseNotesBannerIfNeeded()
    }

    static let shared = ShowBonusInformationManager()

    private var didInitialize = false

    private init() {}

    private let dayDurationInSeconds: Double = 24.0 * 60.0 * 60.0
    private let increasingDaysBetweenSurveyAppExperience = 3.0 + 0.2
    private let maximumDaysBetweenSurveyAppExperience: Double = 40.0 + 0.2

    private static func showOutdatedAppVersionBannerIfNeeded() {
        shared.showOutdatedAppVersionBannerIfNeeded()
    }

    private static func showReleaseNotesBannerIfNeeded() {
        shared.showReleaseNotesBannerIfNeeded()
    }

    static func requestSurveyAppExperienceIfNeeded() {
        shared.requestSurveyAppExperienceIfNeeded()
    }

    private func showOutdatedAppVersionBannerIfNeeded() {
        guard let latestString = LocalConfiguration.latestAppVersion else { return }
        let latest = AppVersion(from: latestString)
        let oldestCompatibleString = LocalConfiguration.oldestCompatibleAppVersionWithAPI
        guard latest > AppVersion.current else { return }
        // Ensure we only show the banner once for a given version
        guard LocalConfiguration.localAppVersionsWithOutdatedAppVersionBannerShown.contains(latest) == false else { return }
        PresentationManager.enqueueBanner(
            title: Constant.Visual.BannerText.outdatedAppVersionTitle,
            subtitle: Constant.Visual.BannerText.outdatedAppVersionSubtitle(
                latestAppVersion: latestString,
                oldestCompatibleAppVersionWithAPI: oldestCompatibleString
            ),
            style: .info
        ) {
            guard let url = URL(string: "https://apps.apple.com/app/hound-family-dog-organizer/id1564604025") else { return }
            UIApplication.shared.open(url)
        }
        // Track that the banner was shown for this version
        LocalConfiguration.localAppVersionsWithOutdatedAppVersionBannerShown.append(latest)
    }

    private func showReleaseNotesBannerIfNeeded() {
        guard AppVersion.allCases.contains(AppVersion.current) else { return }
        if let previous = AppVersion.previousAppVersion {
            guard AppVersion.current > previous else {
                return
            }
        }
        else {
            // dont show for fresh installs
            return
        }

        // make sure we haven't shown the release notes for this version before
        guard LocalConfiguration.localAppVersionsWithReleaseNotesShown.contains(AppVersion.current) == false else { return }

        PresentationManager.enqueueBanner(
            title: Constant.Visual.BannerText.houndUpdatedTitle,
            subtitle: Constant.Visual.BannerText.houndUpdatedSubtitle(
                appVersion: AppVersion.current.rawValue
            ),
            style: .info
        ) {
            let releaseNotesVC = ReleaseNotesVC()
            releaseNotesVC.setup(version: AppVersion.current)
            PresentationManager.enqueueViewController(releaseNotesVC)
        }

        // we successfully showed the banner, so store the version we showed it for
        LocalConfiguration.localAppVersionsWithReleaseNotesShown.append(AppVersion.current)
    }

    private func requestSurveyAppExperienceIfNeeded() {
        // This is the duration, in seconds, that Hound should wait before repeating showing the user the pop up to review the app. Currently, we wait 6 months before asking a user for a survey again
        let durationToWaitBeforeRepeatingSurvey = 180.0 * dayDurationInSeconds

        guard let lastDateSurveyAppExperienceRequested = LocalConfiguration.localPreviousDatesUserSurveyFeedbackAppExperienceRequested.last else {
            LocalConfiguration.localPreviousDatesUserSurveyFeedbackAppExperienceRequested.append(Date())
            return
        }

        if let lastDateUserSurveyFeedbackAppExperienceSubmitted = LocalConfiguration.localPreviousDatesUserSurveyFeedbackAppExperienceSubmitted.last {
            if lastDateUserSurveyFeedbackAppExperienceSubmitted.distance(to: Date()) < durationToWaitBeforeRepeatingSurvey {
                return
            }
        }

        // Check if we WANT to show the user a pop-up to share Hound.
        let isDueForSurveyAppExperienceRequest: Bool = {
            // count == 1: Been asked zero times before (first Date() is a placeholder). We ask 5.2 days after the initial install.
            // count == 2: asked one time; 10.4 days since last ask
            // count == 3: asked two times; 15.6 days since last ask
            // count == 4: asked three times; 20.8 days since last ask

            let numberOfDaysToWaitForNextSurveyAppExperience: Double = min(
                Double(LocalConfiguration.localPreviousDatesUserSurveyFeedbackAppExperienceRequested.count) * increasingDaysBetweenSurveyAppExperience,
                maximumDaysBetweenSurveyAppExperience
            )

            let timeWaitedSinceLastAsk = lastDateSurveyAppExperienceRequested.distance(to: Date())
            let timeNeededToWaitForNextAsk = numberOfDaysToWaitForNextSurveyAppExperience * dayDurationInSeconds

            return timeWaitedSinceLastAsk > timeNeededToWaitForNextAsk
        }()

        guard isDueForSurveyAppExperienceRequest == true else { return }

        // Fire a moment later so in-flight UI completes (push/pop, sheet dismiss, etc.)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            // Optional: only attempt if we have a presenter available
            guard PresentationManager.globalPresenter != nil else { return }

            // Don't double-present: skip if currently shown or already queued
            guard !(PresentationManager.currentPresentedViewController is SurveyAppExperienceVC),
                  PresentationManager.isViewControllerEnqueued(SurveyAppExperienceVC.self) == false
            else { return }

            PresentationManager.enqueueViewController(SurveyAppExperienceVC())
        }
    }
}
