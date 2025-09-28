//
//  ExportActivityViewManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/12/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import UIKit

final class ExportActivityViewManager: HoundManagerProtocol {

    // MARK: - HoundManagerProtocol

    func initialize() {
        guard didInitialize == false else {
            HoundLogger.Features.engagement.warning("\(String(describing: type(of: self))).initialize: Attempting to re-invoke initialize")
            return
        }

        didInitialize = true
    }

    static let shared = ExportActivityViewManager()

    private var didInitialize = false

    private init() {}

    static func shareFamilyCode(familyCode: String) {
        shared.shareFamilyCode(familyCode: familyCode)
    }

    static func shareLog(dogNames: [String], log: Log) {
        shared.shareLog(dogNames: dogNames, log: log)
    }

    static func exportLogs(dogUUIDLogTuples: [(UUID, Log)]) {
        shared.exportLogs(dogUUIDLogTuples: dogUUIDLogTuples)
    }

    private func shareFamilyCode(familyCode: String) {
        guard let globalPresenter = PresentationManager.globalPresenter else {
            Constant.Error.ExportError.shareFamilyCode.error().alert()
            return
        }

        // Check that the family has space for at least one new member, otherwise block them from sharing the family.
        guard FamilyInformation.familyMembers.count < FamilyInformation.familyActiveSubscription.numberOfFamilyMembers else {
            if UserInformation.isUserFamilyHead {
                SettingsSubscriptionVC.fetchProductsThenGetViewController { vc in
                    guard let vc else {
                        // Error message automatically handled
                        return
                    }

                    PresentationManager.enqueueViewController(vc)
                }
            }
            else {
                let vc = FamilyFullViewController()
                PresentationManager.enqueueViewController(vc)
            }
            return
        }

        let shareHoundText = "Connect our family with Hound and streamlines our pet care routine!\n\nJoin my family with this code:\n\n \(familyCode)\n\nhttps://apps.apple.com/app/hound-family-pet-care/id1564604025"

        exportToActivityViewController(objectToShare: [shareHoundText], globalPresenter: globalPresenter)
    }

    private func shareLog(dogNames: [String], log: Log) {
        guard let globalPresenter = PresentationManager.globalPresenter else {
            Constant.Error.ExportError.exportLogs.error().alert()
            return
        }

        let action = log.logActionType.convertToReadableName(customActionName: log.logCustomActionName)

        let startDate = log.logStartDate
        let dateText: String = {
            if Calendar.user.isDateInToday(startDate) {
                return "Today"
            }
            else if Calendar.user.isDateInYesterday(startDate) {
                return "Yesterday"
            }
            else if Calendar.user.isDateInTomorrow(startDate) {
                return "Tomorrow"
            }
            else {
                let currentYear = Calendar.user.component(.year, from: Date())
                let startYear = Calendar.user.component(.year, from: startDate)
                let template = startYear == currentYear ? "EEEEMMMMd" : "EEEEMMMMdyyyy"
                return startDate.houndFormatted(.template(template), displayTimeZone: UserConfiguration.timeZone)
            }
        }()
        
        var message = "\(dogNames.joined(separator: ", ")): \(action)"
        
        let timeText = startDate.houndFormatted(.formatStyle(date: .omitted, time: .shortened), displayTimeZone: UserConfiguration.timeZone)
        message.append(" @ \(dateText) at \(timeText)")

        if let duration = log.readableDuration, duration.isEmpty == false {
            message.append(" for \(duration)")
        }

        let unit: String = {
            guard let typeId = log.logUnitTypeId, let number = log.logNumberOfLogUnits else {
                return ""
            }
            return LogUnitType.find(logUnitTypeId: typeId)
                .pluralReadableValueWithNumUnits(logNumberOfLogUnits: number) ?? ""
        }()
        if unit.isEmpty == false {
            message.append("\n\n\(unit)")
        }

        if log.readableAttributeValues.isEmpty == false {
            message.append("\n\n\(log.readableAttributeValues.joined(separator: "\n"))")
        }

        let note = log.logNote.trimmingCharacters(in: .whitespacesAndNewlines)
        if note.isEmpty == false {
            message.append("\n\n\(note)")
        }

        exportToActivityViewController(objectToShare: [message], globalPresenter: globalPresenter)
    }

    private func exportLogs(dogUUIDLogTuples: [(UUID, Log)]) {
        PresentationManager.beginFetchingInformationIndicator()

        guard let globalPresenter = PresentationManager.globalPresenter else {
            PresentationManager.endFetchingInformationIndicator {
                Constant.Error.ExportError.exportLogs.error().alert()
            }
            return
        }

        // Attempt to get a url to the user's document directory
        guard let documentsDirectoryURL = try? FileManager.default.url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true) else {
            PresentationManager.endFetchingInformationIndicator {
                Constant.Error.ExportError.exportLogs.error().alert()
            }
            return
        }

        // Specifies a short style, typically numeric only, such as “11/23/37” or “3:30 PM”.
        let dateString = Date().houndFormatted(.formatStyle(date: .numeric, time: .omitted), displayTimeZone: UserConfiguration.timeZone).replacingOccurrences(of: "/", with: "-")

        let houndExportedLogsURL: URL = documentsDirectoryURL.appendingPathComponent("Hound-Exported-Logs-\(dateString)").appendingPathExtension("csv")
        // Header for CSV file
        var logsString = "Family Member,Pet Name,Action,Start Date,Duration,End Date,Unit,Attribute(s),Note\n"
        // to speed up runtime, save a dictionary of dogUUIDs keys and dogNames values here. Skips searching for same dog repeatedly
        var dogUUIDToDogNames: [UUID: String] = [:]
        // to speed up runtime, save a dictionary of userIds keys and full names values here. Skips searching for same family member repeatedly
        var userIdToFamilyMemberFullName: [String: String] = [:]

        // Individual rows for CSV file
        for dogUUIDLogTuple in dogUUIDLogTuples {
            let dogUUID = dogUUIDLogTuple.0
            let log = dogUUIDLogTuple.1

            var familyMemberFullName = userIdToFamilyMemberFullName[log.logCreatedBy]
            if familyMemberFullName == nil {
                // if we don't have familyMemberFullName stored in the dictionary for quick reference, store it
                familyMemberFullName = FamilyInformation.findFamilyMember(userId: log.logCreatedBy)?.displayFullName ?? Constant.Visual.Text.unknownName
                userIdToFamilyMemberFullName[log.logCreatedBy] = familyMemberFullName
            }

            var dogName = dogUUIDToDogNames[dogUUID]
            if dogName == nil {
                // if we don't have dogName stored in the dictionary for quick reference, store it
                dogName = LocalConfiguration.globalDogManager?.findDog(dogUUID: dogUUID)?.dogName ?? Constant.Visual.Text.unknownName
                dogUUIDToDogNames[dogUUID] = dogName
            }

            // neither should be nil as in the odd case we can't locate either, we just put in Constant.Visual.Text.unknownName in its place
            guard let dogName, let familyMemberFullName else {
                continue
            }

            let logActionType = log.logActionType.convertToReadableName(customActionName: log.logCustomActionName)

            // January 25, 2023 at 7:53 AM
            let format = HoundDateFormat.template("MMMMdyyyyhma")
            let logStartDate = log.logStartDate.houndFormatted(format, displayTimeZone: UserConfiguration.timeZone)

            let logDuration = log.readableDuration ?? ""
            let logEndDate = {
                guard let logEndDate = log.logEndDate else {
                    return ""
                }

                return logEndDate.houndFormatted(format, displayTimeZone: UserConfiguration.timeZone)
            }()

            let logUnit = {
                guard let logUnitType = log.logUnitType, let logNumberOfLogUnits = log.logNumberOfLogUnits else {
                    return ""
                }

                return logUnitType.pluralReadableValueWithNumUnits(logNumberOfLogUnits: logNumberOfLogUnits) ?? ""
            }()

            let logNote = log.logNote

            let logAttributes = log.readableAttributeValues.joined(separator: ", ")

            var logString = ""
            logString.append("\(familyMemberFullName.formatIntoCSV()),")
            logString.append("\(dogName.csvEscaped()),")
            logString.append("\(logActionType.csvEscaped()),")
            logString.append("\(logStartDate.csvEscaped()),")
            logString.append("\(logDuration.csvEscaped()),")
            logString.append("\(logEndDate.csvEscaped()),")
            logString.append("\(logUnit.csvEscaped()),")
            logString.append("\(logAttributes.csvEscaped()),")
            logString.append("\(logNote.csvEscaped())")
            logString.append("\n")

            logsString.append(logString)
        }

        guard (try? logsString.write(to: houndExportedLogsURL, atomically: true, encoding: .utf8)) != nil else {
            PresentationManager.endFetchingInformationIndicator {
                Constant.Error.ExportError.exportLogs.error().alert()
            }
            return
        }

        PresentationManager.endFetchingInformationIndicator { [weak self] in
            guard let self else { return }
            self.exportToActivityViewController(objectToShare: [houndExportedLogsURL], globalPresenter: globalPresenter)
        }
    }

    /// Creates an activityViewController used to share the objects passed. We purposefully pass through globalPresenter here, so if earlier in the flow one of the invoking functions can't resolve a globalPresenter, we are able to present a custom error message then and there
    private func exportToActivityViewController(objectToShare: [Any], globalPresenter: UIViewController) {
        let activityViewController = UIActivityViewController(activityItems: objectToShare, applicationActivities: nil)
        // Configure so that iPads won't crash
        activityViewController.popoverPresentationController?.sourceView = globalPresenter.view

        // exclude some activity types from the list (optional)
        activityViewController.excludedActivityTypes =
            [UIActivity.ActivityType.addToReadingList]

        if #available(iOS 15.4, *) {
            activityViewController.excludedActivityTypes?.append(UIActivity.ActivityType.sharePlay)
        }

        PresentationManager.enqueueViewController(activityViewController)
    }
}

// MARK: - PresentationQueueExclusive

extension UIActivityViewController: PresentationQueueExclusive {}
