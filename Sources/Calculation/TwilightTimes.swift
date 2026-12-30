//
//  TwilightTimes.swift
//  Adhan
//
//  Copyright © 2018 Batoul Apps. All rights reserved.
//
//  Permission is hereby granted, free of charge, to any person obtaining a copy
//  of this software and associated documentation files (the "Software"), to deal
//  in the Software without restriction, including without limitation the rights
//  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
//  copies of the Software, and to permit persons to whom the Software is
//  furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included in
//  all copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
//  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
//  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
//  THE SOFTWARE.
//

import Foundation

/// Calculates Fajr, Maghrib and Isha for a day. Fajr and Isha also have a time when the Sun doesn't go low enough
/// for their angles.
struct TwilightTimes {
    let sunrise: Date
    let sunset: Date

    /// Seconds from sunset to the next sunrise
    private let nightLength: TimeInterval
    private let year: Int
    private let dayOfYear: Int
    private let solarTime: SolarTime
    private let parameters: CalculationParameters

    /// nil when the Sun doesn't rise or set
    init?(solarTime: SolarTime, calculationParameters: CalculationParameters) {
        let cal: Calendar = .gregorianUTC
        let localDateComponents = solarTime.localDate
        guard let localDate = cal.date(from: localDateComponents),
            let year = localDateComponents.year,
            let dayOfYear = cal.ordinality(of: .day, in: .year, for: localDate) else {
            return nil
        }

        guard let sunriseComponents = solarTime.sunrise,
            let sunsetComponents = solarTime.sunset,
            let tomorrowSunriseComponents = solarTime.nextDay().sunrise,
            let sunrise = cal.date(from: sunriseComponents),
            let sunset = cal.date(from: sunsetComponents),
            let tomorrowSunrise = cal.date(from: tomorrowSunriseComponents) else {
            return nil
        }

        self.sunrise = sunrise
        self.sunset = sunset
        self.nightLength = tomorrowSunrise.timeIntervalSince(sunset)
        self.year = year
        self.dayOfYear = dayOfYear
        self.solarTime = solarTime
        self.parameters = calculationParameters
    }

    // MARK: Prayer times

    func fajr() -> Date {
        if parameters.method == .moonsightingCommittee {
            return moonsightingFajr()
        }

        let portion = parameters.nightPortions(using: solarTime.observer).fajr
        let earliestFajr = sunrise.addingTimeInterval(-portion * nightLength)
        return validFajr(fajrByAngle(), orEarliest: earliestFajr)
    }

    /// nil when the Sun doesn't reach the `maghribAngle`
    func maghrib() -> Date? {
        guard let maghribAngle = parameters.maghribAngle else {
            return sunset
        }

        guard let maghribByAngle = timeWhenSunIsBelowHorizon(by: maghribAngle, afterTransit: true) else {
            return nil
        }

        // An elevated observer can still see the Sun when it reaches a small angle
        return max(maghribByAngle, sunset)
    }

    func isha() -> Date {
        if parameters.ishaInterval > 0 {
            return sunset.addingTimeInterval(parameters.ishaInterval.timeInterval)
        }

        if parameters.method == .moonsightingCommittee {
            return moonsightingIsha()
        }

        let portion = parameters.nightPortions(using: solarTime.observer).isha
        let latestIsha = sunset.addingTimeInterval(portion * nightLength)
        return validIsha(ishaByAngle(), orLatest: latestIsha)
    }

    // MARK: Moonsighting Committee

    /* The earliest Fajr and latest Isha come from observations of twilight in each season, instead of a
       `HighLatitudeRule`. From 55° north or south, a seventh of the night replaces the angles. */

    private func moonsightingFajr() -> Date {
        let earliestFajr = Astronomical.seasonAdjustedMorningTwilight(
            latitude: solarTime.observer.latitude,
            day: dayOfYear,
            year: year,
            sunrise: sunrise)

        let fajr = usesSeventhOfTheNight ? fajrBySeventhOfTheNight() : fajrByAngle()
        return validFajr(fajr, orEarliest: earliestFajr)
    }

    private func moonsightingIsha() -> Date {
        let latestIsha = Astronomical.seasonAdjustedEveningTwilight(
            latitude: solarTime.observer.latitude,
            day: dayOfYear,
            year: year,
            sunset: sunset,
            shafaq: parameters.shafaq)

        let isha = usesSeventhOfTheNight ? ishaBySeventhOfTheNight() : ishaByAngle()
        return validIsha(isha, orLatest: latestIsha)
    }

    private var usesSeventhOfTheNight: Bool {
        return abs(solarTime.observer.latitude) >= 55
    }

    private func fajrBySeventhOfTheNight() -> Date {
        return sunrise.addingTimeInterval(-nightLength / 7)
    }

    private func ishaBySeventhOfTheNight() -> Date {
        return sunset.addingTimeInterval(nightLength / 7)
    }

    // MARK: Earliest Fajr and latest Isha

    /// Fajr, or the earliest allowed time if Fajr is missing, before that time or too close to sunrise
    private func validFajr(_ fajr: Date?, orEarliest earliest: Date) -> Date {
        guard let fajr, PrayerDay.hasMinimumGap(from: fajr, to: sunrise), fajr >= earliest else {
            return earliest
        }
        return fajr
    }

    /// Isha, or the latest allowed time if Isha is missing, after that time or too close to sunset
    private func validIsha(_ isha: Date?, orLatest latest: Date) -> Date {
        guard let isha, PrayerDay.hasMinimumGap(from: sunset, to: isha), isha <= latest else {
            return latest
        }
        return isha
    }

    // MARK: Times by angle

    private func fajrByAngle() -> Date? {
        return timeWhenSunIsBelowHorizon(by: parameters.fajrAngle, afterTransit: false)
    }

    private func ishaByAngle() -> Date? {
        return timeWhenSunIsBelowHorizon(by: parameters.ishaAngle, afterTransit: true)
    }

    /// nil when the Sun doesn't go that low
    private func timeWhenSunIsBelowHorizon(by degrees: Double, afterTransit: Bool) -> Date? {
        guard let components = solarTime.timeForSolarAngle(Angle(-degrees), afterTransit: afterTransit) else {
            return nil
        }
        return Calendar.gregorianUTC.date(from: components)
    }
}
