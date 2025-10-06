//
//  GenerationManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 12/5/23.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation
import UIKit

enum GenerationManager {
    private static func generateRandomAlphanumericString(ofLength: Int) -> String {
        let characters = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
        var randomString = ""

        for _ in 0 ..< ofLength {
            randomString.append(characters.randomElement() ?? Character(""))
        }

        return randomString
    }

    private static let sampleWords = [
        "walk", "play", "park", "food", "sleep", "happy", "dog", "run", "bark", "vet",
        "treat", "nap", "ball", "yard", "leash", "garden", "sniff", "chase", "friend", "grass",
        "snack", "beach", "training", "fetch", "car", "lake", "hike", "sunny", "shade", "zoomies"
    ]

    private static func generateRandomWords(min: Int, max: Int) -> String {
        guard min <= max, !sampleWords.isEmpty else { return "" }
        let count = Int.random(in: min ... max)
        let words = (0 ..< count).compactMap { _ in sampleWords.randomElement() }
        var sentence = words.joined(separator: " ")
        if let first = sentence.first {
            sentence.replaceSubrange(sentence.startIndex ... sentence.startIndex, with: String(first).capitalized)
        }
        return sentence
    }

    /// Generates random attribute values for the provided action type. Each available
    /// attribute has a 50% chance of being included. Depending on the value type of the
    /// attribute, an appropriate random value is generated.
    private static func generateRandomAttributeValues(for logActionType: LogActionType, startDate: Date) -> [LogAttributeValue] {
        var attributeValues: [LogAttributeValue] = []
        for attributeType in logActionType.associatedLogAttributeTypes where Bool.random() {
            switch attributeType.valueType {
            case .option:
                if let option = attributeType.associatedOptions.randomElement() {
                    attributeValues.append(LogAttributeValue(
                        logAttributeTypeId: attributeType.logAttributeTypeId,
                        valueType: .option,
                        logAttributeOptionTypeId: option.logAttributeOptionTypeId
                    ))
                }
            case .text:
                attributeValues.append(LogAttributeValue(
                    logAttributeTypeId: attributeType.logAttributeTypeId,
                    valueType: .text,
                    valueText: generateRandomWords(min: 1, max: 3)
                ))
            case .number:
                attributeValues.append(LogAttributeValue(
                    logAttributeTypeId: attributeType.logAttributeTypeId,
                    valueType: .number,
                    valueNumber: Double.random(in: 0.0 ... 100.0)
                ))
            case .boolean:
                attributeValues.append(LogAttributeValue(
                    logAttributeTypeId: attributeType.logAttributeTypeId,
                    valueType: .boolean,
                    valueBoolean: Bool.random()
                ))
            case .datetime:
                attributeValues.append(LogAttributeValue(
                    logAttributeTypeId: attributeType.logAttributeTypeId,
                    valueType: .datetime,
                    valueDateTime: startDate.addingTimeInterval(Double.random(in: 0 ... 3600))
                ))
            }
        }
        return attributeValues
    }

    /// Returns a random subset of userIds to represent likes. Each user has an equal
    /// chance of being included in the resulting set.
    private static func randomLikedUserIds(from userIds: [String]) -> Set<String> {
        return Set(userIds.compactMap { Bool.random() ? $0 : nil })
    }

    /// For a given dogManager, generates numberOfLogs of logs total within the provided date range and distributes them randomly among its dogs. Once all of these logs have been added to the Hound server, invoked completionHandler
    static func generateRandomLogs(
        toDogManager: DogManager,
        numberOfLogs: Int,
        startDate: Date,
        endDate: Date,
        completionHandler: (() -> Void)?
    ) {
        let completionTracker = CompletionTracker(numberOfTasks: numberOfLogs) {
            // Do nothing if one task was completed
        } completedAllTasksCompletionHandler: {
            // Invoke completionHandler if all tasks completed
            completionHandler?()
        } failedTaskCompletionHandler: {
            // Invoke completionHandler if one task failed
            completionHandler?()
        }

        var logsByDog: [UUID: [Log]] = [:]
        let familyUserIds = FamilyInformation.familyMembers.map { $0.userId }

        let boundedStartDate = min(startDate, endDate)
        let boundedEndDate = max(startDate, endDate)
        let startToEndInterval = boundedStartDate.distance(to: boundedEndDate)

        for _ in 0 ..< numberOfLogs {
            guard let logActionType = GlobalTypes.shared.logActionTypes.randomElement(),
                  let dog = toDogManager.dogs.randomElement()
            else {
                continue
            }

            let logCustomActionName = logActionType.allowsCustom
                ? (Int.random(in: 0 ... 1) == 0 ? generateRandomAlphanumericString(ofLength: Int.random(in: 0 ... 32)) : nil)
                : nil

            let logStartDate: Date = {
                guard startToEndInterval > 0 else { return boundedStartDate }
                let randomInterval = Double.random(in: 0.0 ... startToEndInterval)
                return boundedStartDate.addingTimeInterval(randomInterval)
            }()
            let logEndDate: Date? = {
                guard logActionType.supportsEndDate else { return nil }
                if Int.random(in: 0 ... 1) == 0 {
                    return nil
                }
                let remainingInterval = logStartDate.distance(to: boundedEndDate)
                guard remainingInterval > 0 else { return logStartDate }
                let randomInterval = Double.random(in: 0.0 ... remainingInterval)
                return logStartDate.addingTimeInterval(randomInterval)
            }()

            let logNote = Int.random(in: 0 ... 1) == 0
                ? nil
                : generateRandomWords(min: 1, max: 8)

            let logUnitType: LogUnitType? = Bool.random() ? logActionType.associatedLogUnitTypes.randomElement() : nil
            let logNumberOfUnits: Double? = logUnitType == nil ? nil : Double.random(in: 0.0 ... 1000.0)

            let attributeValues = generateRandomAttributeValues(for: logActionType, startDate: logStartDate)

            let likedByUserIds = randomLikedUserIds(from: familyUserIds)

            let logToCreate = Log(
                logId: nil,
                logActionTypeId: logActionType.logActionTypeId,
                logCustomActionName: logCustomActionName,
                logStartDate: logStartDate,
                logEndDate: logEndDate,
                logNote: logNote,
                logUnitTypeId: logUnitType?.logUnitTypeId,
                logNumberOfUnits: logNumberOfUnits,
                logCreatedByReminderUUID: nil,
                likedByUserIds: likedByUserIds,
                attributeValues: attributeValues
            )

            logsByDog[dog.dogUUID, default: []].append(logToCreate)
        }

        for (dogUUID, logs) in logsByDog {
            LogsRequest.create(dogUUID: dogUUID, dogLogs: logs, errorAlert: .automaticallyAlertForNone) { createdLogs, responseStatus, _ in
                guard responseStatus != .failureResponse, let dog = toDogManager.findDog(dogUUID: dogUUID) else {
                    for _ in logs {
                        completionTracker.failedTask()
                    }
                    return
                }

                for createdLog in createdLogs {
                    dog.logManager.addLog(log: createdLog, invokeDogTriggers: false)
                    completionTracker.completedTask()
                }
            }
        }
    }

    /// Generates a representative set of two dogs with realistic reminders, logs, and automations
    /// for use in App Store screenshots. Data is relative to the user's current time zone.
    /// Both dogs have routines that show clear, real-world use of Hound across today/yesterday.
    /// Generates a default, screenshot-friendly DogManager with two realistic dogs, reminders, logs, and triggers.
    /// All dates are relative to today/yesterday and the user's time zone.
    static func generateScreenshotDogManager(
        currentDogManager: DogManager,
        completionHandler: @escaping (DogManager?) -> Void
    ) {
        let completeOnMain: (DogManager?) -> Void = { manager in
            if Thread.isMainThread {
                completionHandler(manager)
            }
            else {
                DispatchQueue.main.async {
                    completionHandler(manager)
                }
            }
        }

        deleteExistingDogs(using: currentDogManager) { didDelete in
            guard didDelete else {
                completeOnMain(nil)
                return
            }

            guard let screenshotManager = makeScreenshotDogManager() else {
                HoundLogger.Features.generation.error(
                    "GenerationManager.generateScreenshotDogManager: Failed to build screenshot dog manager"
                )
                completeOnMain(nil)
                return
            }

            persistScreenshotDogs(from: screenshotManager) { persistedManager in
                completeOnMain(persistedManager)
            }
        }
    }

    private static func deleteExistingDogs(
        using dogManager: DogManager,
        completionHandler: @escaping (Bool) -> Void
    ) {
        let existingDogs = dogManager.dogs
        guard existingDogs.isEmpty == false else {
            completionHandler(true)
            return
        }

        let tracker = CompletionTracker(
            numberOfTasks: existingDogs.count,
            completedTaskCompletionHandler: {},
            completedAllTasksCompletionHandler: {
                completionHandler(true)
            },
            failedTaskCompletionHandler: {
                completionHandler(false)
            }
        )

        for dog in existingDogs {
            DogsRequest.delete(dogUUID: dog.dogUUID, errorAlert: .automaticallyAlertOnlyForFailure) { status, _ in
                guard status != .failureResponse else {
                    HoundLogger.Features.generation.error(
                        "GenerationManager.deleteExistingDogs: Failed to delete dog \(dog.dogUUID.uuidString)"
                    )
                    tracker.failedTask()
                    return
                }

                _ = dogManager.removeDog(dogUUID: dog.dogUUID)
                tracker.completedTask()
            }
        }
    }

    private static func persistScreenshotDogs(
        from dogManager: DogManager,
        completionHandler: @escaping (DogManager?) -> Void
    ) {
        let dogsToCreate = dogManager.dogs
        guard dogsToCreate.isEmpty == false else {
            HoundLogger.Features.generation.error(
                "GenerationManager.persistScreenshotDogs: No dogs generated for screenshot manager"
            )
            completionHandler(nil)
            return
        }

        let resultManager = DogManager()
        let tracker = CompletionTracker(
            numberOfTasks: dogsToCreate.count,
            completedTaskCompletionHandler: {},
            completedAllTasksCompletionHandler: {
                completionHandler(resultManager)
            },
            failedTaskCompletionHandler: {
                completionHandler(nil)
            }
        )

        for dog in dogsToCreate {
            DogsRequest.create(
                dog: dog,
                errorAlert: .automaticallyAlertOnlyForFailure
            ) { createdDog, status, _ in
                guard status != .failureResponse, createdDog != nil else {
                    HoundLogger.Features.generation.error(
                        "GenerationManager.persistScreenshotDogs: Failed to create dog \(dog.dogUUID.uuidString)"
                    )
                    tracker.failedTask()
                    return
                }

                persistDogComponents(for: dog) { didPersist in
                    guard didPersist else {
                        tracker.failedTask()
                        return
                    }

                    resultManager.addDog(dog: dog)
                    tracker.completedTask()
                }
            }
        }
    }

    private static func persistDogComponents(
        for dog: Dog,
        completionHandler: @escaping (Bool) -> Void
    ) {
        let reminders = dog.reminderManager.dogReminders
        let triggers = dog.triggerManager.dogTriggers
        let logs = dog.logManager.dogLogs

        var numberOfTasks = 0
        if reminders.isEmpty == false { numberOfTasks += 1 }
        if triggers.isEmpty == false { numberOfTasks += 1 }
        if logs.isEmpty == false { numberOfTasks += 1 }

        guard numberOfTasks > 0 else {
            completionHandler(true)
            return
        }

        let tracker = CompletionTracker(
            numberOfTasks: numberOfTasks,
            completedTaskCompletionHandler: {},
            completedAllTasksCompletionHandler: {
                completionHandler(true)
            },
            failedTaskCompletionHandler: {
                completionHandler(false)
            }
        )

        if reminders.isEmpty == false {
            RemindersRequest.create(
                dogUUID: dog.dogUUID,
                dogReminders: reminders,
                errorAlert: .automaticallyAlertOnlyForFailure
            ) { _, status, _ in
                guard status != .failureResponse else {
                    HoundLogger.Features.generation.error(
                        "GenerationManager.persistDogComponents: Failed to create reminders for dog \(dog.dogUUID.uuidString)"
                    )
                    tracker.failedTask()
                    return
                }

                tracker.completedTask()
            }
        }

        if triggers.isEmpty == false {
            TriggersRequest.create(
                dogUUID: dog.dogUUID,
                dogTriggers: triggers,
                errorAlert: .automaticallyAlertOnlyForFailure
            ) { _, status, _ in
                guard status != .failureResponse else {
                    HoundLogger.Features.generation.error(
                        "GenerationManager.persistDogComponents: Failed to create triggers for dog \(dog.dogUUID.uuidString)"
                    )
                    tracker.failedTask()
                    return
                }

                tracker.completedTask()
            }
        }

        if logs.isEmpty == false {
            LogsRequest.create(
                dogUUID: dog.dogUUID,
                dogLogs: logs,
                errorAlert: .automaticallyAlertOnlyForFailure
            ) { _, status, _ in
                guard status != .failureResponse else {
                    HoundLogger.Features.generation.error(
                        "GenerationManager.persistDogComponents: Failed to create logs for dog \(dog.dogUUID.uuidString)"
                    )
                    tracker.failedTask()
                    return
                }

                tracker.completedTask()
            }
        }
    }

    /// Generates a representative set of two dogs with realistic reminders, logs, and automations
    /// for use in App Store screenshots. Data is relative to the user's current time zone.
    /// Both dogs have routines that show clear, real-world use of Hound across today/yesterday.
    /// Generates a default, screenshot-friendly DogManager with two realistic dogs, reminders, logs, and triggers.
    /// All dates are relative to today/yesterday and the user's time zone.
    private static func makeScreenshotDogManager() -> DogManager? {
        func logType(_ internalValue: String) -> LogActionType? {
            GlobalTypes.shared.logActionTypes.first { $0.internalValue == internalValue }
        }
        func reminderTypeId(_ internalValue: String) -> Int? {
            GlobalTypes.shared.reminderActionTypes.first { $0.internalValue == internalValue }?.reminderActionTypeId
        }
        func logUnit(_ symbol: String) -> LogUnitType? {
            GlobalTypes.shared.logUnitTypes.first { $0.unitSymbol == symbol }
        }
        func contactTypeId(_ internalValue: String) -> Int? {
            GlobalTypes.shared.dogContactTypes.first { $0.internalValue == internalValue }?.contactTypeId
        }
        func todayAt(_ hour: Int, _ minute: Int) -> Date {
            let cal = Calendar.user
            let today = cal.startOfDay(for: Date())
            return cal.date(bySettingHour: hour, minute: minute, second: 0, of: today) ?? today
        }
        func yesterdayAt(_ hour: Int, _ minute: Int) -> Date {
            let cal = Calendar.user
            let today = cal.startOfDay(for: Date())
            let yesterday = cal.date(byAdding: .day, value: -1, to: today) ?? today
            return cal.date(bySettingHour: hour, minute: minute, second: 0, of: yesterday) ?? yesterday
        }
        func daysAgoAt(_ daysAgo: Int, _ hour: Int, _ minute: Int) -> Date {
            let cal = Calendar.user
            let today = cal.startOfDay(for: Date())
            let targetDay = cal.date(byAdding: .day, value: -daysAgo, to: today) ?? today
            return cal.date(bySettingHour: hour, minute: minute, second: 0, of: targetDay) ?? targetDay
        }
        func walkUnitSymbol() -> String {
            UserConfiguration.measurementSystem == .metric ? "km" : "mi"
        }
        func foodUnitSymbol() -> String { "cup" }
        func weightUnitSymbol() -> String {
            UserConfiguration.measurementSystem == .metric ? "kg" : "lb"
        }
        func attributeType(_ internalValue: String) -> LogAttributeType? {
            GlobalTypes.shared.logAttributeTypes.first { $0.internalValue == internalValue }
        }
        func attributeOptionId(_ typeInternal: String, _ optionInternal: String) -> Int? {
            attributeType(typeInternal)?.associatedOptions.first { $0.internalValue == optionInternal }?.logAttributeOptionTypeId
        }
        func makeAttribute(_ typeInternal: String, optionInternal: String? = nil, text: String? = nil) -> LogAttributeValue? {
            guard let type = attributeType(typeInternal) else { return nil }
            switch type.valueType {
            case .option:
                guard let optionInternal, let optionId = attributeOptionId(typeInternal, optionInternal) else { return nil }
                return LogAttributeValue(
                    logAttributeTypeId: type.logAttributeTypeId,
                    valueType: .option,
                    logAttributeOptionTypeId: optionId
                )
            case .text:
                guard let text else { return nil }
                return LogAttributeValue(
                    logAttributeTypeId: type.logAttributeTypeId,
                    valueType: .text,
                    valueText: text
                )
            default:
                return nil
            }
        }

        enum ScreenshotDogConstants {
            static let microchipNumber = "985112004672345"
            static let licensePrefix = "SD"
            static let licenseSuffix = "048721"
            static let gingerIconAssetName = "ginger"
            static let pennyIconAssetName = "penny"
            static let defaultSex = "Female"
            static var birthdayComponents: DateComponents {
                DateComponents(year: 2018, month: 11, day: 25)
            }
        }

        enum ScreenshotContactConstants {
            static let city = "San Diego"
            static let state = "CA"
        }

        struct ScreenshotContactDetails {
            let typeInternal: String
            let name: String
            let policyNumber: String?
            let address1: String?
            let city: String?
            let state: String?
            let zip: String?
            let phone: String?
            let email: String?
            let website: String?
        }

        func screenshotBirthday() -> Date {
            var components = ScreenshotDogConstants.birthdayComponents
            components.timeZone = UserConfiguration.timeZone
            let calendar = Calendar.user
            return calendar.date(from: components) ?? calendar.startOfDay(for: Date())
        }

        func screenshotLicenseNumber() -> String {
            let currentYear = Calendar.user.component(.year, from: Date())
            return "\(ScreenshotDogConstants.licensePrefix)-\(currentYear)-\(ScreenshotDogConstants.licenseSuffix)"
        }

        func makeScreenshotContacts() -> [DogContact] {
            let contactDetails: [ScreenshotContactDetails] = [
                .init(
                    typeInternal: "insurance",
                    name: "Coastal PawShield Insurance",
                    policyNumber: "PA-239481",
                    address1: "750 Harborview Place Suite 210",
                    city: ScreenshotContactConstants.city,
                    state: ScreenshotContactConstants.state,
                    zip: "92101",
                    phone: "619-555-4802",
                    email: "support@pawshieldcoastal.com",
                    website: "https://pawshieldcoastal.com"
                ),
                .init(
                    typeInternal: "vet",
                    name: "Sunset Cliffs Veterinary Group",
                    policyNumber: nil,
                    address1: "3842 Juniper Summit Road",
                    city: ScreenshotContactConstants.city,
                    state: ScreenshotContactConstants.state,
                    zip: "92103",
                    phone: "858-555-1124",
                    email: "team@sunsetcliffsvet.com",
                    website: "https://sunsetcliffsvet.com"
                ),
                .init(
                    typeInternal: "groomer",
                    name: "Fresh Paws Grooming",
                    policyNumber: nil,
                    address1: "4130 Mission Cliff Avenue Suite B",
                    city: ScreenshotContactConstants.city,
                    state: ScreenshotContactConstants.state,
                    zip: "92116",
                    phone: "619-555-7368",
                    email: "bookings@freshpawsgrooming.com",
                    website: "https://freshpawsgrooming.com"
                ),
                .init(
                    typeInternal: "sitter",
                    name: "Happy Tails Boarding",
                    policyNumber: nil,
                    address1: "1285 Ocean Mesa Road",
                    city: ScreenshotContactConstants.city,
                    state: ScreenshotContactConstants.state,
                    zip: "92110",
                    phone: "858-555-6642",
                    email: "hello@happytailsboarding.com",
                    website: "https://happytailsboarding.com"
                ),
                .init(
                    typeInternal: "walker",
                    name: "Mission Trails Dog Walkers",
                    policyNumber: nil,
                    address1: "2317 Arroyo Canyon Lane",
                    city: ScreenshotContactConstants.city,
                    state: ScreenshotContactConstants.state,
                    zip: "92119",
                    phone: "619-555-4485",
                    email: "routes@missiontrailswalkers.com",
                    website: "https://missiontrailswalkers.com"
                )
            ]

            return contactDetails.compactMap { detail in
                guard let typeId = contactTypeId(detail.typeInternal) else { return nil }
                let contact = DogContact()
                contact.contactTypeId = typeId
                contact.contactName = detail.name
                contact.contactPolicyNumber = detail.policyNumber
                contact.contactAddress1 = detail.address1
                contact.contactCity = detail.city
                contact.contactState = detail.state
                contact.contactZip = detail.zip
                contact.contactPhone = detail.phone
                contact.contactEmail = detail.email
                contact.contactWebsite = detail.website
                return contact
            }
        }

        // --- 1. Dogs ---
        let bella = Dog()
        bella.changeDogName(dogName: "Ginger")
        let charlie = Dog()
        charlie.changeDogName(dogName: "Penny")

        let sharedScreenshotBirthday = screenshotBirthday()
        let sharedScreenshotLicenseNumber = screenshotLicenseNumber()
        for dog in [bella, charlie] {
            dog.dogBirthday = sharedScreenshotBirthday
            dog.dogMicrochip = ScreenshotDogConstants.microchipNumber
            dog.dogLicenseNumber = sharedScreenshotLicenseNumber
            dog.dogSex = ScreenshotDogConstants.defaultSex
            dog.contactManager.addContacts(contacts: makeScreenshotContacts())
        }

        for item in [(bella, ScreenshotDogConstants.gingerIconAssetName), (charlie, ScreenshotDogConstants.pennyIconAssetName)] {
            guard let icon = UIImage(named: item.1) else { continue }
            DogIconManager.shared.addIcon(dogUUID: item.0.dogUUID, dogIcon: icon)
            item.0.dogIcon = icon
        }

        // --- 2. Reminders ---
        if let pottyId = reminderTypeId("potty") {
            let countdown = CountdownComponents()
            countdown.executionInterval = 60 * 60 * 2
            let reminder = Reminder(
                reminderActionTypeId: pottyId,
                reminderType: .countdown,
                reminderTimeZone: UserConfiguration.timeZone,
                countdownComponents: countdown
            )
            bella.reminderManager.addReminder(reminder: reminder)
        }
        if let feedId = reminderTypeId("feed") {
            let weekly = WeeklyComponents()
            weekly.setZonedWeekdays(Weekday.allCases)
            weekly.zonedHour = 7
            weekly.zonedMinute = 0
            let reminder = Reminder(
                reminderActionTypeId: feedId,
                reminderType: .weekly,
                reminderTimeZone: UserConfiguration.timeZone,
                weeklyComponents: weekly
            )
            bella.reminderManager.addReminder(reminder: reminder)
        }
        if let medicineId = reminderTypeId("medicine") {
            let monthly = MonthlyComponents(zonedDay: 1, zonedHour: 9, zonedMinute: 0, skippedDate: nil)
            let reminder = Reminder(
                reminderActionTypeId: medicineId,
                reminderType: .monthly,
                reminderTimeZone: UserConfiguration.timeZone,
                monthlyComponents: monthly
            )
            bella.reminderManager.addReminder(reminder: reminder)
        }

        // Penny: Feed (8:00am), Water (12:00pm), Walk (6:00pm) - all days
        if let feedId = reminderTypeId("feed") {
            let weekly = WeeklyComponents()
            weekly.setZonedWeekdays(Weekday.allCases)
            weekly.zonedHour = 8
            weekly.zonedMinute = 0
            let reminder = Reminder(
                reminderActionTypeId: feedId,
                reminderType: .weekly,
                reminderTimeZone: UserConfiguration.timeZone,
                weeklyComponents: weekly
            )
            charlie.reminderManager.addReminder(reminder: reminder)
        }
        if let waterId = reminderTypeId("water") {
            let weekly = WeeklyComponents()
            weekly.setZonedWeekdays(Weekday.allCases)
            weekly.zonedHour = 12
            weekly.zonedMinute = 0
            let reminder = Reminder(
                reminderActionTypeId: waterId,
                reminderType: .weekly,
                reminderTimeZone: UserConfiguration.timeZone,
                weeklyComponents: weekly
            )
            charlie.reminderManager.addReminder(reminder: reminder)
        }
        if let walkId = reminderTypeId("walk") {
            let weekly = WeeklyComponents()
            weekly.setZonedWeekdays(Weekday.allCases)
            weekly.zonedHour = 18
            weekly.zonedMinute = 0
            let reminder = Reminder(
                reminderActionTypeId: walkId,
                reminderType: .weekly,
                reminderTimeZone: UserConfiguration.timeZone,
                weeklyComponents: weekly
            )
            charlie.reminderManager.addReminder(reminder: reminder)
        }

        // --- 3. Triggers / Automations ---
        bella.triggerManager.addTriggers(dogTriggers: Trigger.Default.triggers)
        charlie.triggerManager.addTriggers(dogTriggers: Trigger.Default.triggers)

        // --- 4. Logs (balanced between aesthetic, realistic, and feature showcase) ---
        func addLog(
            to dog: Dog,
            action: String,
            customName: String? = nil,
            start: Date,
            end: Date? = nil,
            unitSymbol: String? = nil,
            units: Double? = nil,
            note: String? = nil,
            attributes: [LogAttributeValue] = [],
            liked: Bool = false
        ) {
            guard let logType = logType(action) else { return }
            let unitId = unitSymbol.flatMap { logUnit($0)?.logUnitTypeId }
            let likedIds = liked ? Set([UserInformation.userId].compactMap { $0 }) : nil
            let log = Log(
                logActionTypeId: logType.logActionTypeId,
                logCustomActionName: customName,
                logStartDate: start,
                logEndDate: end,
                logNote: note,
                logUnitTypeId: unitId,
                logNumberOfUnits: units,
                likedByUserIds: likedIds,
                attributeValues: attributes
            )
            dog.logManager.addLog(log: log, invokeDogTriggers: false)
        }

        // Ginger (Yesterday and Today)
        addLog(
            to: bella,
            action: "feed",
            start: yesterdayAt(7, 0),
            unitSymbol: foodUnitSymbol(),
            units: 1.5,
            attributes: [
                makeAttribute("foodType", optionInternal: "dry")
            ].compactMap { $0 }
        )
        addLog(
            to: bella,
            action: "poo",
            start: yesterdayAt(7, 18),
            attributes: [
                makeAttribute("stoolQuality", optionInternal: "normal")
            ].compactMap { $0 }
        )
        addLog(
            to: bella,
            action: "vaccine",
            start: yesterdayAt(14, 30),
            attributes: [
                makeAttribute("vaccineType", optionInternal: "rabies")
            ].compactMap { $0 }
        )
        addLog(
            to: bella,
            action: "walk",
            start: yesterdayAt(17, 0),
            end: yesterdayAt(17, 35),
            unitSymbol: walkUnitSymbol(),
            units: 1.1,
            note: "Nice long walk",
            liked: true
        )
        addLog(
            to: bella,
            action: "feed",
            start: todayAt(7, 0),
            unitSymbol: foodUnitSymbol(),
            units: 1.25,
            attributes: [
                makeAttribute("foodType", optionInternal: "dry"),
                makeAttribute("appetiteAmount", optionInternal: "ateMost")
            ].compactMap { $0 }
        )
        addLog(
            to: bella,
            action: "pee",
            start: todayAt(7, 14)
        )
        addLog(
            to: bella,
            action: "walk",
            start: todayAt(17, 0),
            end: todayAt(17, 34),
            unitSymbol: walkUnitSymbol(),
            units: 1.0,
            note: "She sniffed around a lot!"
        )
        addLog(
            to: bella,
            action: "trainingSession",
            start: todayAt(18, 30),
            end: todayAt(18, 45),
            note: "Worked on stay",
            attributes: [
                makeAttribute("trainingSkill", text: "Stay"),
                makeAttribute("trainingOutcome", optionInternal: "great")
            ].compactMap { $0 },
            liked: true
        )

        // Penny (Yesterday and Today)
        addLog(
            to: charlie,
            action: "feed",
            start: yesterdayAt(8, 0),
            unitSymbol: foodUnitSymbol(),
            units: 0.9,
            attributes: [
                makeAttribute("foodType", optionInternal: "wet")
            ].compactMap { $0 }
        )
        addLog(
            to: charlie,
            action: "water",
            start: yesterdayAt(12, 15),
            note: "Refilled bowl"
        )
        addLog(
            to: charlie,
            action: "walk",
            start: yesterdayAt(18, 0),
            end: yesterdayAt(18, 33),
            unitSymbol: walkUnitSymbol(),
            units: 1.4
        )
        addLog(
            to: charlie,
            action: "treat",
            start: yesterdayAt(19, 12)
        )
        addLog(
            to: charlie,
            action: "feed",
            start: todayAt(8, 0),
            attributes: [
                makeAttribute("foodType", optionInternal: "dry"),
                makeAttribute("appetiteAmount", optionInternal: "ateAll")
            ].compactMap { $0 },
            liked: true
        )
//        addLog(
//            to: charlie,
//            action: "medicine",
//            customName: "Heartworm",
//            start: todayAt(20, 0),
//            liked: true
//        )
        addLog(
            to: charlie,
            action: "poo",
            start: todayAt(18, 42)
//            attributes: [
//                makeAttribute("stoolQuality", optionInternal: "normal")
//            ].compactMap { $0 }
        )

        // Ginger & Penny (Previous seven days leading into yesterday)
        // Two days ago
        addLog(
            to: bella,
            action: "feed",
            start: daysAgoAt(2, 7, 0),
            unitSymbol: foodUnitSymbol(),
            units: 1.4,
            note: "Added salmon oil topper",
            attributes: [
                makeAttribute("foodType", optionInternal: "dry"),
                makeAttribute("appetiteAmount", optionInternal: "ateAll")
            ].compactMap { $0 }
        )
        addLog(
            to: bella,
            action: "pee",
            start: daysAgoAt(2, 7, 18)
        )
        addLog(
            to: bella,
            action: "walk",
            start: daysAgoAt(2, 17, 5),
            end: daysAgoAt(2, 17, 40),
            unitSymbol: walkUnitSymbol(),
            units: 1.2,
            note: "Sunset neighborhood stroll"
        )
        addLog(
            to: charlie,
            action: "feed",
            start: daysAgoAt(2, 8, 0),
            unitSymbol: foodUnitSymbol(),
            units: 0.95,
            attributes: [
                makeAttribute("foodType", optionInternal: "wet")
            ].compactMap { $0 }
        )
        addLog(
            to: charlie,
            action: "treat",
            start: daysAgoAt(2, 12, 40),
            unitSymbol: "treat",
            units: 2,
            note: "Training rewards"
        )
        addLog(
            to: charlie,
            action: "poo",
            start: daysAgoAt(2, 18, 25),
            attributes: [
                makeAttribute("stoolQuality", optionInternal: "normal")
            ].compactMap { $0 },
            liked: true
        )

        // Three days ago
        addLog(
            to: bella,
            action: "feed",
            start: daysAgoAt(3, 7, 0),
            unitSymbol: foodUnitSymbol(),
            units: 1.35,
            attributes: [
                makeAttribute("foodType", optionInternal: "dry"),
                makeAttribute("appetiteAmount", optionInternal: "ateMost")
            ].compactMap { $0 }
        )
        addLog(
            to: bella,
            action: "medicine",
            customName: "Monthly Heartworm",
            start: daysAgoAt(3, 9, 5),
            unitSymbol: "pill",
            units: 1,
            attributes: [
                makeAttribute("medicineName", optionInternal: "afoxolaner")
            ].compactMap { $0 }
        )
        addLog(
            to: bella,
            action: "walk",
            start: daysAgoAt(3, 18, 0),
            end: daysAgoAt(3, 18, 32),
            unitSymbol: walkUnitSymbol(),
            units: 1.0,
            note: "Looped around the park"
        )
        addLog(
            to: charlie,
            action: "feed",
            start: daysAgoAt(3, 8, 0),
            unitSymbol: foodUnitSymbol(),
            units: 0.9,
            attributes: [
                makeAttribute("foodType", optionInternal: "dry")
            ].compactMap { $0 }
        )
        addLog(
            to: charlie,
            action: "water",
            start: daysAgoAt(3, 12, 5),
            unitSymbol: foodUnitSymbol(),
            units: 0.75,
            note: "Refilled with chilled water"
        )
        addLog(
            to: charlie,
            action: "trainingSession",
            start: daysAgoAt(3, 19, 15),
            end: daysAgoAt(3, 19, 35),
            note: "Practiced loose leash walking",
            attributes: [
                makeAttribute("trainingSkill", text: "Loose leash"),
                makeAttribute("trainingOutcome", optionInternal: "great")
            ].compactMap { $0 }
        )

        // Four days ago
        addLog(
            to: bella,
            action: "feed",
            start: daysAgoAt(4, 7, 0),
            unitSymbol: foodUnitSymbol(),
            units: 1.3,
            attributes: [
                makeAttribute("foodType", optionInternal: "dry"),
                makeAttribute("appetiteAmount", optionInternal: "ateAll")
            ].compactMap { $0 }
        )
        addLog(
            to: bella,
            action: "poo",
            start: daysAgoAt(4, 7, 24),
            attributes: [
                makeAttribute("stoolQuality", optionInternal: "normal")
            ].compactMap { $0 }
        )
        addLog(
            to: bella,
            action: "brush",
            start: daysAgoAt(4, 15, 45),
            note: "Quick brushing before guests"
        )
        addLog(
            to: charlie,
            action: "feed",
            start: daysAgoAt(4, 8, 0),
            unitSymbol: foodUnitSymbol(),
            units: 0.9,
            attributes: [
                makeAttribute("foodType", optionInternal: "wet")
            ].compactMap { $0 }
        )
        addLog(
            to: charlie,
            action: "pee",
            start: daysAgoAt(4, 8, 18)
        )
        addLog(
            to: charlie,
            action: "walk",
            start: daysAgoAt(4, 17, 50),
            end: daysAgoAt(4, 18, 20),
            unitSymbol: walkUnitSymbol(),
            units: 1.3,
            note: "Evening boardwalk loop"
        )

        // Five days ago
        addLog(
            to: bella,
            action: "feed",
            start: daysAgoAt(5, 7, 0),
            unitSymbol: foodUnitSymbol(),
            units: 1.3,
            note: "Mixed in pumpkin puree",
            attributes: [
                makeAttribute("foodType", optionInternal: "dry"),
                makeAttribute("appetiteAmount", optionInternal: "ateAll")
            ].compactMap { $0 }
        )
        addLog(
            to: bella,
            action: "walk",
            start: daysAgoAt(5, 12, 15),
            end: daysAgoAt(5, 12, 45),
            unitSymbol: walkUnitSymbol(),
            units: 0.8,
            note: "Midday potty break"
        )
        addLog(
            to: bella,
            action: "treat",
            start: daysAgoAt(5, 14, 30),
            unitSymbol: "treat",
            units: 1,
            note: "Calming chew before thunder"
        )
        addLog(
            to: charlie,
            action: "feed",
            start: daysAgoAt(5, 8, 0),
            unitSymbol: foodUnitSymbol(),
            units: 0.88,
            attributes: [
                makeAttribute("foodType", optionInternal: "dry"),
                makeAttribute("appetiteAmount", optionInternal: "ateMost")
            ].compactMap { $0 }
        )
        addLog(
            to: charlie,
            action: "water",
            start: daysAgoAt(5, 13, 0),
            unitSymbol: foodUnitSymbol(),
            units: 0.8,
            note: "Added ice cubes"
        )
        addLog(
            to: charlie,
            action: "medicine",
            customName: "Probiotic",
            start: daysAgoAt(5, 20, 0),
            unitSymbol: "pill",
            units: 1,
            attributes: [
                makeAttribute("medicineName", optionInternal: "carprofen")
            ].compactMap { $0 }
        )

        // Six days ago
        addLog(
            to: bella,
            action: "feed",
            start: daysAgoAt(6, 7, 0),
            unitSymbol: foodUnitSymbol(),
            units: 1.25,
            attributes: [
                makeAttribute("foodType", optionInternal: "dry")
            ].compactMap { $0 }
        )
        addLog(
            to: bella,
            action: "weight",
            start: daysAgoAt(6, 9, 0),
            unitSymbol: weightUnitSymbol(),
            units: UserConfiguration.measurementSystem == .metric ? 26.8 : 59.0,
            note: "Weekly weigh-in"
        )
        addLog(
            to: bella,
            action: "walk",
            start: daysAgoAt(6, 18, 10),
            end: daysAgoAt(6, 18, 45),
            unitSymbol: walkUnitSymbol(),
            units: 1.2,
            note: "Met friends on the trail"
        )
        addLog(
            to: charlie,
            action: "feed",
            start: daysAgoAt(6, 8, 0),
            unitSymbol: foodUnitSymbol(),
            units: 0.92,
            attributes: [
                makeAttribute("foodType", optionInternal: "wet"),
                makeAttribute("appetiteAmount", optionInternal: "ateAll")
            ].compactMap { $0 }
        )
        addLog(
            to: charlie,
            action: "poo",
            start: daysAgoAt(6, 7, 35),
            attributes: [
                makeAttribute("stoolQuality", optionInternal: "normal")
            ].compactMap { $0 }
        )
        addLog(
            to: charlie,
            action: "treat",
            start: daysAgoAt(6, 16, 20),
            unitSymbol: "treat",
            units: 1,
            note: "Settled nicely during errands"
        )

        // Seven days ago
        addLog(
            to: bella,
            action: "feed",
            start: daysAgoAt(7, 7, 0),
            unitSymbol: foodUnitSymbol(),
            units: 1.3,
            attributes: [
                makeAttribute("foodType", optionInternal: "dry"),
                makeAttribute("appetiteAmount", optionInternal: "ateAll")
            ].compactMap { $0 }
        )
        addLog(
            to: bella,
            action: "pee",
            start: daysAgoAt(7, 7, 14)
        )
        addLog(
            to: bella,
            action: "walk",
            start: daysAgoAt(7, 17, 0),
            end: daysAgoAt(7, 17, 38),
            unitSymbol: walkUnitSymbol(),
            units: 1.1,
            note: "Explored a new trail"
        )
        addLog(
            to: charlie,
            action: "feed",
            start: daysAgoAt(7, 8, 0),
            unitSymbol: foodUnitSymbol(),
            units: 0.9,
            attributes: [
                makeAttribute("foodType", optionInternal: "dry"),
                makeAttribute("appetiteAmount", optionInternal: "ateMost")
            ].compactMap { $0 }
        )
        addLog(
            to: charlie,
            action: "treat",
            start: daysAgoAt(7, 10, 30),
            unitSymbol: "treat",
            units: 1,
            note: "Reward for nail trim"
        )
        addLog(
            to: charlie,
            action: "bathe",
            start: daysAgoAt(7, 15, 0),
            end: daysAgoAt(7, 15, 25),
            note: "Quick rinse after the beach",
            liked: true
        )

        // Eight days ago
        addLog(
            to: bella,
            action: "feed",
            start: daysAgoAt(8, 7, 0),
            unitSymbol: foodUnitSymbol(),
            units: 1.25,
            attributes: [
                makeAttribute("foodType", optionInternal: "dry")
            ].compactMap { $0 }
        )
        addLog(
            to: bella,
            action: "water",
            start: daysAgoAt(8, 11, 45),
            unitSymbol: foodUnitSymbol(),
            units: 1.5,
            note: "Refreshed bowl after walk"
        )
        addLog(
            to: bella,
            action: "walk",
            start: daysAgoAt(8, 18, 10),
            end: daysAgoAt(8, 18, 50),
            unitSymbol: walkUnitSymbol(),
            units: 1.4,
            note: "Long weekend walk"
        )
        addLog(
            to: charlie,
            action: "feed",
            start: daysAgoAt(8, 8, 0),
            unitSymbol: foodUnitSymbol(),
            units: 0.88,
            attributes: [
                makeAttribute("foodType", optionInternal: "wet")
            ].compactMap { $0 }
        )
        addLog(
            to: charlie,
            action: "doctor",
            customName: "Wellness Check",
            start: daysAgoAt(8, 10, 0),
            end: daysAgoAt(8, 10, 40),
            note: "Routine vet visit for booster discussion"
        )
        addLog(
            to: charlie,
            action: "pee",
            start: daysAgoAt(8, 11, 5)
        )

        // --- 5. Compose manager ---
        let manager = DogManager()
        manager.addDogs(dogs: [bella, charlie])
        return manager
    }
}
