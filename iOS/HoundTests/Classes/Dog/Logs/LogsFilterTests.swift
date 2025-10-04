//
//  LogsFilter.swift
//  Hound
//
//  Created by Jonathan Xakellis on 10/3/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import XCTest

final class LogsFilterTests: XCTestCase {
    private var originalGlobalTypes: GlobalTypes?
    private var familySnapshot: FamilyStateSnapshot?
    private var originalUserId: String?
    private var originalUsesDeviceTimeZone: Bool = UserConfiguration.usesDeviceTimeZone
    private var originalUserTimeZone: TimeZone? = UserConfiguration.userTimeZone

    override func setUp() {
        super.setUp()
        originalGlobalTypes = GlobalTypes.shared
        GlobalTypes.shared = GlobalTypes.defaultGlobalTypes()

        familySnapshot = FamilyStateSnapshot.capture()
        FamilyInformation.reset()
        configureFamilyForTests()

        originalUserId = UserInformation.userId
        UserInformation.userId = nil

        originalUsesDeviceTimeZone = UserConfiguration.usesDeviceTimeZone
        originalUserTimeZone = UserConfiguration.userTimeZone
        UserConfiguration.usesDeviceTimeZone = false
        UserConfiguration.userTimeZone = TimeZone(identifier: Fixture.utcTimeZoneIdentifier)
    }

    override func tearDown() {
        UserConfiguration.usesDeviceTimeZone = originalUsesDeviceTimeZone
        UserConfiguration.userTimeZone = originalUserTimeZone
        UserInformation.userId = originalUserId

        if let snapshot = familySnapshot {
            snapshot.restore()
        }
        else {
            FamilyInformation.reset()
        }

        if let originalGlobalTypes {
            GlobalTypes.shared = originalGlobalTypes
        }

        super.tearDown()
    }

    func testCopyProducesIndependentClone() throws {
        let filter = makePopulatedFilter()
        guard let clone = filter.copy() as? LogsFilter else { return XCTFail("copy type mismatch") }

        XCTAssertTrue(filter.isEqual(clone))
        XCTAssertFalse(filter === clone)

        filter.searchText = "modified"
        filter.filteredDogsUUIDs.removeAll()
        filter.filteredLogActionActionTypeIds.insert(Fixture.differentLogActionTypeId)
        filter.filteredFamilyMemberUserIds.insert(Fixture.otherFamilyMemberId)
        filter.timeRangeField = .logEndDate
        filter.setTimeRangeFromDate(Fixture.earlierDate)
        filter.setTimeRangeToDate(Fixture.laterDate)
        filter.onlyShowMyLikes = false

        XCTAssertEqual(clone.searchText, Fixture.searchText)
        XCTAssertEqual(clone.filteredDogsUUIDs, Set([Fixture.dogOneUUID]))
        XCTAssertEqual(clone.filteredLogActionActionTypeIds, Set([Fixture.logActionTypeId]))
        XCTAssertEqual(clone.filteredFamilyMemberUserIds, Set([Fixture.familyHeadUserId]))
        XCTAssertEqual(clone.timeRangeField, .logStartDate)
        XCTAssertEqual(clone.timeRangeFromDate, Fixture.timeRangeStart)
        XCTAssertEqual(clone.timeRangeToDate, Fixture.timeRangeEnd)
        XCTAssertTrue(clone.onlyShowMyLikes)
    }

    func testIsEqualReflectsPropertyDifferences() throws {
        let base = makePopulatedFilter()

        guard let searchVariant = base.copy() as? LogsFilter else { return XCTFail("copy type mismatch") }
        searchVariant.searchText = "different"
        XCTAssertFalse(base.isEqual(searchVariant))

        guard let dogVariant = base.copy() as? LogsFilter else { return XCTFail("copy type mismatch") }
        dogVariant.filteredDogsUUIDs.insert(Fixture.dogTwoUUID)
        XCTAssertFalse(base.isEqual(dogVariant))

        guard let actionVariant = base.copy() as? LogsFilter else { return XCTFail("copy type mismatch") }
        actionVariant.filteredLogActionActionTypeIds.insert(Fixture.differentLogActionTypeId)
        XCTAssertFalse(base.isEqual(actionVariant))

        guard let familyVariant = base.copy() as? LogsFilter else { return XCTFail("copy type mismatch") }
        familyVariant.filteredFamilyMemberUserIds.insert(Fixture.otherFamilyMemberId)
        XCTAssertFalse(base.isEqual(familyVariant))

        guard let timeFieldVariant = base.copy() as? LogsFilter else { return XCTFail("copy type mismatch") }
        timeFieldVariant.timeRangeField = .logEndDate
        XCTAssertFalse(base.isEqual(timeFieldVariant))

        guard let fromVariant = base.copy() as? LogsFilter else { return XCTFail("copy type mismatch") }
        fromVariant.setTimeRangeFromDate(Fixture.earlierDate)
        XCTAssertFalse(base.isEqual(fromVariant))

        guard let toVariant = base.copy() as? LogsFilter else { return XCTFail("copy type mismatch") }
        toVariant.setTimeRangeToDate(Fixture.laterDate)
        XCTAssertFalse(base.isEqual(toVariant))

        guard let likesVariant = base.copy() as? LogsFilter else { return XCTFail("copy type mismatch") }
        likesVariant.onlyShowMyLikes = false
        XCTAssertFalse(base.isEqual(likesVariant))

        let differentManagerFilter = LogsFilter(dogManagerForDogUUIDs: makeDogManager())
        differentManagerFilter.searchText = base.searchText
        differentManagerFilter.filteredDogsUUIDs = base.filteredDogsUUIDs
        differentManagerFilter.filteredLogActionActionTypeIds = base.filteredLogActionActionTypeIds
        differentManagerFilter.filteredFamilyMemberUserIds = base.filteredFamilyMemberUserIds
        differentManagerFilter.timeRangeField = base.timeRangeField
        differentManagerFilter.setTimeRangeFromDate(base.timeRangeFromDate)
        differentManagerFilter.setTimeRangeToDate(base.timeRangeToDate)
        differentManagerFilter.onlyShowMyLikes = base.onlyShowMyLikes
        XCTAssertTrue(base.isEqual(differentManagerFilter))
    }

    func testTimeRangeFromDateAdjustsUpperBound() {
        let filter = makeFilter()
        filter.timeRangeField = .logStartDate
        filter.setTimeRangeToDate(Fixture.timeRangeStart)
        filter.setTimeRangeFromDate(Fixture.timeRangeEnd)

        XCTAssertEqual(filter.timeRangeFromDate, Fixture.timeRangeEnd)
        XCTAssertEqual(filter.timeRangeToDate, Fixture.timeRangeEnd)
    }

    func testTimeRangeToDateAdjustsLowerBound() {
        let filter = makeFilter()
        filter.timeRangeField = .logStartDate
        filter.setTimeRangeFromDate(Fixture.timeRangeEnd)
        filter.setTimeRangeToDate(Fixture.timeRangeStart)

        XCTAssertEqual(filter.timeRangeFromDate, Fixture.timeRangeStart)
        XCTAssertEqual(filter.timeRangeToDate, Fixture.timeRangeStart)
    }

    func testDisableTimeRangeResetsFieldAndBounds() {
        let filter = makeFilter()
        let defaultFrom = filter.timeRangeFromDate
        let defaultTo = filter.timeRangeToDate

        filter.timeRangeField = .logStartDate
        filter.setTimeRangeFromDate(Fixture.timeRangeStart)
        filter.setTimeRangeToDate(Fixture.timeRangeEnd)

        filter.disableTimeRange()

        XCTAssertNil(filter.timeRangeField)
        XCTAssertEqual(filter.timeRangeFromDate, defaultFrom)
        XCTAssertEqual(filter.timeRangeToDate, defaultTo)
    }

    func testResetClearsAllFilters() {
        let filter = makeFilter()
        let defaultFrom = filter.timeRangeFromDate
        let defaultTo = filter.timeRangeToDate

        filter.searchText = Fixture.searchText
        filter.filteredDogsUUIDs = Set([Fixture.dogOneUUID])
        filter.filteredLogActionActionTypeIds = Set([Fixture.logActionTypeId])
        filter.filteredFamilyMemberUserIds = Set([Fixture.familyHeadUserId])
        filter.timeRangeField = .logStartDate
        filter.setTimeRangeFromDate(Fixture.timeRangeStart)
        filter.setTimeRangeToDate(Fixture.timeRangeEnd)
        filter.onlyShowMyLikes = true

        filter.reset()

        XCTAssertEqual(filter.searchText, "")
        XCTAssertTrue(filter.filteredDogsUUIDs.isEmpty)
        XCTAssertTrue(filter.filteredLogActionActionTypeIds.isEmpty)
        XCTAssertTrue(filter.filteredFamilyMemberUserIds.isEmpty)
        XCTAssertNil(filter.timeRangeField)
        XCTAssertEqual(filter.timeRangeFromDate, defaultFrom)
        XCTAssertEqual(filter.timeRangeToDate, defaultTo)
        XCTAssertFalse(filter.onlyShowMyLikes)
    }

    func testAvailableCollectionsExposeSources() {
        let manager = makeDogManager()
        let filter = LogsFilter(dogManagerForDogUUIDs: manager)

        XCTAssertEqual(filter.availableTimeRangeFields, LogsDateType.allCases)
        XCTAssertEqual(Set(filter.availableDogs.map(\.dogUUID)), Set([Fixture.dogOneUUID, Fixture.dogTwoUUID]))
        XCTAssertEqual(filter.availableLogActions.map(\.logActionTypeId), GlobalTypes.shared.logActionTypes.map(\.logActionTypeId))
        XCTAssertEqual(Set(filter.availableFamilyMembers.map(\.userId)), Set([Fixture.familyHeadUserId, Fixture.otherFamilyMemberId]))
    }

    func testHasActiveFilterAndNumActiveFilters() {
        let filter = makeFilter()
        XCTAssertNil(filter.numActiveFilters)
        XCTAssertFalse(filter.hasActiveFilter)

        filter.searchText = Fixture.searchText
        filter.filteredDogsUUIDs.insert(Fixture.dogOneUUID)
        filter.filteredLogActionActionTypeIds.insert(Fixture.logActionTypeId)
        filter.filteredFamilyMemberUserIds.insert(Fixture.familyHeadUserId)
        filter.onlyShowMyLikes = true
        filter.timeRangeField = .logStartDate
        filter.setTimeRangeFromDate(Fixture.timeRangeStart)
        filter.setTimeRangeToDate(Fixture.timeRangeEnd)

        XCTAssertEqual(filter.numActiveFilters, 6)
        XCTAssertTrue(filter.hasActiveFilter)
    }

    func testEvaluatorRequiresEvaluationWhenFiltersPresent() {
        let filter = makeFilter()
        XCTAssertFalse(filter.makeEvaluator().requiresEvaluation)

        filter.filteredLogActionActionTypeIds = Set([Fixture.logActionTypeId])
        XCTAssertTrue(filter.makeEvaluator().requiresEvaluation)

        filter.filteredLogActionActionTypeIds.removeAll()
        filter.filteredFamilyMemberUserIds = Set([Fixture.familyHeadUserId])
        XCTAssertTrue(filter.makeEvaluator().requiresEvaluation)

        filter.filteredFamilyMemberUserIds.removeAll()
        filter.searchText = Fixture.searchText
        XCTAssertTrue(filter.makeEvaluator().requiresEvaluation)

        filter.searchText = Fixture.whitespaceSearch
        XCTAssertFalse(filter.makeEvaluator().requiresEvaluation)

        filter.searchText = ""
        filter.onlyShowMyLikes = true
        UserInformation.userId = nil
        XCTAssertFalse(filter.makeEvaluator().requiresEvaluation)

        UserInformation.userId = Fixture.currentUserId
        XCTAssertTrue(filter.makeEvaluator().requiresEvaluation)

        filter.onlyShowMyLikes = false
        filter.timeRangeField = .logStartDate
        filter.setTimeRangeFromDate(Fixture.timeRangeStart)
        filter.setTimeRangeToDate(Fixture.timeRangeEnd)
        XCTAssertTrue(filter.makeEvaluator().requiresEvaluation)
    }

    func testEvaluatorFiltersCombinedCriteria() {
        UserInformation.userId = Fixture.currentUserId

        let filter = makeFilter()
        filter.filteredLogActionActionTypeIds = Set([Fixture.logActionTypeId])
        filter.filteredFamilyMemberUserIds = Set([Fixture.familyHeadUserId])
        filter.searchText = Fixture.trimmedSearchText
        filter.timeRangeField = .logStartDate
        filter.setTimeRangeFromDate(Fixture.timeRangeStart)
        filter.setTimeRangeToDate(Fixture.timeRangeEnd)
        filter.onlyShowMyLikes = true

        let evaluator = filter.makeEvaluator()

        let matchingLog = makeLog(uuid: Fixture.logUUIDOne,
                                  startDate: Fixture.timeRangeStart.addingTimeInterval(600),
                                  likedBy: Set([Fixture.currentUserId]))
        XCTAssertTrue(evaluator.matches(matchingLog))

        let wrongActionLog = makeLog(uuid: Fixture.logUUIDTwo,
                                     actionId: Fixture.differentLogActionTypeId,
                                     startDate: Fixture.timeRangeStart.addingTimeInterval(900),
                                     likedBy: Set([Fixture.currentUserId]))
        XCTAssertFalse(evaluator.matches(wrongActionLog))

        let wrongFamilyLog = makeLog(uuid: Fixture.logUUIDThree,
                                     startDate: Fixture.timeRangeStart.addingTimeInterval(900),
                                     createdBy: Fixture.otherFamilyMemberId,
                                     likedBy: Set([Fixture.currentUserId]))
        XCTAssertFalse(evaluator.matches(wrongFamilyLog))

        let wrongSearchLog = makeLog(uuid: Fixture.logUUIDFour,
                                     startDate: Fixture.timeRangeStart.addingTimeInterval(900),
                                     likedBy: Set([Fixture.currentUserId]),
                                     note: Fixture.mismatchedNote,
                                     customActionName: Fixture.mismatchedActionName)
        XCTAssertFalse(evaluator.matches(wrongSearchLog))

        let unlikedLog = makeLog(uuid: Fixture.logUUIDFive,
                                 startDate: Fixture.timeRangeStart.addingTimeInterval(900))
        XCTAssertFalse(evaluator.matches(unlikedLog))
    }

    func testEvaluatorSkipsLikeFilterWhenUserIdMissing() {
        UserInformation.userId = nil

        let filter = makeFilter()
        filter.onlyShowMyLikes = true

        let evaluator = filter.makeEvaluator()
        let log = makeLog(uuid: Fixture.logUUIDSix, startDate: Fixture.timeRangeStart)

        XCTAssertTrue(evaluator.matches(log))
    }

    func testEvaluatorHonorsTimeRangeBounds() {
        let filter = makeFilter()
        filter.timeRangeField = .logStartDate
        filter.setTimeRangeFromDate(Fixture.timeRangeStart)
        filter.setTimeRangeToDate(Fixture.timeRangeEnd)

        let evaluator = filter.makeEvaluator()

        let atStart = makeLog(uuid: Fixture.logUUIDSeven, startDate: Fixture.timeRangeStart)
        XCTAssertTrue(evaluator.matches(atStart))

        let atEnd = makeLog(uuid: Fixture.logUUIDEight, startDate: Fixture.timeRangeEnd)
        XCTAssertTrue(evaluator.matches(atEnd))

        let before = makeLog(uuid: Fixture.logUUIDNine, startDate: Fixture.timeRangeStart.addingTimeInterval(-60))
        XCTAssertFalse(evaluator.matches(before))

        let after = makeLog(uuid: Fixture.logUUIDTen, startDate: Fixture.timeRangeEnd.addingTimeInterval(60))
        XCTAssertFalse(evaluator.matches(after))
    }

    func testEvaluatorUsesSelectedLogDateField() {
        let filter = makeFilter()
        filter.timeRangeField = .logEndDate
        filter.setTimeRangeFromDate(Fixture.timeRangeStart)
        filter.setTimeRangeToDate(Fixture.timeRangeEnd)

        let evaluator = filter.makeEvaluator()

        let withoutEndDate = makeLog(uuid: Fixture.logUUIDEleven,
                                     startDate: Fixture.timeRangeStart.addingTimeInterval(900))
        XCTAssertTrue(evaluator.matches(withoutEndDate))

        let matchingEndDate = makeLog(uuid: Fixture.logUUIDTwelve,
                                      startDate: Fixture.timeRangeStart.addingTimeInterval(300),
                                      endDate: Fixture.timeRangeMid)
        XCTAssertTrue(evaluator.matches(matchingEndDate))

        let startBeforeEndInside = makeLog(uuid: Fixture.logUUIDThirteen,
                                           startDate: Fixture.timeRangeStart.addingTimeInterval(-600),
                                           endDate: Fixture.timeRangeMid)
        XCTAssertTrue(evaluator.matches(startBeforeEndInside))

        let endDateBeforeRange = makeLog(uuid: Fixture.logUUIDFourteen,
                                         startDate: Fixture.timeRangeStart.addingTimeInterval(600),
                                         endDate: Fixture.timeRangeStart.addingTimeInterval(-120))
        XCTAssertFalse(evaluator.matches(endDateBeforeRange))

        let endDateAfterRange = makeLog(uuid: Fixture.logUUIDFifteen,
                                        startDate: Fixture.timeRangeStart.addingTimeInterval(600),
                                        endDate: Fixture.timeRangeEnd.addingTimeInterval(120))
        XCTAssertFalse(evaluator.matches(endDateAfterRange))
    }

    private func configureFamilyForTests() {
        let membersBody: [JSONResponseBody] = [
            [
                Constant.Key.userId.rawValue: Fixture.familyHeadUserId,
                Constant.Key.userFirstName.rawValue: Fixture.familyHeadFirstName,
                Constant.Key.userLastName.rawValue: Fixture.familyHeadLastName
            ],
            [
                Constant.Key.userId.rawValue: Fixture.otherFamilyMemberId,
                Constant.Key.userFirstName.rawValue: Fixture.otherFamilyMemberFirstName,
                Constant.Key.userLastName.rawValue: Fixture.otherFamilyMemberLastName
            ]
        ]

        var body: JSONResponseBody = [:]
        body[Constant.Key.familyHeadUserId.rawValue] = Fixture.familyHeadUserId
        body[Constant.Key.familyMembers.rawValue] = membersBody
        FamilyInformation.setup(fromBody: body)
    }

    private func makeFilter(dogManager: DogManager? = nil) -> LogsFilter {
        let manager = dogManager ?? makeDogManager()
        return LogsFilter(dogManagerForDogUUIDs: manager)
    }

    private func makePopulatedFilter() -> LogsFilter {
        let filter = makeFilter()
        filter.searchText = Fixture.searchText
        filter.filteredDogsUUIDs = Set([Fixture.dogOneUUID])
        filter.filteredLogActionActionTypeIds = Set([Fixture.logActionTypeId])
        filter.filteredFamilyMemberUserIds = Set([Fixture.familyHeadUserId])
        filter.timeRangeField = .logStartDate
        filter.setTimeRangeFromDate(Fixture.timeRangeStart)
        filter.setTimeRangeToDate(Fixture.timeRangeEnd)
        filter.onlyShowMyLikes = true
        return filter
    }

    private func makeDogManager() -> DogManager {
        let manager = DogManager()
        let dogOne = Dog(dogUUID: Fixture.dogOneUUID, dogName: Fixture.dogOneName)
        let dogTwo = Dog(dogUUID: Fixture.dogTwoUUID, dogName: Fixture.dogTwoName)
        manager.addDogs(dogs: [dogOne, dogTwo])
        return manager
    }

    private func makeLog(
        uuid: UUID,
        actionId: Int = Fixture.logActionTypeId,
        startDate: Date,
        endDate: Date? = nil,
        createdBy: String = Fixture.familyHeadUserId,
        likedBy: Set<String> = [],
        note: String = Fixture.matchNote,
        customActionName: String = Fixture.searchText.capitalized
    ) -> Log {
        return Log(
            logUUID: uuid,
            logActionTypeId: actionId,
            logCustomActionName: customActionName,
            logStartDate: startDate,
            logEndDate: endDate,
            logNote: note,
            logCreatedBy: createdBy,
            likedByUserIds: likedBy
        )
    }
}

private struct FamilyStateSnapshot {
    let familyId: String?
    let familyHeadUserId: String?
    let familyCode: String?
    let members: [FamilyMember]
    let previousMembers: [FamilyMember]
    let subscriptions: [Subscription]

    static func capture() -> FamilyStateSnapshot {
        return FamilyStateSnapshot(
            familyId: FamilyInformation.familyId,
            familyHeadUserId: FamilyInformation.familyHeadUserId,
            familyCode: FamilyInformation.familyCode,
            members: FamilyInformation.familyMembers,
            previousMembers: FamilyInformation.previousFamilyMembers,
            subscriptions: FamilyInformation.familySubscriptions
        )
    }

    func restore() {
        FamilyInformation.reset()

        let hasRestorableData = familyId != nil || familyHeadUserId != nil || familyCode != nil || members.isEmpty == false || previousMembers.isEmpty == false

        if hasRestorableData {
            var body: JSONResponseBody = [:]
            if let familyId { body[Constant.Key.familyId.rawValue] = familyId }
            if let familyHeadUserId { body[Constant.Key.familyHeadUserId.rawValue] = familyHeadUserId }
            if let familyCode { body[Constant.Key.familyCode.rawValue] = familyCode }
            body[Constant.Key.familyMembers.rawValue] = members.map(FamilyStateSnapshot.encode)
            body[Constant.Key.previousFamilyMembers.rawValue] = previousMembers.map(FamilyStateSnapshot.encode)
            FamilyInformation.setup(fromBody: body)
        }

        FamilyInformation.clearAllFamilySubscriptions()
        for subscription in subscriptions {
            FamilyInformation.addFamilySubscription(subscription: subscription)
        }
    }

    private static func encode(_ member: FamilyMember) -> JSONResponseBody {
        return [
            Constant.Key.userId.rawValue: member.userId,
            Constant.Key.userFirstName.rawValue: member.firstName,
            Constant.Key.userLastName.rawValue: member.lastName
        ]
    }
}

private enum Fixture {
    static let utcTimeZoneIdentifier = "UTC"
    static let dogOneUUID = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
    static let dogTwoUUID = UUID(uuidString: "22222222-2222-2222-2222-222222222222")!
    static let dogOneName = "Fable"
    static let dogTwoName = "Copper"

    static let logActionTypeId = 9
    static let differentLogActionTypeId = 1

    static let familyHeadUserId = "family-head-user"
    static let familyHeadFirstName = "Alex"
    static let familyHeadLastName = "Hound"
    static let otherFamilyMemberId = "family-member-two"
    static let otherFamilyMemberFirstName = "Quinn"
    static let otherFamilyMemberLastName = "Taylor"

    static let currentUserId = "user-current"

    static let searchText = "evening walk"
    static let trimmedSearchText = "  Evening Walk  "
    static let whitespaceSearch = "   "
    static let matchNote = "Evening walk around the block"
    static let mismatchedNote = "Morning run around the block"
    static let mismatchedActionName = "Hydration Reminder"

    static let timeRangeStart = TestHelper.Time.Date.iso8601("2024-05-20T18:00:00Z")
    static let timeRangeEnd = TestHelper.Time.Date.iso8601("2024-05-20T20:00:00Z")
    static let timeRangeMid = TestHelper.Time.Date.iso8601("2024-05-20T19:00:00Z")
    static let earlierDate = TestHelper.Time.Date.iso8601("2024-05-20T17:00:00Z")
    static let laterDate = TestHelper.Time.Date.iso8601("2024-05-20T21:00:00Z")

    static let logUUIDOne = UUID(uuidString: "33333333-3333-3333-3333-333333333331")!
    static let logUUIDTwo = UUID(uuidString: "33333333-3333-3333-3333-333333333332")!
    static let logUUIDThree = UUID(uuidString: "33333333-3333-3333-3333-333333333333")!
    static let logUUIDFour = UUID(uuidString: "33333333-3333-3333-3333-333333333334")!
    static let logUUIDFive = UUID(uuidString: "33333333-3333-3333-3333-333333333335")!
    static let logUUIDSix = UUID(uuidString: "33333333-3333-3333-3333-333333333336")!
    static let logUUIDSeven = UUID(uuidString: "33333333-3333-3333-3333-333333333337")!
    static let logUUIDEight = UUID(uuidString: "33333333-3333-3333-3333-333333333338")!
    static let logUUIDNine = UUID(uuidString: "33333333-3333-3333-3333-333333333339")!
    static let logUUIDTen = UUID(uuidString: "33333333-3333-3333-3333-333333333340")!
    static let logUUIDEleven = UUID(uuidString: "33333333-3333-3333-3333-333333333341")!
    static let logUUIDTwelve = UUID(uuidString: "33333333-3333-3333-3333-333333333342")!
    static let logUUIDThirteen = UUID(uuidString: "33333333-3333-3333-3333-333333333343")!
    static let logUUIDFourteen = UUID(uuidString: "33333333-3333-3333-3333-333333333344")!
    static let logUUIDFifteen = UUID(uuidString: "33333333-3333-3333-3333-333333333345")!
}
