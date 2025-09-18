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
        static let dstSpringTransition = TestHelper.Time.Date.iso8601("2024-03-10T12:00:00Z")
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
        let expected = expectedHourMinuteConversion(from: india, to: utc, hour: 9, minute: 0, reference: LocalConstant.baseline)

        XCTAssertEqual(result.hour, expected.hour)
        XCTAssertEqual(result.minute, expected.minute)
    }

    func testConvertHourMinuteCrossesDayForward() {
        let pst = TestHelper.Time.Zone.named("America/Los_Angeles")
        let tokyo = TestHelper.Time.Zone.named("Asia/Tokyo")

        let result = pst.convert(hour: 18, minute: 45, to: tokyo, referenceDate: LocalConstant.baseline)
        let expected = expectedHourMinuteConversion(from: pst, to: tokyo, hour: 18, minute: 45, reference: LocalConstant.baseline)

        XCTAssertEqual(result.hour, expected.hour)
        XCTAssertEqual(result.minute, expected.minute)
    }

    func testConvertHourMinuteCrossesDayBackward() {
        let tokyo = TestHelper.Time.Zone.named("Asia/Tokyo")
        let pst = TestHelper.Time.Zone.named("America/Los_Angeles")

        let result = tokyo.convert(hour: 5, minute: 15, to: pst, referenceDate: LocalConstant.baseline)
        let expected = expectedHourMinuteConversion(from: tokyo, to: pst, hour: 5, minute: 15, reference: LocalConstant.baseline)

        XCTAssertEqual(result.hour, expected.hour)
        XCTAssertEqual(result.minute, expected.minute)
    }

    func testConvertHourMinuteUsesReferenceDateForDST() {
        let newYork = TestHelper.Time.Zone.named("America/New_York")
        let sydney = TestHelper.Time.Zone.named("Australia/Sydney")

        let winter = newYork.convert(hour: 20, minute: 0, to: sydney, referenceDate: LocalConstant.winter)
        let summer = newYork.convert(hour: 20, minute: 0, to: sydney, referenceDate: LocalConstant.summer)
        let expectedWinter = expectedHourMinuteConversion(from: newYork, to: sydney, hour: 20, minute: 0, reference: LocalConstant.winter)
        let expectedSummer = expectedHourMinuteConversion(from: newYork, to: sydney, hour: 20, minute: 0, reference: LocalConstant.summer)

        XCTAssertEqual(winter.hour, expectedWinter.hour)
        XCTAssertEqual(summer.hour, expectedSummer.hour)
        XCTAssertNotEqual(winter.hour, summer.hour)
    }

    func testConvertHourMinuteNormalizesNonexistentSourceTime() {
        let newYork = TestHelper.Time.Zone.named("America/New_York")
        let utc = TestHelper.Time.Zone.utc

        let result = newYork.convert(hour: 2, minute: 30, to: utc, referenceDate: LocalConstant.dstSpringTransition)

        let expected = expectedHourMinuteConversion(
            from: newYork,
            to: utc,
            hour: 2,
            minute: 30,
            reference: LocalConstant.dstSpringTransition
        )

        XCTAssertEqual(result.hour, expected.hour)
        XCTAssertEqual(result.minute, expected.minute)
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
        let expected = expectedWeekdayConversion(from: pst, to: utc, weekdays: [.saturday], hour: 23, minute: 30, reference: LocalConstant.baseline)

        XCTAssertEqual(result, expected)
    }

    func testConvertWeekdaysCrossesMidnightBackward() {
        let tokyo = TestHelper.Time.Zone.named("Asia/Tokyo")
        let pst = TestHelper.Time.Zone.named("America/Los_Angeles")

        let result = tokyo.convert(weekdays: [.monday, .wednesday], hour: 2, minute: 0, to: pst, referenceDate: LocalConstant.baseline)
        let expected = expectedWeekdayConversion(from: tokyo, to: pst, weekdays: [.monday, .wednesday], hour: 2, minute: 0, reference: LocalConstant.baseline)

        XCTAssertEqual(result, expected)
    }

    func testConvertWeekdaysDeduplicatesAndSortsResults() {
        let gmt = TestHelper.Time.Zone.named("GMT")
        let tokyo = TestHelper.Time.Zone.named("Asia/Tokyo")
        let weekdays: [Weekday] = [.monday, .monday, .sunday]

        let result = gmt.convert(weekdays: weekdays, hour: 9, minute: 0, to: tokyo, referenceDate: LocalConstant.baseline)
        let expected = expectedWeekdayConversion(from: gmt, to: tokyo, weekdays: weekdays, hour: 9, minute: 0, reference: LocalConstant.baseline)

        XCTAssertEqual(result, expected)
        XCTAssertEqual(result, result.sorted())
        XCTAssertEqual(Set(result).count, result.count)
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
        let expected = expectedDayHourMinuteConversion(from: pst, to: utc, day: 31, hour: 0, minute: 0, reference: LocalConstant.aprilReference)

        XCTAssertEqual(result.day, expected.day)
        XCTAssertEqual(result.hour, expected.hour)
        XCTAssertEqual(result.minute, expected.minute)
    }

    func testConvertDayHourMinuteClampsToFirstDayWhenProvidedDayIsZero() {
        let pst = TestHelper.Time.Zone.named("America/Los_Angeles")
        let utc = TestHelper.Time.Zone.named("Etc/UTC")

        let result = pst.convert(day: 0, hour: 8, minute: 15, to: utc, referenceDate: LocalConstant.aprilReference)
        let expected = expectedDayHourMinuteConversion(from: pst, to: utc, day: 0, hour: 8, minute: 15, reference: LocalConstant.aprilReference)

        XCTAssertEqual(result.day, expected.day)
        XCTAssertEqual(result.hour, expected.hour)
        XCTAssertEqual(result.minute, expected.minute)
    }

    func testConvertDayHourMinuteCrossesIntoNextMonth() {
        let pst = TestHelper.Time.Zone.named("America/Los_Angeles")
        let tokyo = TestHelper.Time.Zone.named("Asia/Tokyo")

        let result = pst.convert(day: 31, hour: 18, minute: 0, to: tokyo, referenceDate: LocalConstant.februaryReference)
        let expected = expectedDayHourMinuteConversion(from: pst, to: tokyo, day: 31, hour: 18, minute: 0, reference: LocalConstant.februaryReference)

        XCTAssertEqual(result.day, expected.day)
        XCTAssertEqual(result.hour, expected.hour)
        XCTAssertEqual(result.minute, expected.minute)
    }

    func testConvertDayHourMinuteCrossesIntoPreviousMonth() {
        let berlin = TestHelper.Time.Zone.named("Europe/Berlin")
        let newYork = TestHelper.Time.Zone.named("America/New_York")

        let result = berlin.convert(day: 1, hour: 0, minute: 30, to: newYork, referenceDate: LocalConstant.marchReference)
        let expected = expectedDayHourMinuteConversion(from: berlin, to: newYork, day: 1, hour: 0, minute: 30, reference: LocalConstant.marchReference)

        XCTAssertEqual(result.day, expected.day)
        XCTAssertEqual(result.hour, expected.hour)
        XCTAssertEqual(result.minute, expected.minute)
    }

    func testConvertDayHourMinuteHandlesDSTSpringForward() {
        let newYork = TestHelper.Time.Zone.named("America/New_York")
        let utc = TestHelper.Time.Zone.utc

        let result = newYork.convert(day: 10, hour: 2, minute: 30, to: utc, referenceDate: LocalConstant.dstSpringReference)
        let expected = expectedDayHourMinuteConversion(from: newYork, to: utc, day: 10, hour: 2, minute: 30, reference: LocalConstant.dstSpringReference)

        XCTAssertEqual(result.day, expected.day)
        XCTAssertEqual(result.hour, expected.hour)
        XCTAssertEqual(result.minute, expected.minute)
    }

    func testConvertDayHourMinuteHandlesDSTFallBack() {
        let newYork = TestHelper.Time.Zone.named("America/New_York")
        let utc = TestHelper.Time.Zone.named("Etc/UTC")

        let result = newYork.convert(day: 3, hour: 1, minute: 30, to: utc, referenceDate: LocalConstant.dstFallReference)
        let expected = expectedDayHourMinuteConversion(from: newYork, to: utc, day: 3, hour: 1, minute: 30, reference: LocalConstant.dstFallReference)

        XCTAssertEqual(result.day, expected.day)
        XCTAssertEqual(result.hour, expected.hour)
        XCTAssertEqual(result.minute, expected.minute)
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

    func testDisplayNameOmitsCityWhenGenericNameIsUnique() {
        let kolkata = TestHelper.Time.Zone.named("Asia/Kolkata")

        let name = kolkata.displayName(locale: LocalConstant.posixLocale, referenceDate: LocalConstant.summer)

        XCTAssertFalse(name.contains("("))
        XCTAssertTrue(name.contains("+05:30"))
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

    private func expectedHourMinuteConversion(from source: TimeZone, to destination: TimeZone, hour: Int, minute: Int, reference: Date) -> (hour: Int, minute: Int) {
        guard source != destination else {
            return (hour, minute)
        }

        let sourceCalendar = Calendar.fromZone(source)
        var components = sourceCalendar.dateComponents([.year, .month, .day], from: reference)
        components.hour = hour
        components.minute = minute
        components.second = 0

        guard let date = sourceCalendar.date(from: components) else {
            XCTFail("Failed to build source date for conversion")
            return (hour, minute)
        }

        let destinationCalendar = Calendar.fromZone(destination)
        let destinationComponents = destinationCalendar.dateComponents([.hour, .minute], from: date)

        return (
            destinationComponents.hour ?? hour,
            destinationComponents.minute ?? minute
        )
    }

    private func expectedWeekdayConversion(from source: TimeZone, to destination: TimeZone, weekdays: [Weekday], hour: Int, minute: Int, reference: Date) -> [Weekday] {
        guard source != destination else {
            return weekdays
        }
        guard weekdays.isEmpty == false else {
            return []
        }

        var results = Set<Weekday>()
        let sourceCalendar = Calendar.fromZone(source)
        let destinationCalendar = Calendar.fromZone(destination)
        let referenceSunday = sourceCalendar.nextDate(
            after: reference,
            matching: DateComponents(weekday: 1),
            matchingPolicy: .nextTime,
            direction: .backward
        ) ?? reference

        for weekday in weekdays {
            let offset = weekday.rawValue - 1
            guard let baseDate = sourceCalendar.date(byAdding: .day, value: offset, to: referenceSunday) else {
                continue
            }

            var components = sourceCalendar.dateComponents([.year, .month, .day], from: baseDate)
            components.hour = hour
            components.minute = minute
            components.second = 0

            guard let sourceDate = sourceCalendar.date(from: components) else {
                continue
            }

            let destinationComponents = destinationCalendar.dateComponents([.weekday], from: sourceDate)
            if let resolvedWeekday = destinationComponents.weekday, let mapped = Weekday(rawValue: resolvedWeekday) {
                results.insert(mapped)
            }
        }

        return Array(results).sorted()
    }

    private func expectedDayHourMinuteConversion(from source: TimeZone, to destination: TimeZone, day: Int, hour: Int, minute: Int, reference: Date) -> (day: Int, hour: Int, minute: Int) {
        guard source != destination else {
            return (day, hour, minute)
        }

        let sourceCalendar = Calendar.fromZone(source)
        let daysInMonth = sourceCalendar.range(of: .day, in: .month, for: reference, in: source)?.count ?? day
        let clampedDay = max(1, min(day, daysInMonth))

        var components = sourceCalendar.dateComponents([.year, .month], from: reference)
        components.day = clampedDay
        components.hour = hour
        components.minute = minute
        components.second = 0

        guard let sourceDate = sourceCalendar.date(from: components) else {
            XCTFail("Failed to build source date for day conversion")
            return (clampedDay, hour, minute)
        }

        let destinationCalendar = Calendar.fromZone(destination)
        let destinationComponents = destinationCalendar.dateComponents([.day, .hour, .minute], from: sourceDate)
        let daysInDestinationMonth = destinationCalendar.range(of: .day, in: .month, for: sourceDate)?.count ?? (destinationComponents.day ?? clampedDay)
        let resolvedDay = max(1, min(destinationComponents.day ?? clampedDay, daysInDestinationMonth))

        return (
            resolvedDay,
            destinationComponents.hour ?? hour,
            destinationComponents.minute ?? minute
        )
    }
}
