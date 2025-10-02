//
//  CalendarExtension.swift
//  Hound
//
//  Created by Jonathan Xakellis on 8/23/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

extension Calendar {
    func range(of component: Calendar.Component, in larger: Calendar.Component, for date: Date, in timeZone: TimeZone) -> Range<Int>? {
        var calendar = self
        calendar.timeZone = timeZone
        return calendar.range(of: component, in: larger, for: date)
    }

    static func fromZone(_ timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }

    static var user: Calendar {
        return Calendar.fromZone(UserConfiguration.timeZone)
    }

    /// Calendar fixed to the app's preferred GMT/UTC time zone.
    static var houndUTC: Calendar {
        return Calendar.fromZone(TimeZone.houndUTC)
    }

    func startOfWeek(for date: Date, firstWeekday: Int) -> Date {
        var calendar = self
        calendar.firstWeekday = firstWeekday
        calendar.minimumDaysInFirstWeek = 1

        let normalizedReference = calendar.startOfDay(for: date)
        let weekday = calendar.component(.weekday, from: normalizedReference)
        let distance = (weekday - firstWeekday + 7) % 7
        return calendar.date(byAdding: .day, value: -distance, to: normalizedReference) ?? normalizedReference
    }
}
