//
//  TriggerTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/27/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import XCTest

final class TriggerTests: XCTestCase {
    func testTriggerReactionsClampCustomNames() {
        let overlongLogName = String(repeating: "l", count: Constant.Length.Log.customActionName + 10)
        let reaction = TriggerLogReaction(logActionTypeId: 1, logCustomActionName: "  \(overlongLogName)  ")
        XCTAssertEqual(reaction.logCustomActionName.count, Constant.Length.Log.customActionName)
        XCTAssertFalse(reaction.logCustomActionName.hasPrefix(" "))
        XCTAssertFalse(reaction.logCustomActionName.hasSuffix(" "))
        
        let overlongReminderName = String(repeating: "r", count: Constant.Length.Reminder.customActionName + 12)
        let reminderResult = TriggerReminderResult(reminderActionTypeId: 2, reminderCustomActionName: "\(overlongReminderName)   ")
        XCTAssertEqual(reminderResult.reminderCustomActionName.count, Constant.Length.Reminder.customActionName)
        XCTAssertFalse(reminderResult.reminderCustomActionName.hasPrefix(" "))
        XCTAssertFalse(reminderResult.reminderCustomActionName.hasSuffix(" "))
    }
    
    func testTimeDelayInitializationAndChanges() {
        let reaction = TriggerLogReaction(logActionTypeId: 2, logCustomActionName: "walk")
        let reminderResult = TriggerReminderResult(reminderActionTypeId: 4, reminderCustomActionName: nil)
        let trig = Trigger(triggerLogReactions: [reaction],
                           triggerReminderResult: reminderResult,
                           triggerType: .timeDelay,
                           triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: 120),
                           triggerManualCondition: true,
                           triggerAlarmCreatedCondition: false)
        XCTAssertEqual(trig.triggerType, .timeDelay)
        XCTAssertEqual(trig.timeDelayComponents.triggerTimeDelay, 120)
        XCTAssertTrue(trig.triggerManualCondition)
        XCTAssertFalse(trig.triggerAlarmCreatedCondition)
        XCTAssertTrue(trig.timeDelayComponents.changeTriggerTimeDelay(300))
        XCTAssertEqual(trig.timeDelayComponents.triggerTimeDelay, 300)
        XCTAssertFalse(trig.timeDelayComponents.changeTriggerTimeDelay(-10))
        XCTAssertEqual(trig.timeDelayComponents.triggerTimeDelay, 300)
    }
    
    func testFixedTimeInitializationAndChanges() {
        let reaction = TriggerLogReaction(logActionTypeId: 1, logCustomActionName: nil)
        let reminderResult = TriggerReminderResult(reminderActionTypeId: 3, reminderCustomActionName: "potty")
        let trig = Trigger(triggerLogReactions: [reaction],
                           triggerReminderResult: reminderResult,
                           triggerType: .fixedTime,
                           triggerFixedTimeComponents: TriggerFixedTimeComponents(
                            triggerFixedTimeTypeAmount: 1,
                            triggerFixedTimeHour: 6,
                            triggerFixedTimeMinute: 30
                           ))
        XCTAssertEqual(trig.triggerType, .fixedTime)
        XCTAssertEqual(trig.fixedTimeComponents.triggerFixedTimeTypeAmount, 1)
        XCTAssertEqual(trig.fixedTimeComponents.triggerFixedTimeHour, 6)
        XCTAssertEqual(trig.fixedTimeComponents.triggerFixedTimeMinute, 30)
        XCTAssertTrue(trig.fixedTimeComponents.changeTriggerFixedTimeTypeAmount(2))
        XCTAssertEqual(trig.fixedTimeComponents.triggerFixedTimeTypeAmount, 2)
        XCTAssertFalse(trig.fixedTimeComponents.changeTriggerFixedTimeTypeAmount(-1))
        XCTAssertEqual(trig.fixedTimeComponents.triggerFixedTimeTypeAmount, 2)
        XCTAssertTrue(trig.fixedTimeComponents.changeFixedTimeHour(23))
        XCTAssertEqual(trig.fixedTimeComponents.triggerFixedTimeHour, 23)
        XCTAssertFalse(trig.fixedTimeComponents.changeFixedTimeHour(25))
        XCTAssertEqual(trig.fixedTimeComponents.triggerFixedTimeHour, 23)
        XCTAssertTrue(trig.fixedTimeComponents.changeFixedTimeMinute(45))
        XCTAssertEqual(trig.fixedTimeComponents.triggerFixedTimeMinute, 45)
        XCTAssertFalse(trig.fixedTimeComponents.changeFixedTimeMinute(61))
        XCTAssertEqual(trig.fixedTimeComponents.triggerFixedTimeMinute, 45)
    }
    
    func testShouldActivateTrigger() {
        let reaction1 = TriggerLogReaction(logActionTypeId: 1, logCustomActionName: nil)
        let reaction2 = TriggerLogReaction(logActionTypeId: 2, logCustomActionName: "play")
        let trig = Trigger(triggerLogReactions: [reaction1, reaction2])
        var log = Log(logActionTypeId: 1, logCustomActionName: nil)
        XCTAssertTrue(trig.shouldActivateTrigger(log: log))
        log = Log(logActionTypeId: 2, logCustomActionName: "play")
        XCTAssertTrue(trig.shouldActivateTrigger(log: log))
        log = Log(logActionTypeId: 2, logCustomActionName: "foo")
        XCTAssertFalse(trig.shouldActivateTrigger(log: log))
        trig.triggerManualCondition = false
        log = Log(logActionTypeId: 1, logCustomActionName: nil)
        XCTAssertFalse(trig.shouldActivateTrigger(log: log))
        trig.triggerManualCondition = true
        trig.triggerAlarmCreatedCondition = false
        log = Log(logActionTypeId: 1, logCustomActionName: nil, logCreatedByReminderUUID: UUID())
        XCTAssertFalse(trig.shouldActivateTrigger(log: log))
    }
    
    func testNextReminderDateTimeDelay() {
        let trig = Trigger(triggerType: .timeDelay,
                           triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: 60))
        let basis = TestHelper.Time.Date.iso8601("2024-01-01T00:00:00Z")
        let next = trig.nextReminderDate(afterDate: basis, in: TestHelper.Time.Zone.utc)
        XCTAssertEqual(next, basis.addingTimeInterval(60))
    }
    
    func testNextReminderDateFixedTime() {
        let trig = Trigger(triggerType: .fixedTime,
                           triggerFixedTimeComponents: TriggerFixedTimeComponents(
                            triggerFixedTimeTypeAmount: 0,
                            triggerFixedTimeHour: 15,
                            triggerFixedTimeMinute: 0
                           ))
        let basis = TestHelper.Time.Date.iso8601("2024-05-10T14:00:00Z")
        let tz = TestHelper.Time.Zone.utc
        let next = trig.nextReminderDate(afterDate: basis, in: tz)!
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        var comps = cal.dateComponents(in: tz, from: basis)
        comps.hour = 15
        comps.minute = 0
        comps.second = 0
        let expected = cal.date(from: comps)!
        XCTAssertEqual(next, expected)
        // when past time, roll over next day
        let pastBasis = TestHelper.Time.Date.iso8601("2024-05-10T16:00:00Z")
        let rollover = trig.nextReminderDate(afterDate: pastBasis, in: tz)!
        let expectedRoll = cal.date(byAdding: .day, value: 1, to: expected)!
        XCTAssertEqual(rollover, expectedRoll)
    }
    
    func testCreateTriggerResultReminder() {
        let trig = Trigger(triggerType: .timeDelay,
                           triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: 60))
        let log = Log(logActionTypeId: 1)
        guard let rem = trig.createTriggerResultReminder(afterLog: log, in: TestHelper.Time.Zone.utc) else { return XCTFail("nil") }
        XCTAssertEqual(rem.reminderActionTypeId, trig.triggerReminderResult.reminderActionTypeId)
        XCTAssertTrue(rem.reminderIsTriggerResult)
        XCTAssertEqual(rem.oneTimeComponents.oneTimeDate, log.logStartDate.addingTimeInterval(60))
    }
    
    func testSetTriggerLogReactionsRemovesDuplicates() {
        let r1 = TriggerLogReaction(logActionTypeId: 1, logCustomActionName: nil)
        let dup = TriggerLogReaction(logActionTypeId: 1, logCustomActionName: nil)
        let trig = Trigger(triggerLogReactions: [r1])
        XCTAssertTrue(trig.setTriggerLogReactions([r1, dup]))
        XCTAssertEqual(trig.triggerLogReactions.count, 1)
        XCTAssertFalse(trig.setTriggerLogReactions([]))
    }
    
    func testTimeDelayChangeRejectsZero() {
        let trig = Trigger(triggerType: .timeDelay,
                           triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: 60))
        XCTAssertFalse(trig.timeDelayComponents.changeTriggerTimeDelay(0))
        XCTAssertEqual(trig.timeDelayComponents.triggerTimeDelay, 60)
    }
    
    func testFixedTimeChangeRejectsNegative() {
        let trig = Trigger(triggerType: .fixedTime,
                           triggerFixedTimeComponents: TriggerFixedTimeComponents(
                            triggerFixedTimeTypeAmount: 0,
                            triggerFixedTimeHour: 10,
                            triggerFixedTimeMinute: 0
                           ))
        XCTAssertFalse(trig.fixedTimeComponents.changeFixedTimeHour(-1))
        XCTAssertEqual(trig.fixedTimeComponents.triggerFixedTimeHour, 10)
        XCTAssertFalse(trig.fixedTimeComponents.changeFixedTimeMinute(-5))
        XCTAssertEqual(trig.fixedTimeComponents.triggerFixedTimeMinute, 0)
    }
    
    func testNextReminderDateTimeDelayUsesEndDate() {
        let trig = Trigger(triggerType: .timeDelay,
                           triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: 120))
        let start = TestHelper.Time.Date.iso8601("2024-01-01T10:00:00Z")
        let end = TestHelper.Time.Date.iso8601("2024-01-01T11:00:00Z")
        let log = Log(logActionTypeId: 1, logStartDate: start, logEndDate: end)
        let next = trig.nextReminderDate(afterLog: log, in: TestHelper.Time.Zone.utc)
        XCTAssertEqual(next, end.addingTimeInterval(120))
    }
    
    func testDogTriggerManagerMatching() {
        let trig1 = Trigger(triggerLogReactions: [TriggerLogReaction(logActionTypeId: 1, logCustomActionName: nil)],
                            triggerType: .timeDelay,
                            triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: 60))
        let trig2 = Trigger(triggerLogReactions: [TriggerLogReaction(logActionTypeId: 2, logCustomActionName: "play")],
                            triggerType: .timeDelay,
                            triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: 120))
        let manager = DogTriggerManager(dogTriggers: [trig1, trig2])
        let m1 = manager.matchingActivatedTriggers(log: Log(logActionTypeId: 1))
        XCTAssertEqual(m1.map { $0.triggerUUID }, [trig1.triggerUUID])
        let m2 = manager.matchingActivatedTriggers(log: Log(logActionTypeId: 2, logCustomActionName: "play"))
        XCTAssertEqual(m2.map { $0.triggerUUID }, [trig2.triggerUUID])
        XCTAssertTrue(manager.matchingActivatedTriggers(log: Log(logActionTypeId: 3)).isEmpty)
    }

    func testDogTriggerManagerAddFindAndReplace() {
        let shortDelay: TimeInterval = 60
        let longDelay: TimeInterval = 300
        let shortUUID = UUID()
        let longUUID = UUID()

        let shortTrigger = Trigger(triggerUUID: shortUUID,
                                   triggerType: .timeDelay,
                                   triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: shortDelay))
        let longTrigger = Trigger(triggerUUID: longUUID,
                                  triggerType: .timeDelay,
                                  triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: longDelay))
        let manager = DogTriggerManager()

        manager.addTrigger(trigger: longTrigger)
        manager.addTrigger(trigger: shortTrigger)

        XCTAssertEqual(manager.dogTriggers.map { $0.triggerUUID }, [shortUUID, longUUID])
        XCTAssertTrue(manager.findTrigger(triggerUUID: longUUID) === longTrigger)

        let replacement = Trigger(triggerUUID: longUUID,
                                  triggerType: .fixedTime,
                                  triggerFixedTimeComponents: TriggerFixedTimeComponents(
                                      triggerFixedTimeTypeAmount: 0,
                                      triggerFixedTimeHour: 8,
                                      triggerFixedTimeMinute: 30
                                  ))

        manager.addTrigger(trigger: replacement)

        XCTAssertEqual(manager.dogTriggers.count, 2)
        XCTAssertEqual(manager.dogTriggers.map { $0.triggerUUID }, [shortUUID, longUUID])
        let updated = manager.findTrigger(triggerUUID: longUUID)
        XCTAssertTrue(updated === replacement)
        XCTAssertEqual(updated?.triggerType, .fixedTime)
    }

    func testDogTriggerManagerBulkAddSortsAndRemove() {
        let shortDelay: TimeInterval = 90
        let replacementDelayMultiplier: Double = 1.5
        let mediumDelay: TimeInterval = 180
        let shortUUID = UUID()
        let mediumUUID = UUID()
        let fixedUUID = UUID()

        let initialShort = Trigger(triggerUUID: shortUUID,
                                   triggerType: .timeDelay,
                                   triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: shortDelay))
        let replacementShort = Trigger(triggerUUID: shortUUID,
                                       triggerType: .timeDelay,
                                       triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: shortDelay * replacementDelayMultiplier))
        let mediumTrigger = Trigger(triggerUUID: mediumUUID,
                                    triggerType: .timeDelay,
                                    triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: mediumDelay))
        let fixedTrigger = Trigger(triggerUUID: fixedUUID,
                                   triggerType: .fixedTime,
                                   triggerFixedTimeComponents: TriggerFixedTimeComponents(
                                       triggerFixedTimeTypeAmount: 1,
                                       triggerFixedTimeHour: 7,
                                       triggerFixedTimeMinute: 15
                                   ))

        let manager = DogTriggerManager()
        manager.addTriggers(dogTriggers: [fixedTrigger, initialShort, replacementShort, mediumTrigger])

        XCTAssertEqual(manager.dogTriggers.count, 3)
        XCTAssertEqual(manager.dogTriggers.map { $0.triggerUUID }, [shortUUID, mediumUUID, fixedUUID])
        XCTAssertEqual(manager.findTrigger(triggerUUID: shortUUID)?.timeDelayComponents.triggerTimeDelay, shortDelay * replacementDelayMultiplier)

        XCTAssertTrue(manager.removeTrigger(triggerUUID: mediumUUID))
        XCTAssertNil(manager.findTrigger(triggerUUID: mediumUUID))
        XCTAssertEqual(manager.dogTriggers.map { $0.triggerUUID }, [shortUUID, fixedUUID])
        XCTAssertFalse(manager.removeTrigger(triggerUUID: mediumUUID))
    }

    func testTriggerComparisonSorting() {
        let t1 = Trigger(triggerType: .timeDelay,
                         triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: 30))
        let t2 = Trigger(triggerType: .timeDelay,
                         triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: 60))
        let t3 = Trigger(triggerType: .fixedTime,
                         triggerFixedTimeComponents: TriggerFixedTimeComponents(
                            triggerFixedTimeTypeAmount: 0,
                            triggerFixedTimeHour: 8,
                            triggerFixedTimeMinute: 0
                         ))
        var arr = [t3, t2, t1]
        arr.sort(by: { $0 < $1 })
        XCTAssertEqual(arr[0].timeDelayComponents.triggerTimeDelay, 30)
        XCTAssertEqual(arr[1].timeDelayComponents.triggerTimeDelay, 60)
        XCTAssertEqual(arr[2].triggerType, .fixedTime)
    }

    func testRecordActivationDeduplicatesAndSorts() {
        let trigger = Trigger(triggerType: .timeDelay,
                              triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: 90))
        let initialActivation = TestHelper.Time.Date.iso8601("2024-05-01T10:00:00Z")
        let withinToleranceOffset: TimeInterval = 0.5
        let subsequentActivationOffset: TimeInterval = 2
        let laterActivationOffset: TimeInterval = 5

        trigger.recordActivation(on: initialActivation)
        trigger.recordActivation(on: initialActivation.addingTimeInterval(withinToleranceOffset))
        trigger.recordActivation(on: initialActivation.addingTimeInterval(laterActivationOffset))
        trigger.recordActivation(on: initialActivation.addingTimeInterval(subsequentActivationOffset))

        XCTAssertEqual(trigger.triggerActivations.count, 3)
        XCTAssertFalse(trigger.triggerActivations.contains { activation in
            activation.activationDate == initialActivation.addingTimeInterval(withinToleranceOffset)
        })

        let activationDates = trigger.triggerActivations.map(\.activationDate)
        XCTAssertEqual(activationDates[0], initialActivation)
        XCTAssertEqual(activationDates[1], initialActivation.addingTimeInterval(subsequentActivationOffset))
        XCTAssertEqual(activationDates[2], initialActivation.addingTimeInterval(laterActivationOffset))
    }

    func testCreateTriggerResultReminderFixedTime() {
        let trig = Trigger(triggerType: .fixedTime,
                           triggerFixedTimeComponents: TriggerFixedTimeComponents(
                            triggerFixedTimeTypeAmount: 1,
                            triggerFixedTimeHour: 6,
                            triggerFixedTimeMinute: 0
                           ))
        let log = Log(logActionTypeId: 1, logStartDate: TestHelper.Time.Date.iso8601("2024-05-01T00:00:00Z"))
        let rem = trig.createTriggerResultReminder(afterLog: log, in: TestHelper.Time.Zone.utc, currentDate: TestHelper.Time.Date.iso8601("2024-05-01T00:00:00Z"))
        XCTAssertNotNil(rem)
        guard let rem = rem else { return }
        let expected = trig.fixedTimeComponents.nextReminderDate(afterDate: log.logStartDate, in: TestHelper.Time.Zone.utc)!
        XCTAssertEqual(rem.oneTimeComponents.oneTimeDate, expected)
    }
    
    func testFailCreateTriggerResultReminderFixedTime() {
        let trig = Trigger(triggerType: .fixedTime,
                           triggerFixedTimeComponents: TriggerFixedTimeComponents(
                            triggerFixedTimeTypeAmount: 1,
                            triggerFixedTimeHour: 6,
                            triggerFixedTimeMinute: 0
                           ))
        let log = Log(logActionTypeId: 1, logStartDate: TestHelper.Time.Date.iso8601("2024-05-01T00:00:00Z"))
        let rem = trig.createTriggerResultReminder(afterLog: log, in: TestHelper.Time.Zone.utc, currentDate: TestHelper.Time.Date.iso8601("2024-05-04T00:00:00Z"))
        XCTAssertNil(rem)
    }
    
    func testDuplicateTriggerRemindersIgnored() {
        let dog = Dog()
        let reaction = TriggerLogReaction(logActionTypeId: 1, logCustomActionName: nil)
        let reminderResult = TriggerReminderResult(reminderActionTypeId: 2, reminderCustomActionName: nil)
        let trig = Trigger(triggerLogReactions: [reaction],
                           triggerReminderResult: reminderResult,
                           triggerType: .timeDelay,
                           triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: 60))
        dog.triggerManager.addTrigger(trigger: trig)
        
        let log1 = Log(logActionTypeId: 1, logStartDate: TestHelper.Time.Date.iso8601("2024-05-02T00:00:00Z"))
        let result1 = dog.logManager.addLog(log: log1, invokeDogTriggers: true, currentDate: TestHelper.Time.Date.iso8601("2024-05-01T00:00:00Z"))
        XCTAssertEqual(result1.reminders.count, 1)
        dog.reminderManager.addReminders(reminders: result1.0)
        
        let log2 = Log(logActionTypeId: 1, logStartDate: TestHelper.Time.Date.iso8601("2024-05-02T00:00:05Z"))
        let result2 = dog.logManager.addLog(log: log2, invokeDogTriggers: true, currentDate: TestHelper.Time.Date.iso8601("2024-05-01T00:00:00Z"))
        XCTAssertEqual(result2.reminders.count, 0)
    }
    
    func testTriggerRemindersCreatedWhenBeyondTolerance() {
        let dog = Dog()
        let reaction = TriggerLogReaction(logActionTypeId: 1, logCustomActionName: nil)
        let reminderResult = TriggerReminderResult(reminderActionTypeId: 2, reminderCustomActionName: nil)
        let trig = Trigger(triggerLogReactions: [reaction],
                           triggerReminderResult: reminderResult,
                           triggerType: .timeDelay,
                           triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: 60))
        dog.triggerManager.addTrigger(trigger: trig)
        
        let log1 = Log(logActionTypeId: 1, logStartDate: TestHelper.Time.Date.iso8601("2024-05-02T00:00:00Z"))
        let res1 = dog.logManager.addLog(log: log1, invokeDogTriggers: true, currentDate: TestHelper.Time.Date.iso8601("2024-05-01T00:00:00Z"))
        dog.reminderManager.addReminders(reminders: res1.0)
        
        let log2 = Log(logActionTypeId: 1, logStartDate: TestHelper.Time.Date.iso8601("2024-05-02T00:06:00Z"))
        let res2 = dog.logManager.addLog(log: log2, invokeDogTriggers: true, currentDate: TestHelper.Time.Date.iso8601("2024-05-01T00:00:00Z"))
        XCTAssertEqual(res2.reminders.count, 1)
    }
    
    func testDuplicateTriggerRemindersIgnoredWithinBatch() {
        let dog = Dog()
        let reaction = TriggerLogReaction(logActionTypeId: 1, logCustomActionName: nil)
        let reminderResult = TriggerReminderResult(reminderActionTypeId: 2, reminderCustomActionName: nil)
        let trig = Trigger(triggerLogReactions: [reaction],
                           triggerReminderResult: reminderResult,
                           triggerType: .timeDelay,
                           triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: 60))
        dog.triggerManager.addTrigger(trigger: trig)
        
        let log1 = Log(logActionTypeId: 1, logStartDate: TestHelper.Time.Date.iso8601("2024-05-02T00:00:00Z"))
        let log2 = Log(logActionTypeId: 1, logStartDate: TestHelper.Time.Date.iso8601("2024-05-02T00:00:05Z"))
        let result = dog.logManager.addLogs(logs: [log1, log2], invokeDogTriggers: true, currentDate: TestHelper.Time.Date.iso8601("2024-05-01T00:00:00Z"))
        XCTAssertEqual(result.reminders.count, 1)
    }
    
    func testDuplicateTriggerRemindersIgnoredAcrossTriggers() {
        let dog = Dog()
        let reaction = TriggerLogReaction(logActionTypeId: 1, logCustomActionName: nil)
        let reminderResult = TriggerReminderResult(reminderActionTypeId: 2, reminderCustomActionName: nil)
        let trig1 = Trigger(triggerLogReactions: [reaction],
                            triggerReminderResult: reminderResult,
                            triggerType: .timeDelay,
                            triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: 60))
        let trig2 = Trigger(triggerLogReactions: [reaction],
                            triggerReminderResult: reminderResult,
                            triggerType: .timeDelay,
                            triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: 60))
        dog.triggerManager.addTrigger(trigger: trig1)
        dog.triggerManager.addTrigger(trigger: trig2)
        
        let log = Log(logActionTypeId: 1, logStartDate: TestHelper.Time.Date.iso8601("2024-05-02T00:00:00Z"))
        let res = dog.logManager.addLog(log: log, invokeDogTriggers: true, currentDate: TestHelper.Time.Date.iso8601("2024-05-01T00:00:00Z"))
        XCTAssertEqual(res.reminders.count, 1)
    }
    
    func testReadableTimeOutputs() {
        let td = Trigger(triggerType: .timeDelay,
                         triggerTimeDelayComponents: TriggerTimeDelayComponents(triggerTimeDelay: 3600))
        XCTAssertEqual(td.readableTime(displayTimeZone: TestHelper.Time.Zone.utc), "1h later")
        XCTAssertEqual(td.timeDelayComponents.readableTime(displayTimeZone: TestHelper.Time.Zone.utc), "1h later")
        let ft = Trigger(triggerType: .fixedTime,
                         triggerFixedTimeComponents: TriggerFixedTimeComponents(
                            triggerFixedTimeTypeAmount: 1,
                            triggerFixedTimeHour: 7,
                            triggerFixedTimeMinute: 30
                         ))
        XCTAssertEqual(ft.readableTime(displayTimeZone: TestHelper.Time.Zone.utc).normalizeSpaces(), "next day @ 7:30 AM")
    }
}
