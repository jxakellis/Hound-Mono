//
//  GenerationManager.swift
//  Hound
//
//  Created by Jonathan Xakellis on 12/5/23.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

/*
 GENERATION REFERENCE MAP
 ------------------------

 Source: developmentHound (MariaDB 10.6) – tables: logActionType, reminderActionType,
 logUnitType, logAttributeType, logAttributeOption

 ───────────────────────────────────────────────────────────────────────────────────────────────
 LOG ACTION TYPES (table: logActionType)
 id | internalValue     | readableValue         | emoji | sort | allowsCustom
 ---|-------------------|-----------------------|-------|------|-------------
  1 | feed              | Feed                  | 🍗    |   5  | 0
 21 | didNotEat         | Didn't Eat            | 🍽️    |   7  | 0
  2 | water             | Fresh Water           | 🚰    |  10  | 0
  3 | treat             | Treat                 | 🦴    |  15  | 0
  4 | pee               | Pee                   | 💦    |  20  | 0
  5 | poo               | Poo                   | 💩    |  25  | 0
  6 | both              | Pee & Poo             | 🧻    |  30  | 0
  7 | neither           | Didn't Go Potty       | 🚫    |  35  | 0
  8 | accident          | Accident              | 🚨    |  40  | 0
  9 | walk              | Walk                  | 🦮    |  45  | 0
 10 | brush             | Brush                 | 💈    |  50  | 0
 11 | bathe             | Bathe                 | 🛁    |  55  | 0
 12 | medicine          | Medicine              | 💊    |  60  | 1
 13 | vaccine           | Vaccine               | 💉    |  65  | 1
 14 | weight            | Weight                | ⚖️    |  70  | 0
 15 | wakeUp            | Wake Up               | ☀️    |  75  | 0
 16 | sleep             | Sleep                 | 💤    |  80  | 0
 17 | crate             | Crate                 | 🏡    |  85  | 0
 18 | trainingSession   | Training Session      | 🎓    |  90  | 1
 19 | doctor            | Doctor Visit          | 🩺    |  95  | 1
 20 | custom            | Custom                | 📝    | 100  | 1

 ───────────────────────────────────────────────────────────────────────────────────────────────
 REMINDER ACTION TYPES (table: reminderActionType)
 id | internalValue      | readableValue     | emoji | sort | allowsCustom
 ---|--------------------|-------------------|-------|------|-------------
  1 | feed               | Feed              | 🍗    |   5  | 0
  2 | water              | Fresh Water       | 🚰    |  10  | 0
  3 | potty              | Potty             | 🚽    |  15  | 0
  4 | walk               | Walk              | 🦮    |  20  | 0
  5 | brush              | Brush             | 💈    |  25  | 0
  6 | bathe              | Bathe             | 🛁    |  28  | 0
  7 | medicine           | Medicine          | 💊    |  30  | 1
  8 | sleep              | Sleep             | 💤    |  35  | 0
  9 | trainingSession    | Training Session  | 🎓    |  40  | 1
 10 | doctor             | Doctor Visit      | 🩺    |  45  | 1
 11 | custom             | Custom            | 📝    |  50  | 1
 
 ───────────────────────────────────────────────────────────────────────────────────────────────
 LOG UNIT TYPES (table: logUnitType)
 id | unitSymbol | readableValue | sort | system (I/M) | dimension (mass/vol/len)
 ---|-----------|---------------|------|---------------|--------------------------
  1 | mg        | milligram     |  1   | M             | mass
  2 | g         | gram          |  2   | M             | mass
  3 | oz        | ounce         |  3   | I             | mass
  4 | lb        | pound         |  4   | I             | mass
  5 | kg        | kilogram      |  5   | M             | mass
  6 | mL        | milliliter    |  6   | M             | volume
  7 | tsp       | teaspoon      |  7   | I             | volume
  8 | tbsp      | tablespoon    |  8   | I             | volume
  9 | fl oz     | fluid ounce   |  9   | I             | volume
 10 | cup       | cup           | 10   | I             | volume
 11 | L         | liter         | 11   | M             | volume
 12 | km        | kilometer     | 12   | M             | length
 13 | mi        | mile          | 13   | I             | length
 14 | pill      | pill          | 14   | I+M           | —
 15 | treat     | treat         | 15   | I+M           | —
 16 | calorie   | calorie       | 16   | I+M           | —

 ───────────────────────────────────────────────────────────────────────────────────────────────
 LOG ATTRIBUTE TYPES (table: logAttributeType)
 id | internalValue    | readableValue     | valueType | sort
 ---|------------------|-------------------|-----------|-----
  1 | stoolQuality     | Stool Quality     | option    | 10
  2 | foodType         | Food Type         | option    | 20
  3 | trainingSkill    | Training Skill    | text      | 30
  4 | vaccineType      | Vaccine Type      | option    | 40
  5 | medicineName     | Medicine Type     | option    | 50
  6 | appetiteAmount   | Appetite          | option    | 90
  7 | trainingOutcome  | Training Outcome  | option    | 130

 ───────────────────────────────────────────────────────────────────────────────────────────────
 LOG ATTRIBUTE OPTIONS (table: logAttributeOption)
 (Grouped by attribute type’s internalValue; each row: optionId | internalValue → readableValue | sort)

 • stoolQuality (id:1)
   1 | watery      → Watery                 | 10
   2 | loose       → Loose                  | 20
   3 | normal      → Normal                 | 30
   4 | firm        → Firm                   | 40
   5 | hard        → Hard/Constipated       | 50

 • foodType (id:2)
   6 | dry         → Dry                    | 10
   7 | wet         → Wet                    | 20
   8 | fresh       → Fresh                  | 30
   9 | raw         → Raw                    | 40
  10 | homeCooked  → Home-cooked            | 50

 • vaccineType (id:4)  (subset shown for brevity—full list in dump)
  11 | adenovirus              → Adenovirus (CAV-2 / Hepatitis)         | 10
  12 | bordetella              → Bordetella (Kennel Cough)               | 20
  13 | influenzaH3N2           → Canine Influenza (H3N2)                 | 30
  14 | influenzaH3N8           → Canine Influenza (H3N8)                 | 40
  15 | influenzaBivalent       → Canine Influenza (H3N2/H3N8) - Bivalent | 50
  16 | dappCombo               → DAPP (Distemper/Adenovirus/Parvo/PI)    | 60
  17 | dappLeptoCombo          → DA2PP + Leptospirosis (5-in-1 / 6-in-1) | 70
  18 | distemper               → Distemper (CDV)                         | 80
  19 | kennelCoughCombo        → KC combo (Bordetella + PI ± CAV-2)      | 90
  20 | leptospirosis           → Leptospirosis                           | 100
  21 | lyme                    → Lyme (Borrelia)                         | 110
  22 | parainfluenza           → Parainfluenza (CPiV)                    | 120
  23 | parvovirus              → Parvovirus (CPV)                        | 130
  24 | rabies                  → Rabies                                  | 140
  25 | rattlesnakeCrotalusAtrox→ Rattlesnake toxoid (C. atrox)           | 150

 • medicineName (id:5)
   26 | afoxolaner              → Afoxolaner (NexGard)                  | 10
   27 | amoxicillinClavulanate  → Amoxicillin/Clavulanate (Clavamox)    | 20
   28 | benazepril              → Benazepril                           | 30
   29 | carprofen               → Carprofen (Rimadyl)                  | 40
   30 | cefpodoxime             → Cefpodoxime                          | 50
   31 | cephalexin              → Cephalexin                           | 60
   32 | claro                   → Claro (ear)                          | 70
   33 | clindamycin             → Clindamycin                          | 80
   34 | cyclosporine            → Cyclosporine                         | 90
   35 | deracoxib               → Deracoxib (Deramaxx)                 | 100
   36 | doxycycline             → Doxycycline                          | 110
   37 | enalapril               → Enalapril                            | 120
   38 | enrofloxacin            → Enrofloxacin (Baytril)                | 130
   39 | firocoxib               → Firocoxib (Previcox)                 | 140
   40 | fluoxetine              → Fluoxetine (Prozac)                  | 150
   41 | gabapentin              → Gabapentin                           | 160
   42 | fluralaner              → Fluralaner (Bravecto)                | 170
   43 | gentamicin              → Gentamicin (ear)                     | 180
   44 | griseofulvin            → Griseofulvin                         | 190
   45 | ivermectin              → Ivermectin                           | 200
   46 | insulinNPH              → Insulin (NPH)                        | 210
   47 | insulinVetsulin         → Insulin (Vetsulin/Lente)             | 220
   48 | ketoconazole            → Ketoconazole                         | 230
   49 | lactulose               → Lactulose                            | 240
   50 | leflunomide             → Leflunomide                          | 250
   51 | levothyroxine           → Levothyroxine                        | 260
   52 | lokivetmab              → Lokivetmab (Cytopoint)               | 270
   53 | lotilaner               → Lotilaner (Credelio)                 | 280
   54 | maropitant              → Maropitant (Cerenia)                 | 290
   55 | meloxicam               → Meloxicam (Metacam)                  | 300
   56 | metoclopramide          → Metoclopramide                       | 310
   57 | metronidazole           → Metronidazole                        | 320
   58 | milbemycinOxime         → Milbemycin Oxime (Interceptor)       | 330
   59 | mometamax               → Mometamax (ear)                      | 340
   60 | moxidectin              → Moxidectin                           | 350
   61 | oclacitinib             → Oclacitinib (Apoquel)                | 360
   62 | omeprazole              → Omeprazole                           | 370
   63 | ondansetron             → Ondansetron                          | 380
   64 | osurnia                 → Osurnia (ear)                        | 390
   65 | phenobarbital           → Phenobarbital                        | 400
   66 | pimobendan              → Pimobendan (Vetmedin)                | 410
   67 | potassiumBromide        → Potassium Bromide                    | 420
   68 | praziquantel            → Praziquantel                         | 430
   69 | pyrantelPamoate         → Pyrantel Pamoate                     | 440
   70 | sarolaner               → Sarolaner (Simparica)                | 450
   71 | selamectin              → Selamectin (Revolution)              | 460
   72 | spinosad                → Spinosad (Comfortis)                 | 470
   73 | spironolactone          → Spironolactone                       | 480
   74 | sucralfate              → Sucralfate                           | 490
   75 | trazodone               → Trazodone                            | 500
   76 | trimethoprimSulfamethoxazole → Trimethoprim-Sulfamethoxazole   | 510

 • appetiteAmount (id:6)
  77 | ateAll      → Ate all                  | 10
  78 | ateMost     → Ate most (~75%)          | 20
  79 | ateSome     → Ate some (25–50%)        | 30
  80 | pickedAt    → Picked at (<25%)         | 40
  81 | refused     → Refused                  | 50

 • trainingOutcome (id:7)
  82 | great       → Great                    | 10
  83 | good        → Good                     | 20
  84 | someProgress→ Some progress            | 30
  85 | struggled   → Struggled                | 40
  86 | refused     → Refused                  | 50
*/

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
        if Bool.random() {
            sentence.append(".")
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
                        logAttributeOptionId: option.logAttributeOptionId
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

    /// For a given dogManager, generates numberOfLogs of logs total and distrubutes them randomly among its dogs. Once all of these logs have been added to the Hound server, invoked completionHandler
    static func generateRandomLogs(toDogManager: DogManager, numberOfLogs: Int, completionHandler: (() -> Void)?) {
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

        for _ in 0 ..< numberOfLogs {
            guard let logActionType = GlobalTypes.shared.logActionTypes.randomElement(),
                  let dog = toDogManager.dogs.randomElement() else {
                continue
            }

            let logCustomActionName = logActionType.allowsCustom
                ? (Int.random(in: 0 ... 1) == 0 ? generateRandomAlphanumericString(ofLength: Int.random(in: 0 ... 32)) : nil)
                : nil

            let referenceDate = Calendar.user.date(byAdding: .month, value: -1, to: Date()) ?? Date(timeIntervalSinceReferenceDate: 0.0)
            let logStartDate = referenceDate.addingTimeInterval(
                Double.random(in: 0.0 ... referenceDate.distance(to: Date()))
            )
            let logEndDate = Int.random(in: 0 ... 1) == 0
                ? nil
                : logStartDate.addingTimeInterval(Double.random(in: 0.0 ... logStartDate.distance(to: Date())))

            let logNote = Int.random(in: 0 ... 1) == 0
                ? nil
                : generateRandomWords(min: 1, max: 20)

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
            LogsRequest.create(errorAlert: .automaticallyAlertForNone, dogUUID: dogUUID, dogLogs: logs) { createdLogs, responseStatus, _ in
                guard responseStatus != .failureResponse, let dog = toDogManager.findDog(dogUUID: dogUUID) else {
                    for _ in logs { completionTracker.failedTask() }
                    return
                }

                for createdLog in createdLogs {
                    dog.dogLogs.addLog(log: createdLog, invokeDogTriggers: false)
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
    static func generateScreenshotDogManager() -> DogManager? {
        func logType(_ internalValue: String) -> LogActionType? {
            GlobalTypes.shared.logActionTypes.first { $0.internalValue == internalValue }
        }
        func reminderTypeId(_ internalValue: String) -> Int? {
            GlobalTypes.shared.reminderActionTypes.first { $0.internalValue == internalValue }?.reminderActionTypeId
        }
        func logUnit(_ symbol: String) -> LogUnitType? {
            GlobalTypes.shared.logUnitTypes.first { $0.unitSymbol == symbol }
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
        func walkUnitSymbol() -> String {
            UserConfiguration.measurementSystem == .metric ? "km" : "mi"
        }
        func foodUnitSymbol() -> String { "cup" }
        func attributeType(_ internalValue: String) -> LogAttributeType? {
            GlobalTypes.shared.logAttributeTypes.first { $0.internalValue == internalValue }
        }
        func attributeOptionId(_ typeInternal: String, _ optionInternal: String) -> Int? {
            attributeType(typeInternal)?.associatedOptions.first { $0.internalValue == optionInternal }?.logAttributeOptionId
        }
        func makeAttribute(_ typeInternal: String, optionInternal: String? = nil, text: String? = nil) -> LogAttributeValue? {
            guard let type = attributeType(typeInternal) else { return nil }
            switch type.valueType {
            case .option:
                guard let optionInternal = optionInternal, let optionId = attributeOptionId(typeInternal, optionInternal) else { return nil }
                return LogAttributeValue(
                    logAttributeTypeId: type.logAttributeTypeId,
                    valueType: .option,
                    logAttributeOptionId: optionId
                )
            case .text:
                guard let text = text else { return nil }
                return LogAttributeValue(
                    logAttributeTypeId: type.logAttributeTypeId,
                    valueType: .text,
                    valueText: text
                )
            default:
                return nil
            }
        }

        // --- 1. Dogs ---
        let bella = Dog()
        bella.changeDogName(dogName: "Bella")
        let charlie = Dog()
        charlie.changeDogName(dogName: "Charlie")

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
            bella.dogReminders.addReminder(reminder: reminder)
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
            bella.dogReminders.addReminder(reminder: reminder)
        }
        if let medicineId = reminderTypeId("medicine") {
            let monthly = MonthlyComponents(zonedDay: 1, zonedHour: 9, zonedMinute: 0, skippedDate: nil)
            let reminder = Reminder(
                reminderActionTypeId: medicineId,
                reminderType: .monthly,
                reminderTimeZone: UserConfiguration.timeZone,
                monthlyComponents: monthly
            )
            bella.dogReminders.addReminder(reminder: reminder)
        }

        // Charlie: Feed (8:00am), Water (12:00pm), Walk (6:00pm) - all days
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
            charlie.dogReminders.addReminder(reminder: reminder)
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
            charlie.dogReminders.addReminder(reminder: reminder)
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
            charlie.dogReminders.addReminder(reminder: reminder)
        }

        // --- 3. Triggers / Automations ---
        bella.dogTriggers.addTriggers(dogTriggers: Constant.Class.Trigger.defaultTriggers)
        charlie.dogTriggers.addTriggers(dogTriggers: Constant.Class.Trigger.defaultTriggers)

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
            dog.dogLogs.addLog(log: log, invokeDogTriggers: false)
        }

        // Bella (Yesterday and Today)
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
            action: "both",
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
            note: "Nice long walk"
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
            note: "She sniffed around a lot!",
            liked: true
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
            ].compactMap { $0 }
        )
//        addLog(
//            to: bella,
//            action: "treat",
//            start: todayAt(18, 58)
//        )

        // Charlie (Yesterday and Today)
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
//            unitSymbol: foodUnitSymbol(),
//            units: 1.0,
            attributes: [
                makeAttribute("foodType", optionInternal: "dry"),
                makeAttribute("appetiteAmount", optionInternal: "ateAll")
            ].compactMap { $0 }
        )
//        addLog(
//            to: charlie,
//            action: "water",
//            start: todayAt(12, 11),
//            unitSymbol: "cup",
//            units: 1.75
//        )
//        addLog(
//            to: charlie,
//            action: "medicine",
//            customName: "Heartworm",
//            start: todayAt(20, 0),
//            liked: true
//        )
        addLog(
            to: charlie,
            action: "both",
            start: todayAt(18, 42),
            attributes: [
                makeAttribute("stoolQuality", optionInternal: "firm")
            ].compactMap { $0 }
        )
//        addLog(
//            to: charlie,
//            action: "walk",
//            start: todayAt(18, 0),
//            end: todayAt(18, 28),
//            unitSymbol: walkUnitSymbol(),
//            units: 1.2
//        )

        // --- 5. Compose manager ---
        let manager = DogManager()
        manager.addDogs(dogs: [bella, charlie])
        return manager
    }
}
