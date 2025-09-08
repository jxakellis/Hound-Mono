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

enum ShowBonusInformationManager {
    /// Displays a banner informing the user that a newer app version is available.
    static func showOutdatedAppVersionBannerIfNeeded() {
        guard let latestString = LocalConfiguration.latestAppVersion else { return }
        let latest = AppVersion(from: latestString)
        guard latest > AppVersion.current else { return }
        // Ensure we only show the banner once for a given version
        guard LocalConfiguration.localAppVersionsWithOutdatedAppVersionBannerShown.contains(latest) == false else { return }
        PresentationManager.enqueueBanner(
            title: Constant.Visual.BannerText.outdatedAppVersionTitle,
            subtitle: Constant.Visual.BannerText.outdatedAppVersionSubtitle,
            style: .info
        ) {
            guard let url = URL(string: "https://apps.apple.com/app/hound-family-dog-organizer/id1564604025") else { return }
            UIApplication.shared.open(url)
        }
        // Track that the banner was shown for this version
        LocalConfiguration.localAppVersionsWithOutdatedAppVersionBannerShown.append(latest)
    }

    /// Displays release notes about a new version to the user if they have that setting enabled and the app was updated to that new version
    static func showReleaseNotesBannerIfNeeded() {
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

        PresentationManager.enqueueBanner(title: Constant.Visual.BannerText.houndUpdatedTitle, subtitle: Constant.Visual.BannerText.houndUpdatedSubtitle, style: .info) {
            let releaseNotesVC = ReleaseNotesVC()
            releaseNotesVC.setup(version: AppVersion.current)
            PresentationManager.enqueueViewController(releaseNotesVC)
        }

        // we successfully showed the banner, so store the version we showed it for
        LocalConfiguration.localAppVersionsWithReleaseNotesShown.append(AppVersion.current)
    }

    /// This is the number of seconds in a day
    private static let dayDurationInSeconds: Double = 24.0 * 60.0 * 60.0

    /// We want to user to review Hound every increasingDaysBetween * numberOfTimesAskedToAppReviewReview days. Additionally, we offset this value by 0.2 day (4.8 hour) to ask during different times of day.
    private static let increasingDaysBetweenAppStoreReview: Double = 5.0 + 0.2
    /// We can only ask a user three time a year to review Hound, therefore, cap the interval to a value slightly over year / 3.
    private static let maximumDaysBetweenAppStoreReview: Double = 122.0 + 0.2

    /// We want to user to share Hound every increasingDaysBetween * numberOfTimesAskedToSurveyAppExperience days. Additionally, we offset this value by 0.2 day (4.8 hour) to ask during different times of day.
    private static let increasingDaysBetweenSurveyAppExperience = 3.0 + 0.2
    /// We begin by asking the user to review Hound with at a minimum frequency. This interval progressively grows, but we don't want the interval to grow too large where we ask too infrequently. This variable caps the interval to ensure a certain frequency.
    private static let maximumDaysBetweenSurveyAppExperience: Double = 40.0 + 0.2

    /// Displays a view controller that asks for user's rating of hound
    static func requestSurveyAppExperienceIfNeeded() {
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
