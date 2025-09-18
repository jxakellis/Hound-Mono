//
//  TimeZoneExtensionTests.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/26/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

@testable import Hound
import Foundation
import XCTest

final class TimeZoneExtensionTests: XCTestCase {
    private enum LocalConstant {
        static let baseline = TestHelper.Time.Date.iso8601("2024-06-15T00:00:00Z")
        static let winter = TestHelper.Time.Date.iso8601("2024-01-15T00:00:00Z")
        static let summer = TestHelper.Time.Date.iso8601("2024-07-15T00:00:00Z")
        static let dstSpringReference = TestHelper.Time.Date.iso8601("2024-03-01T00:00:00Z")
        static let dstFallReference = TestHelper.Time.Date.iso8601("2024-11-01T00:00:00Z")
        static let dstFallWeekReference = TestHelper.Time.Date.iso8601("2024-11-05T00:00:00Z")
        static let dstSpringTransition = TestHelper.Time.Date.iso8601("2024-03-10T12:00:00Z")
        static let dstFallTransition = TestHelper.Time.Date.iso8601("2024-11-03T12:00:00Z")
        static let februaryReference = TestHelper.Time.Date.iso8601("2024-02-01T00:00:00Z")
        static let marchReference = TestHelper.Time.Date.iso8601("2024-03-15T00:00:00Z")
        static let aprilReference = TestHelper.Time.Date.iso8601("2024-04-15T00:00:00Z")
        static let posixLocale = Locale(identifier: "en_US_POSIX")
    }

    override func setUp() {
        super.setUp()
        TimeZone.clearHoundCachesForTesting()
    }

    override func tearDown() {
        TimeZone.clearHoundCachesForTesting()
        super.tearDown()
    }

    // MARK: - Hour/Minute Conversion

    func testConvertHourMinuteReturnsOriginalWhenTimeZonesMatch() {
        let pst = TestHelper.Time.Zone.named("America/Los_Angeles")
        let result = pst.convert(hour: 9, minute: 45, to: pst, referenceDate: LocalConstant.baseline)

        XCTAssertEqual(result.hour, 9)
        XCTAssertEqual(result.minute, 45)
    }

    func testConvertHourMinuteHandlesHalfHourOffset() {
        let india = TestHelper.Time.Zone.named("Asia/Kolkata")
        let utc = TestHelper.Time.Zone.utc

        let result = india.convert(hour: 9, minute: 0, to: utc, referenceDate: LocalConstant.baseline)

        XCTAssertEqual(result.hour, 3)
        XCTAssertEqual(result.minute, 30)
    }

    func testConvertHourMinuteCrossesDayForward() {
        let pst = TestHelper.Time.Zone.named("America/Los_Angeles")
        let tokyo = TestHelper.Time.Zone.named("Asia/Tokyo")

        let result = pst.convert(hour: 18, minute: 45, to: tokyo, referenceDate: LocalConstant.baseline)

        XCTAssertEqual(result.hour, 10)
        XCTAssertEqual(result.minute, 45)
    }

    func testConvertHourMinuteCrossesDayBackward() {
        let tokyo = TestHelper.Time.Zone.named("Asia/Tokyo")
        let pst = TestHelper.Time.Zone.named("America/Los_Angeles")

        let result = tokyo.convert(hour: 5, minute: 15, to: pst, referenceDate: LocalConstant.baseline)

        XCTAssertEqual(result.hour, 13)
        XCTAssertEqual(result.minute, 15)
    }

    func testConvertHourMinuteUsesReferenceDateForDST() {
        let newYork = TestHelper.Time.Zone.named("America/New_York")
        let sydney = TestHelper.Time.Zone.named("Australia/Sydney")

        let winter = newYork.convert(hour: 20, minute: 0, to: sydney, referenceDate: LocalConstant.winter)
        let summer = newYork.convert(hour: 20, minute: 0, to: sydney, referenceDate: LocalConstant.summer)

        XCTAssertEqual(winter.hour, 12)
        XCTAssertEqual(winter.minute, 0)
        XCTAssertEqual(summer.hour, 10)
        XCTAssertEqual(summer.minute, 0)
        XCTAssertNotEqual(winter.hour, summer.hour)
    }

    func testConvertHourMinuteNormalizesNonexistentSourceTime() {
        let newYork = TestHelper.Time.Zone.named("America/New_York")
        let utc = TestHelper.Time.Zone.utc

        let result = newYork.convert(hour: 2, minute: 30, to: utc, referenceDate: LocalConstant.dstSpringTransition)

        XCTAssertEqual(result.hour, 7)
        XCTAssertEqual(result.minute, 30)
        XCTAssertNotEqual(result.hour, 2)
    }

    // MARK: - Weekday Conversion

    func testConvertWeekdaysReturnsOriginalOrderWhenTimeZonesMatch() {
        let pst = TestHelper.Time.Zone.named("America/Los_Angeles")
        let weekdays: [Weekday] = [.wednesday, .monday, .sunday]

        let result = pst.convert(weekdays: weekdays, hour: 9, minute: 0, to: pst, referenceDate: LocalConstant.baseline)

        XCTAssertEqual(result, weekdays)
    }

    func testConvertWeekdaysWithEmptyInputReturnsEmptyArray() {
        let pst = TestHelper.Time.Zone.named("America/Los_Angeles")
        let utc = TestHelper.Time.Zone.utc

        let result = pst.convert(weekdays: [], hour: 12, minute: 0, to: utc, referenceDate: LocalConstant.baseline)

        XCTAssertTrue(result.isEmpty)
    }

    func testConvertWeekdaysCrossesMidnightForward() {
        let pst = TestHelper.Time.Zone.named("America/Los_Angeles")
        let utc = TestHelper.Time.Zone.utc

        let result = pst.convert(weekdays: [.saturday], hour: 23, minute: 30, to: utc, referenceDate: LocalConstant.baseline)

        XCTAssertEqual(result, [.sunday])
    }

    func testConvertWeekdaysCrossesMidnightBackward() {
        let tokyo = TestHelper.Time.Zone.named("Asia/Tokyo")
        let pst = TestHelper.Time.Zone.named("America/Los_Angeles")

        let result = tokyo.convert(weekdays: [.monday, .wednesday], hour: 2, minute: 0, to: pst, referenceDate: LocalConstant.baseline)

        XCTAssertEqual(result, [.sunday, .tuesday])
    }

    func testConvertWeekdaysHandlesDSTSpringForwardGap() {
        let newYork = TestHelper.Time.Zone.named("America/New_York")
        let utc = TestHelper.Time.Zone.utc

        let result = newYork.convert(
            weekdays: [.sunday],
            hour: 2,
            minute: 30,
            to: utc,
            referenceDate: LocalConstant.marchReference
        )

        XCTAssertEqual(result, [.sunday])
    }

    func testConvertWeekdaysHandlesDSTFallBackOverlap() {
        let newYork = TestHelper.Time.Zone.named("America/New_York")
        let losAngeles = TestHelper.Time.Zone.named("America/Los_Angeles")

        let result = newYork.convert(
            weekdays: [.sunday],
            hour: 1,
            minute: 30,
            to: losAngeles,
            referenceDate: LocalConstant.dstFallWeekReference
        )

        XCTAssertEqual(result, [.saturday])
    }

    func testConvertWeekdaysDeduplicatesAndSortsResults() {
        let gmt = TestHelper.Time.Zone.named("GMT")
        let tokyo = TestHelper.Time.Zone.named("Asia/Tokyo")
        let weekdays: [Weekday] = [.monday, .monday, .sunday]

        let result = gmt.convert(weekdays: weekdays, hour: 9, minute: 0, to: tokyo, referenceDate: LocalConstant.baseline)

        XCTAssertEqual(result, [.sunday, .monday])
        XCTAssertEqual(result, result.sorted())
        XCTAssertEqual(Set(result).count, result.count)
    }
    
    func testConvertWeekdaysHandlesNonexistentTimesDuringDSTSpringForward() {
            let newYork = TestHelper.Time.Zone.named("America/New_York")
            let utc = TestHelper.Time.Zone.utc
            let weekdays: [Weekday] = [.sunday]

            let result = newYork.convert(
                weekdays: weekdays,
                hour: 2,
                minute: 30,
                to: utc,
                referenceDate: LocalConstant.dstSpringTransition
            )

            XCTAssertEqual(result, [.sunday])
        }

        func testConvertWeekdaysHandlesAmbiguousTimesDuringDSTFallBack() {
            let newYork = TestHelper.Time.Zone.named("America/New_York")
            let utc = TestHelper.Time.Zone.utc
            let weekdays: [Weekday] = [.sunday]

            let result = newYork.convert(
                weekdays: weekdays,
                hour: 1,
                minute: 30,
                to: utc,
                referenceDate: LocalConstant.dstFallTransition
            )

            XCTAssertEqual(result, [.sunday])
        }


    // MARK: - Day/Hour/Minute Conversion

    func testConvertDayHourMinuteReturnsOriginalWhenTimeZonesMatch() {
        let pst = TestHelper.Time.Zone.named("America/Los_Angeles")

        let result = pst.convert(day: 12, hour: 9, minute: 30, to: pst, referenceDate: LocalConstant.baseline)

        XCTAssertEqual(result.day, 12)
        XCTAssertEqual(result.hour, 9)
        XCTAssertEqual(result.minute, 30)
    }

    func testConvertDayHourMinuteClampsDayToMonthLength() {
        let pst = TestHelper.Time.Zone.named("America/Los_Angeles")
        let utc = TestHelper.Time.Zone.utc

        let result = pst.convert(day: 31, hour: 0, minute: 0, to: utc, referenceDate: LocalConstant.aprilReference)

        XCTAssertEqual(result.day, 30)
        XCTAssertEqual(result.hour, 7)
        XCTAssertEqual(result.minute, 0)
    }

    func testConvertDayHourMinuteClampsToFirstDayWhenProvidedDayIsZero() {
        let pst = TestHelper.Time.Zone.named("America/Los_Angeles")
        let utc = TestHelper.Time.Zone.named("Etc/UTC")

        let result = pst.convert(day: 0, hour: 8, minute: 15, to: utc, referenceDate: LocalConstant.aprilReference)

        XCTAssertEqual(result.day, 1)
        XCTAssertEqual(result.hour, 15)
        XCTAssertEqual(result.minute, 15)
    }

    func testConvertDayHourMinuteCrossesIntoNextMonth() {
        let pst = TestHelper.Time.Zone.named("America/Los_Angeles")
        let tokyo = TestHelper.Time.Zone.named("Asia/Tokyo")

        let result = pst.convert(day: 31, hour: 18, minute: 0, to: tokyo, referenceDate: LocalConstant.februaryReference)

        XCTAssertEqual(result.day, 1)
        XCTAssertEqual(result.hour, 11)
        XCTAssertEqual(result.minute, 0)
    }

    func testConvertDayHourMinuteCrossesIntoPreviousMonth() {
        let berlin = TestHelper.Time.Zone.named("Europe/Berlin")
        let newYork = TestHelper.Time.Zone.named("America/New_York")

        let result = berlin.convert(day: 1, hour: 0, minute: 30, to: newYork, referenceDate: LocalConstant.marchReference)

        XCTAssertEqual(result.day, 29)
        XCTAssertEqual(result.hour, 18)
        XCTAssertEqual(result.minute, 30)
    }

    func testConvertDayHourMinuteHandlesDSTSpringForward() {
        let newYork = TestHelper.Time.Zone.named("America/New_York")
        let utc = TestHelper.Time.Zone.utc

        let result = newYork.convert(day: 10, hour: 2, minute: 30, to: utc, referenceDate: LocalConstant.dstSpringReference)

        XCTAssertEqual(result.day, 10)
        XCTAssertEqual(result.hour, 7)
        XCTAssertEqual(result.minute, 30)
    }

    func testConvertDayHourMinuteHandlesDSTFallBack() {
        let newYork = TestHelper.Time.Zone.named("America/New_York")
        let utc = TestHelper.Time.Zone.named("Etc/UTC")

        let result = newYork.convert(day: 3, hour: 1, minute: 30, to: utc, referenceDate: LocalConstant.dstFallReference)

        XCTAssertEqual(result.day, 3)
        XCTAssertEqual(result.hour, 5)
        XCTAssertEqual(result.minute, 30)
    }

    func testConvertDayHourMinuteClampsNegativeDayToFirstDay() {
        let pst = TestHelper.Time.Zone.named("America/Los_Angeles")
        let utc = TestHelper.Time.Zone.utc

        let result = pst.convert(day: -5, hour: 9, minute: 45, to: utc, referenceDate: LocalConstant.aprilReference)

        XCTAssertEqual(result.day, 1)
        XCTAssertEqual(result.hour, 16)
        XCTAssertEqual(result.minute, 45)
    }

    // MARK: - Display Names and Caching

    func testDisplayNameAppendsCurrentSuffix() {
        let losAngeles = TestHelper.Time.Zone.named("America/Los_Angeles")

        let current = losAngeles.displayName(locale: LocalConstant.posixLocale, currentTimeZone: losAngeles, referenceDate: LocalConstant.summer)
        let other = losAngeles.displayName(locale: LocalConstant.posixLocale, currentTimeZone: TestHelper.Time.Zone.named("Asia/Tokyo"), referenceDate: LocalConstant.summer)

        XCTAssertTrue(current.hasSuffix(" (Current)"))
        XCTAssertFalse(other.hasSuffix(" (Current)"))
    }

    func testDisplayNameIncludesCityWhenGenericNameIsNotUnique() {
        let losAngeles = TestHelper.Time.Zone.named("America/Los_Angeles")

        let name = losAngeles.displayName(locale: LocalConstant.posixLocale, referenceDate: LocalConstant.summer)

        XCTAssertTrue(name.contains("Los Angeles"))
        XCTAssertTrue(name.contains("-07:00"))
    }

    func testDisplayNameReflectsReferenceDateOffsetChanges() {
        let losAngeles = TestHelper.Time.Zone.named("America/Los_Angeles")

        let winterName = losAngeles.displayName(locale: LocalConstant.posixLocale, referenceDate: LocalConstant.winter)
        let summerName = losAngeles.displayName(locale: LocalConstant.posixLocale, referenceDate: LocalConstant.summer)

        XCTAssertNotEqual(winterName, summerName)
        XCTAssertTrue(winterName.contains("-08:00"))
        XCTAssertTrue(summerName.contains("-07:00"))
    }

    func testDisplayNameOmitsCityWhenGenericNameIsUnique() {
        let bogota = TestHelper.Time.Zone.named("America/Bogota")

        let name = bogota.displayName(locale: LocalConstant.posixLocale, referenceDate: LocalConstant.summer)

        XCTAssertTrue(name.contains("Colombia Standard Time"))
        XCTAssertFalse(name.contains("("))
        XCTAssertTrue(name.contains("-05:00"))
    }

    func testDisplayNameUsesFallbackForGMTOffsetZones() {
        guard let fixed = TimeZone(secondsFromGMT: 4500) else {
            XCTFail("Failed to build custom GMT offset time zone")
            return
        }

        let name = fixed.displayName(locale: LocalConstant.posixLocale, referenceDate: LocalConstant.summer)

        XCTAssertTrue(name.contains("GMT"))
        XCTAssertTrue(name.contains("("))
        XCTAssertTrue(name.contains("+01:15"))
    }

    func testHoundUTCAlwaysRepresentsZeroOffset() {
        let utc = TimeZone.houndUTC

        XCTAssertEqual(utc.secondsFromGMT(), 0)
        XCTAssertEqual(utc.secondsFromGMT(for: LocalConstant.summer), 0)
    }

    func testTimeZoneFromReturnsNilForInvalidIdentifier() {
        XCTAssertNil(TimeZone.from("not_a_timezone"))
        XCTAssertNil(TimeZone.from(nil))
    }

    func testTimeZoneFromReturnsTimeZoneForValidIdentifier() {
        let result = TimeZone.from("America/New_York")

        XCTAssertNotNil(result)
        XCTAssertEqual(result?.identifier, "America/New_York")
    }

    func testHoundTimeZonesSortedByOffsetThenName() {
        let referenceDate = LocalConstant.dstSpringReference
        let locale = LocalConstant.posixLocale

        let zones = TimeZone.houndTimeZones(locale: locale, referenceDate: referenceDate)

        XCTAssertFalse(zones.isEmpty)

        var previousOffset: Int?
        var previousName: String?

        for zone in zones {
            let offset = zone.secondsFromGMT(for: referenceDate)
            let name = zone.displayName(locale: locale, referenceDate: referenceDate)

            if let lastOffset = previousOffset {
                XCTAssertGreaterThanOrEqual(offset, lastOffset)
                if offset == lastOffset, let lastName = previousName {
                    XCTAssertNotEqual(lastName.localizedCaseInsensitiveCompare(name), .orderedDescending)
                }
            }

            previousOffset = offset
            previousName = name
        }
    }

    func testIsHoundCachePrewarmedFalseForUnknownLocale() {
        let locale = makeUniqueLocale()

        XCTAssertFalse(TimeZone.isHoundCachePrewarmed(for: locale))
    }

    func testPrewarmHoundCachesMarksLocaleAsPrepared() {
        let uniqueLocale = makeUniqueLocale()

        XCTAssertFalse(TimeZone.isHoundCachePrewarmed(for: uniqueLocale))

        TimeZone.prewarmHoundCaches(for: uniqueLocale, referenceDate: LocalConstant.winter)

        XCTAssertTrue(TimeZone.isHoundCachePrewarmed(for: uniqueLocale))
        XCTAssertFalse(TimeZone.houndTimeZones(locale: uniqueLocale, referenceDate: LocalConstant.winter).isEmpty)
    }

    func testHoundTimeZonesCallPreparesCaches() {
        let uniqueLocale = makeUniqueLocale()

        XCTAssertFalse(TimeZone.isHoundCachePrewarmed(for: uniqueLocale))

        _ = TimeZone.houndTimeZones(locale: uniqueLocale, referenceDate: LocalConstant.summer)

        XCTAssertTrue(TimeZone.isHoundCachePrewarmed(for: uniqueLocale))
    }

    func testPrewarmHoundCachesUpdatesDefaultReferenceDateForAutoupdatingLocale() {
        let autoupdatingLocale = Locale.autoupdatingCurrent

        TimeZone.prewarmHoundCaches(for: autoupdatingLocale, referenceDate: LocalConstant.winter)

        let winterDefault = TimeZone.houndTimeZones(locale: autoupdatingLocale)
        let winterExplicit = TimeZone.houndTimeZones(locale: autoupdatingLocale, referenceDate: LocalConstant.winter)
        let newYork = TestHelper.Time.Zone.named("America/New_York")
        let winterDefaultName = newYork.displayName(locale: autoupdatingLocale)
        let winterExplicitName = newYork.displayName(locale: autoupdatingLocale, referenceDate: LocalConstant.winter)

        XCTAssertEqual(winterDefault, winterExplicit)
        XCTAssertEqual(winterDefaultName, winterExplicitName)

        TimeZone.prewarmHoundCaches(for: autoupdatingLocale, referenceDate: LocalConstant.summer)

        let summerDefault = TimeZone.houndTimeZones(locale: autoupdatingLocale)
        let summerExplicit = TimeZone.houndTimeZones(locale: autoupdatingLocale, referenceDate: LocalConstant.summer)
        let summerDefaultName = newYork.displayName(locale: autoupdatingLocale)
        let summerExplicitName = newYork.displayName(locale: autoupdatingLocale, referenceDate: LocalConstant.summer)

        XCTAssertEqual(summerDefault, summerExplicit)
        XCTAssertEqual(summerDefaultName, summerExplicitName)
        XCTAssertNotEqual(summerDefaultName, winterExplicitName)
    }

    func testPrewarmingDifferentLocaleDoesNotChangeAutoupdatingDefaultReferenceDate() {
        let autoupdatingLocale = Locale.autoupdatingCurrent

        TimeZone.prewarmHoundCaches(for: autoupdatingLocale, referenceDate: LocalConstant.winter)

        let baseline = TimeZone.houndTimeZones(locale: autoupdatingLocale)
        let expectedBaseline = TimeZone.houndTimeZones(locale: autoupdatingLocale, referenceDate: LocalConstant.winter)
        let losAngeles = TestHelper.Time.Zone.named("America/Los_Angeles")
        let baselineName = losAngeles.displayName(locale: autoupdatingLocale)
        let expectedBaselineName = losAngeles.displayName(locale: autoupdatingLocale, referenceDate: LocalConstant.winter)

        XCTAssertEqual(baseline, expectedBaseline)
        XCTAssertEqual(baselineName, expectedBaselineName)

        let uniqueLocale = makeUniqueLocale()

        TimeZone.prewarmHoundCaches(for: uniqueLocale, referenceDate: LocalConstant.summer)

        let afterPrewarm = TimeZone.houndTimeZones(locale: autoupdatingLocale)
        let afterPrewarmName = losAngeles.displayName(locale: autoupdatingLocale)

        XCTAssertEqual(afterPrewarm, expectedBaseline)
        XCTAssertEqual(afterPrewarmName, expectedBaselineName)
    }
    
    func testPrewarmingSameLocaleMaintainsCachedReferenceDateVariants() {
            let uniqueLocale = makeUniqueLocale()
            let newYork = TestHelper.Time.Zone.named("America/New_York")

            TimeZone.prewarmHoundCaches(for: uniqueLocale, referenceDate: LocalConstant.winter)
            let winterName = newYork.displayName(locale: uniqueLocale, referenceDate: LocalConstant.winter)

            TimeZone.prewarmHoundCaches(for: uniqueLocale, referenceDate: LocalConstant.summer)
            let summerName = newYork.displayName(locale: uniqueLocale, referenceDate: LocalConstant.summer)
            let winterNameAfterSummerPrewarm = newYork.displayName(locale: uniqueLocale, referenceDate: LocalConstant.winter)

            XCTAssertEqual(winterName, winterNameAfterSummerPrewarm)
            XCTAssertNotEqual(winterName, summerName)
            XCTAssertTrue(winterName.contains("-05:00"))
            XCTAssertTrue(summerName.contains("-04:00"))
        }

    func testClearHoundCachesResetsPreparedState() {
        let uniqueLocale = makeUniqueLocale()

        TimeZone.prewarmHoundCaches(for: uniqueLocale, referenceDate: LocalConstant.winter)

        XCTAssertTrue(TimeZone.isHoundCachePrewarmed(for: uniqueLocale))

        TimeZone.clearHoundCachesForTesting()

        XCTAssertFalse(TimeZone.isHoundCachePrewarmed(for: uniqueLocale))
    }

    // MARK: - Helpers

    private func makeUniqueLocale() -> Locale {
        Locale(identifier: "en_US_POSIX@tests=\(UUID().uuidString)")
    }

}
