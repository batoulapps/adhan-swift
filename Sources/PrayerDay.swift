//
//  PrayerDay.swift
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

/// Prayer times computed for a single solar day, with no awareness of polar
/// circle resolution.
struct PrayerDay: Equatable {
    let fajr: Date
    let sunrise: Date
    let dhuhr: Date
    let asr: Date
    let maghrib: Date
    let isha: Date

    static let minimumPrayerGap: TimeInterval = 5 * 60

    static func hasMinimumGap(from first: Date?, to second: Date?) -> Bool {
        guard let first, let second else {
            return false
        }

        return second.timeIntervalSince(first) >= minimumPrayerGap
    }

    private var isValid: Bool {
        Self.hasMinimumGap(from: fajr, to: sunrise) &&
            Self.hasMinimumGap(from: sunrise, to: dhuhr) &&
            Self.hasMinimumGap(from: dhuhr, to: asr) &&
            Self.hasMinimumGap(from: asr, to: maghrib) &&
            Self.hasMinimumGap(from: maghrib, to: isha)
    }

    init?(fajr: Date, sunrise: Date, dhuhr: Date, asr: Date, maghrib: Date, isha: Date) {
        self.fajr = fajr
        self.sunrise = sunrise
        self.dhuhr = dhuhr
        self.asr = asr
        self.maghrib = maghrib
        self.isha = isha

        guard isValid else {
            return nil
        }
    }

    /// Computes a single day's times with method adjustments and rounding.
    /// Custom adjustments are applied after polar circle resolution.
    init?(solarTime: SolarTime, calculationParameters: CalculationParameters) {
        guard let twilight = TwilightTimes(solarTime: solarTime, calculationParameters: calculationParameters),
            let dhuhr = Calendar.gregorianUTC.date(from: solarTime.transit),
            let asrComponents = solarTime.afternoon(shadowLength: calculationParameters.madhab.shadowLength),
            let asr = Calendar.gregorianUTC.date(from: asrComponents) else {
            return nil
        }

        self.init(
            fajr: twilight.fajr,
            sunrise: twilight.sunrise,
            dhuhr: dhuhr,
            asr: asr,
            maghrib: twilight.maghrib,
            isha: twilight.isha,
            calculationParameters: calculationParameters)
    }

    /// Applies the method adjustments and rounding to calculated times
    private init?(fajr: Date, sunrise: Date, dhuhr: Date, asr: Date, maghrib: Date, isha: Date, calculationParameters: CalculationParameters) {
        let offsets = calculationParameters.methodAdjustments
        let rounding = calculationParameters.rounding
        self.init(
            fajr: fajr.adjusted(by: offsets.fajr, rounding: rounding),
            sunrise: sunrise.adjusted(by: offsets.sunrise, rounding: rounding),
            dhuhr: dhuhr.adjusted(by: offsets.dhuhr, rounding: rounding),
            asr: asr.adjusted(by: offsets.asr, rounding: rounding),
            maghrib: maghrib.adjusted(by: offsets.maghrib, rounding: rounding),
            isha: isha.adjusted(by: offsets.isha, rounding: rounding))
    }

    func addingCustomOffsets(_ offsets: PrayerAdjustments) -> PrayerDay? {
        return PrayerDay(
            fajr: fajr.addingTimeInterval(offsets.fajr.timeInterval),
            sunrise: sunrise.addingTimeInterval(offsets.sunrise.timeInterval),
            dhuhr: dhuhr.addingTimeInterval(offsets.dhuhr.timeInterval),
            asr: asr.addingTimeInterval(offsets.asr.timeInterval),
            maghrib: maghrib.addingTimeInterval(offsets.maghrib.timeInterval),
            isha: isha.addingTimeInterval(offsets.isha.timeInterval))
    }

    /// Shifts every time by a whole number of calendar days. Used to relabel a polar
    /// circle resolved result onto the originally requested date.
    func shifted(byDays days: Int) -> PrayerDay? {
        guard days != 0 else {
            return self
        }

        let cal: Calendar = .gregorianUTC
        guard let fajr = cal.date(byAdding: .day, value: days, to: fajr),
            let sunrise = cal.date(byAdding: .day, value: days, to: sunrise),
            let dhuhr = cal.date(byAdding: .day, value: days, to: dhuhr),
            let asr = cal.date(byAdding: .day, value: days, to: asr),
            let maghrib = cal.date(byAdding: .day, value: days, to: maghrib),
            let isha = cal.date(byAdding: .day, value: days, to: isha) else {
            return nil
        }

        return PrayerDay(fajr: fajr, sunrise: sunrise, dhuhr: dhuhr, asr: asr, maghrib: maghrib, isha: isha)
    }
}

/// Calculates Fajr, Maghrib and Isha from how far the Sun is below the horizon, with limits for when
/// it doesn't go low enough or takes too long.
private struct TwilightTimes {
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

    var fajr: Date {
        if parameters.method == .moonsightingCommittee {
            return moonsightingFajr
        }

        let portion = parameters.nightPortions(using: solarTime.observer).fajr
        let earliestFajr = sunrise.addingTimeInterval(-portion * nightLength)
        return limited(fajr: fajrByAngle, earliest: earliestFajr)
    }

    /// Sunset, or the time by `maghribAngle` if that is between sunset and Isha
    var maghrib: Date {
        guard let maghribAngle = parameters.maghribAngle,
            let maghribByAngle = time(angle: maghribAngle, afterTransit: true),
            sunset < maghribByAngle,
            maghribByAngle < isha else {
            return sunset
        }

        return maghribByAngle
    }

    var isha: Date {
        if parameters.ishaInterval > 0 {
            return sunset.addingTimeInterval(parameters.ishaInterval.timeInterval)
        }

        if parameters.method == .moonsightingCommittee {
            return moonsightingIsha
        }

        let portion = parameters.nightPortions(using: solarTime.observer).isha
        let latestIsha = sunset.addingTimeInterval(portion * nightLength)
        return limited(isha: ishaByAngle, latest: latestIsha)
    }

    // MARK: Moonsighting Committee

    /* The Moonsighting Committee method limits Fajr and Isha by twilight observations for the season
       instead of a `HighLatitudeRule`. From 55° north or south it also uses a seventh of the night
       instead of the angles. */

    private var moonsightingFajr: Date {
        let earliestFajr = Astronomical.seasonAdjustedMorningTwilight(
            latitude: solarTime.observer.latitude,
            day: dayOfYear,
            year: year,
            sunrise: sunrise)

        if usesSeventhOfTheNight {
            let fajr = sunrise.addingTimeInterval(-nightLength / 7)
            return limited(fajr: fajr, earliest: earliestFajr)
        }
        return limited(fajr: fajrByAngle, earliest: earliestFajr)
    }

    private var moonsightingIsha: Date {
        let latestIsha = Astronomical.seasonAdjustedEveningTwilight(
            latitude: solarTime.observer.latitude,
            day: dayOfYear,
            year: year,
            sunset: sunset,
            shafaq: parameters.shafaq)

        if usesSeventhOfTheNight {
            let isha = sunset.addingTimeInterval(nightLength / 7)
            return limited(isha: isha, latest: latestIsha)
        }
        return limited(isha: ishaByAngle, latest: latestIsha)
    }

    private var usesSeventhOfTheNight: Bool {
        return abs(solarTime.observer.latitude) >= 55
    }

    // MARK: Limits

    /// The earliest allowed Fajr replaces one that is before it, too close to sunrise or missing
    private func limited(fajr: Date?, earliest: Date) -> Date {
        guard let fajr, PrayerDay.hasMinimumGap(from: fajr, to: sunrise), fajr >= earliest else {
            return earliest
        }
        return fajr
    }

    /// The latest allowed Isha replaces one that is after it, too close to sunset or missing
    private func limited(isha: Date?, latest: Date) -> Date {
        guard let isha, PrayerDay.hasMinimumGap(from: sunset, to: isha), isha <= latest else {
            return latest
        }
        return isha
    }

    // MARK: Times by angle

    /// nil when the Sun doesn't go that low
    private var fajrByAngle: Date? {
        return time(angle: parameters.fajrAngle, afterTransit: false)
    }

    /// nil when the Sun doesn't go that low
    private var ishaByAngle: Date? {
        return time(angle: parameters.ishaAngle, afterTransit: true)
    }

    /// When the Sun is this many degrees below the horizon
    private func time(angle: Double, afterTransit: Bool) -> Date? {
        return solarTime.timeForSolarAngle(Angle(-angle), afterTransit: afterTransit)
            .flatMap { Calendar.gregorianUTC.date(from: $0) }
    }
}
