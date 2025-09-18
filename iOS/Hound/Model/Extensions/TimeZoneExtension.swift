//
//  TimeZoneExtension.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/24/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

// TODO WRITE TESTS FOR TZ CACHING

extension TimeZone {
    // Prevent repetitive recalculation of these static properties by caching them
    private enum Cache {
        struct SortedCache {
            let timeZones: [TimeZone]
            let displayNames: [String: String]
        }

        struct LocaleCacheKey: Hashable {
            let localeIdentifier: String
        }

        struct LocaleCache {
            private static let offsetLocale = Locale(identifier: "en_US_POSIX")

            struct TimeZoneInfo {
                let timeZone: TimeZone
                let identifier: String
                let genericName: String
                let cityName: String
            }

            struct DisplayInfo {
                let genericName: String
                let cityName: String
                let includeCity: Bool
            }

            let locale: Locale
            let timeZones: [TimeZone]
            let displayInfos: [String: DisplayInfo]

            static func build(locale: Locale) -> LocaleCache {
                let knownIdentifiers = TimeZone.knownTimeZoneIdentifiers
                var infos: [TimeZoneInfo] = []
                infos.reserveCapacity(knownIdentifiers.count)
                var genericCounts: [String: Int] = [:]

                for identifier in knownIdentifiers {
                    guard let timeZone = TimeZone(identifier: identifier) else { continue }

                    let genericName = timeZone.localizedName(for: .generic, locale: locale) ?? identifier
                    let cityName = identifier
                        .components(separatedBy: "/")
                        .last?
                        .replacingOccurrences(of: "_", with: " ") ?? identifier
                    let info = TimeZoneInfo(
                        timeZone: timeZone,
                        identifier: identifier,
                        genericName: genericName,
                        cityName: cityName
                    )
                    infos.append(info)
                    genericCounts[genericName, default: 0] += 1
                }

                var displayInfos: [String: DisplayInfo] = [:]
                displayInfos.reserveCapacity(infos.count)

                for info in infos {
                    let needsCity = (genericCounts[info.genericName] ?? 0) > 1
                    displayInfos[info.identifier] = DisplayInfo(
                        genericName: info.genericName,
                        cityName: info.cityName,
                        includeCity: needsCity
                    )
                }

                return LocaleCache(
                    locale: locale,
                    timeZones: infos.map(\.timeZone),
                    displayInfos: displayInfos
                )
            }

            func buildSortedCache(referenceDate: Date) -> SortedCache {
                guard timeZones.isEmpty == false else {
                    return SortedCache(timeZones: [], displayNames: [:])
                }

                var offsets: [String: Int] = [:]
                offsets.reserveCapacity(timeZones.count)
                var names: [String: String] = [:]
                names.reserveCapacity(timeZones.count)

                for timeZone in timeZones {
                    let offsetSeconds = timeZone.secondsFromGMT(for: referenceDate)
                    offsets[timeZone.identifier] = offsetSeconds
                    names[timeZone.identifier] = displayName(for: timeZone, offsetSeconds: offsetSeconds)
                }

                let sortedZones = timeZones.sorted { lhs, rhs in
                    let lhsOffset = offsets[lhs.identifier] ?? 0
                    let rhsOffset = offsets[rhs.identifier] ?? 0

                    if lhsOffset != rhsOffset {
                        return lhsOffset < rhsOffset
                    }

                    let lhsName = names[lhs.identifier] ?? lhs.identifier
                    let rhsName = names[rhs.identifier] ?? rhs.identifier
                    return lhsName.localizedCaseInsensitiveCompare(rhsName) == .orderedAscending
                }

                return SortedCache(
                    timeZones: sortedZones,
                    displayNames: names
                )
            }

            func displayName(for timeZone: TimeZone, referenceDate: Date) -> String {
                let offsetSeconds = timeZone.secondsFromGMT(for: referenceDate)
                return displayName(for: timeZone, offsetSeconds: offsetSeconds)
            }

            private func displayName(for timeZone: TimeZone, offsetSeconds: Int) -> String {
                if let info = displayInfos[timeZone.identifier] {
                    return LocaleCache.makeDisplayName(
                        genericName: info.genericName,
                        cityName: info.cityName,
                        includeCity: info.includeCity,
                        offsetSeconds: offsetSeconds
                    )
                }

                return LocaleCache.fallbackDisplayName(
                    for: timeZone,
                    locale: locale,
                    offsetSeconds: offsetSeconds
                )
            }

            static func makeDisplayName(genericName: String, cityName: String, includeCity: Bool, offsetSeconds: Int) -> String {
                let offsetString = offsetString(for: offsetSeconds)

                if includeCity {
                    return "\(genericName) (\(cityName)) \(offsetString)"
                }
                else {
                    return "\(genericName) \(offsetString)"
                }
            }

            private static func offsetString(for seconds: Int) -> String {
                let absSeconds = abs(seconds)
                let hours = absSeconds / 3600
                let minutes = (absSeconds % 3600) / 60
                let sign = seconds >= 0 ? "+" : "-"
                return String(format: "%@%02d:%02d", locale: offsetLocale, sign, hours, minutes)
            }

            static func fallbackDisplayName(for timeZone: TimeZone, locale: Locale, offsetSeconds: Int) -> String {
                let genericName = timeZone.localizedName(for: .generic, locale: locale) ?? timeZone.identifier
                let cityName = timeZone.identifier
                    .components(separatedBy: "/")
                    .last?
                    .replacingOccurrences(of: "_", with: " ") ?? timeZone.identifier

                return makeDisplayName(
                    genericName: genericName,
                    cityName: cityName,
                    includeCity: true,
                    offsetSeconds: offsetSeconds
                )
            }
        }

        private static var localeCaches: [LocaleCacheKey: LocaleCache] = [:]
        private static var sortedTimeZoneCaches: [LocaleCacheKey: [Date: SortedCache]] = [:]
        private static let cacheLock = NSLock()
        private static var defaultReferenceDateStorage = Date()

        static func cache(for locale: Locale) -> LocaleCache {
            let key = LocaleCacheKey(localeIdentifier: locale.identifier)

            cacheLock.lock()
            if let cached = localeCaches[key] {
                cacheLock.unlock()
                return cached
            }
            cacheLock.unlock()

            let builtCache = LocaleCache.build(locale: locale)

            cacheLock.lock()
            if let cached = localeCaches[key] {
                cacheLock.unlock()
                return cached
            }
            localeCaches[key] = builtCache
            cacheLock.unlock()
            return builtCache
        }

        static func baseDisplayName(for timeZone: TimeZone, locale: Locale, referenceDate: Date) -> String {
            let localeKey = LocaleCacheKey(localeIdentifier: locale.identifier)
            let sortedCache = sortedCache(for: locale, localeKey: localeKey, referenceDate: referenceDate)
            if let cachedName = sortedCache.displayNames[timeZone.identifier] {
                return cachedName
            }

            return cache(for: locale).displayName(for: timeZone, referenceDate: referenceDate)
        }

        static func sortedTimeZones(for locale: Locale, referenceDate: Date) -> [TimeZone] {
            let localeKey = LocaleCacheKey(localeIdentifier: locale.identifier)
            return sortedCache(for: locale, localeKey: localeKey, referenceDate: referenceDate).timeZones
        }

        private static func sortedCache(for locale: Locale, localeKey: LocaleCacheKey, referenceDate: Date) -> SortedCache {
            cacheLock.lock()
            if let cached = sortedTimeZoneCaches[localeKey]?[referenceDate] {
                cacheLock.unlock()
                return cached
            }
            cacheLock.unlock()

            let localeCache = cache(for: locale)
            let builtCache = localeCache.buildSortedCache(referenceDate: referenceDate)

            cacheLock.lock()
            var localeSortedCaches = sortedTimeZoneCaches[localeKey] ?? [:]
            if let cached = localeSortedCaches[referenceDate] {
                cacheLock.unlock()
                return cached
            }
            localeSortedCaches[referenceDate] = builtCache
            sortedTimeZoneCaches[localeKey] = localeSortedCaches
            cacheLock.unlock()
            return builtCache
        }

        static func isCachePrepared(for locale: Locale) -> Bool {
            let key = LocaleCacheKey(localeIdentifier: locale.identifier)

            cacheLock.lock()
            defer { cacheLock.unlock() }

            guard localeCaches[key] != nil else {
                return false
            }

            guard let sortedCaches = sortedTimeZoneCaches[key] else {
                return false
            }

            return sortedCaches.values.contains { cached in
                cached.timeZones.isEmpty == false
            }
        }

        static var defaultReferenceDate: Date {
            cacheLock.lock()
            let referenceDate = defaultReferenceDateStorage
            cacheLock.unlock()
            return referenceDate
        }

        static func updateDefaultReferenceDate(_ referenceDate: Date, locale: Locale) {
        if locale.identifier == Locale.autoupdatingCurrent.identifier {
            cacheLock.lock()
            defaultReferenceDateStorage = referenceDate
            cacheLock.unlock()
        }
    }

        #if DEBUG
            static func clearCaches() {
                cacheLock.lock()
                localeCaches.removeAll()
                sortedTimeZoneCaches.removeAll()
                defaultReferenceDateStorage = Date()
                cacheLock.unlock()
            }
        #endif
    }

    static var houndTimeZones: [TimeZone] {
        houndTimeZones(locale: .autoupdatingCurrent)
    }

    static func houndTimeZones(locale: Locale, referenceDate: Date = Cache.defaultReferenceDate) -> [TimeZone] {
        Cache.sortedTimeZones(for: locale, referenceDate: referenceDate)
    }

    /// A stable GMT/UTC timezone without force unwrapping.
    static var houndUTC: TimeZone {
        TimeZone(secondsFromGMT: 0) ?? TimeZone(abbreviation: "UTC") ?? .current
    }

    func displayName(currentTimeZone: TimeZone? = nil) -> String {
        displayName(
            locale: .autoupdatingCurrent,
            currentTimeZone: currentTimeZone,
            referenceDate: Cache.defaultReferenceDate
        )
    }

    func displayName(locale: Locale, currentTimeZone: TimeZone? = nil, referenceDate: Date = Cache.defaultReferenceDate) -> String {
        let baseName = Cache.baseDisplayName(for: self, locale: locale, referenceDate: referenceDate)
        let currentSuffix = (identifier == currentTimeZone?.identifier) ? " (Current)" : ""
        return baseName + currentSuffix
    }

    /// Precomputes the localized caches used by `houndTimeZones` and `displayName` on a background thread.
    static func prewarmHoundCaches(for locale: Locale = .autoupdatingCurrent, referenceDate: Date = Date()) {
        Cache.updateDefaultReferenceDate(referenceDate, locale: locale)
        _ = Cache.sortedTimeZones(for: locale, referenceDate: referenceDate)
    }

    static func isHoundCachePrewarmed(for locale: Locale) -> Bool {
        Cache.isCachePrepared(for: locale)
    }

    #if DEBUG
        static func clearHoundCachesForTesting() {
            Cache.clearCaches()
        }
    #endif

    // MARK: - Time Zone Constructions

    /// Creates a TimeZone from an identifier string, or returns nil if the string is invalid or nil.
    static func from(_ str: String?) -> TimeZone? {
        guard let str = str else { return nil }
        return TimeZone(identifier: str)
    }

    // MARK: - Conversions

    /// Converts a (hour, minute) in this time zone to the same wall time in a target time zone, for display.
    /// Always uses a fixed reference date (2000-01-01) to avoid DST edge cases.
    func convert(hour: Int, minute: Int, to destinationTimeZone: TimeZone, referenceDate: Date) -> (hour: Int, minute: Int) {
        guard self != destinationTimeZone else {
            return (hour, minute)
        }
        let sourceCalendar = Calendar.fromZone(self)
        var components = sourceCalendar.dateComponents([.year, .month, .day], from: referenceDate)
        components.hour = hour
        components.minute = minute
        components.second = 0

        guard let dateInSource = sourceCalendar.date(from: components) else {
            return (hour, minute)
        }

        let destCalendar = Calendar.fromZone(destinationTimeZone)
        let targetComponents = destCalendar.dateComponents([.hour, .minute], from: dateInSource)
        return (targetComponents.hour ?? hour, targetComponents.minute ?? minute)
    }

    /// Converts a list of weekdays (from this time zone) to their equivalents in the target time zone, for a given hour/minute.
    /// Always uses a fixed reference week (starting 2000-01-02) to ensure the weekday value is deterministic.
    func convert(weekdays: [Weekday], hour: Int, minute: Int, to destinationTimeZone: TimeZone, referenceDate: Date) -> [Weekday] {
        guard self != destinationTimeZone else {
            return weekdays // No conversion needed
        }
        guard weekdays.isEmpty == false else {
            return []
        }
        var targetWeekdays = Set<Weekday>()
        let sourceCalendar = Calendar.fromZone(self)
        let destCalendar = Calendar.fromZone(destinationTimeZone)

        let referenceSunday = sourceCalendar.nextDate(
            after: referenceDate,
            matching: DateComponents(weekday: 1), // 1 = Sunday in Foundation
            matchingPolicy: .nextTime,
            direction: .backward
        ) ?? referenceDate

        for weekday in weekdays {
            // Compute the offset from Sunday to the target weekday
            let offset = (weekday.rawValue - 1) // 1=Sunday, 2=Monday, etc.
            guard let dateForWeekday = sourceCalendar.date(byAdding: .day, value: offset, to: referenceSunday) else { continue }

            var components = sourceCalendar.dateComponents([.year, .month, .day], from: dateForWeekday)
            components.hour = hour
            components.minute = minute
            components.second = 0

            guard let dateInSource = sourceCalendar.date(from: components) else { continue }
            let targetComponents = destCalendar.dateComponents([.weekday], from: dateInSource)
            if let targetWeekdayValue = targetComponents.weekday,
               let targetWeekday = Weekday(rawValue: targetWeekdayValue) {
                targetWeekdays.insert(targetWeekday)
            }
        }
        return Array(targetWeekdays).sorted()
    }

    /// Converts a day-of-month/hour/minute from this (zoned/source) time zone into the destination time zone,
    /// including roll-under for months with fewer days, and proper handling of DST/cross-midnight transitions.
    /// - Parameters:
    ///   - day: The user-selected day of the month in the source time zone (1-31)
    ///   - hour: User-selected hour in source time zone
    ///   - minute: User-selected minute in source time zone
    ///   - destinationTimeZone: The tz to display for the user
    ///   - referenceDate: Any date in the desired month (typically next execution date or today)
    /// - Returns: (day, hour, minute) in the destination time zone, after all corrections.
    func convert(
        day: Int,
        hour: Int,
        minute: Int,
        to destinationTimeZone: TimeZone,
        referenceDate: Date
    ) -> (day: Int, hour: Int, minute: Int) {
        guard self != destinationTimeZone else {
            return (day, hour, minute) // No conversion needed
        }
        let sourceCalendar = Calendar.fromZone(self)

        // Clamp day to last valid day in zoned (source) time zone for month of referenceDate
        let daysInMonthSource = sourceCalendar.range(of: .day, in: .month, for: referenceDate, in: self)?.count ?? day
        let clampedDay = max(1, min(day, daysInMonthSource))

        // Build the source (zoned) date
        var components = sourceCalendar.dateComponents([.year, .month], from: referenceDate)
        components.day = clampedDay
        components.hour = hour
        components.minute = minute
        components.second = 0

        guard let sourceDate = sourceCalendar.date(from: components) else {
            // Defensive: fallback if we can't create a date
            return (clampedDay, hour, minute)
        }

        let destinationCalendar = Calendar.fromZone(destinationTimeZone)

        // Convert date to destination tz and get day/hour/minute in target tz
        let destComponents = destinationCalendar.dateComponents([.day, .hour, .minute], from: sourceDate)

        // Clamp day to last day of month in dest time zone
        let daysInDestMonth = destinationCalendar.range(of: .day, in: .month, for: sourceDate)?.count ?? (destComponents.day ?? clampedDay)

        let destDay = max(1, min(destComponents.day ?? clampedDay, daysInDestMonth))
        let destHour = destComponents.hour ?? hour
        let destMinute = destComponents.minute ?? minute
        return (destDay, destHour, destMinute)
    }
}
