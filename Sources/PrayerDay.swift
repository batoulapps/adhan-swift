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
        if calculationParameters.method == .turkey || calculationParameters.method == .diyanetInternational {
            self.init(diyanetSolarTime: solarTime, calculationParameters: calculationParameters)
            return
        }

        var tempFajr: Date? = nil
        var tempSunrise: Date? = nil
        var tempDhuhr: Date? = nil
        var tempAsr: Date? = nil
        var tempMaghrib: Date? = nil
        var tempIsha: Date? = nil
        let cal: Calendar = .gregorianUTC
        let coordinates = solarTime.observer

        let localDateComponents = solarTime.localDate
        guard let localDate = cal.date(from: localDateComponents),
            let year = localDateComponents.year,
            let dayOfYear = cal.ordinality(of: .day, in: .year, for: localDate) else {
            return nil
        }

        guard let sunrise = solarTime.sunrise,
            let sunset = solarTime.sunset,
            let tomorrowSunriseComponents = solarTime.nextDay().sunrise,
            let sunriseDate = cal.date(from: sunrise),
            let sunsetDate = cal.date(from: sunset),
            let tomorrowSunrise = cal.date(from: tomorrowSunriseComponents) else {
                // unable to determine sunrise or sunset aborting calculations
                return nil
        }

        tempSunrise = sunriseDate
        tempMaghrib = sunsetDate
        tempDhuhr = cal.date(from: solarTime.transit)

        if let asrComponents = solarTime.afternoon(shadowLength: calculationParameters.madhab.shadowLength) {
            tempAsr = cal.date(from: asrComponents)
        }

        // get night length
        let night = tomorrowSunrise.timeIntervalSince(sunsetDate)

        if let fajrComponents = solarTime.timeForSolarAngle(Angle(-calculationParameters.fajrAngle), afterTransit: false) {
            tempFajr = cal.date(from: fajrComponents)
        }

        // special case for moonsighting committee at or beyond latitude 55 in both hemispheres
        if calculationParameters.method == .moonsightingCommittee && abs(coordinates.latitude) >= 55 {
            let nightFraction = night / 7
            tempFajr = sunriseDate.addingTimeInterval(-nightFraction)
        }

        let safeFajr: Date = {
            guard calculationParameters.method != .moonsightingCommittee else {
                return Astronomical.seasonAdjustedMorningTwilight(latitude: coordinates.latitude, day: dayOfYear, year: year, sunrise: sunriseDate)
            }

            let portion = calculationParameters.nightPortions(using: coordinates).fajr
            let nightFraction = portion * night

            return sunriseDate.addingTimeInterval(-nightFraction)
        }()

        if !Self.hasMinimumGap(from: tempFajr, to: tempSunrise) || tempFajr?.compare(safeFajr) == .orderedAscending {
            tempFajr = safeFajr
        }

        // Isha calculation with check against safe value
        if calculationParameters.ishaInterval > 0 {
            tempIsha = tempMaghrib?.addingTimeInterval(calculationParameters.ishaInterval.timeInterval)
        } else {
            if let ishaComponents = solarTime.timeForSolarAngle(Angle(-calculationParameters.ishaAngle), afterTransit: true) {
                tempIsha = cal.date(from: ishaComponents)
            }

            // special case for moonsighting committee at or beyond latitude 55 in both hemispheres
            if calculationParameters.method == .moonsightingCommittee && abs(coordinates.latitude) >= 55 {
                let nightFraction = night / 7
                tempIsha = sunsetDate.addingTimeInterval(nightFraction)
            }

            let safeIsha: Date = {
                guard calculationParameters.method != .moonsightingCommittee else {
                    return Astronomical.seasonAdjustedEveningTwilight(latitude: coordinates.latitude, day: dayOfYear, year: year, sunset: sunsetDate, shafaq: calculationParameters.shafaq)
                }

                let portion = calculationParameters.nightPortions(using: coordinates).isha
                let nightFraction = portion * night

                return sunsetDate.addingTimeInterval(nightFraction)
            }()

            if !Self.hasMinimumGap(from: tempMaghrib, to: tempIsha) || tempIsha?.compare(safeIsha) == .orderedDescending {
                tempIsha = safeIsha
            }
        }

        // Maghrib calculation with check against safe value
        if let maghribAngle = calculationParameters.maghribAngle,
            let maghribComponents = solarTime.timeForSolarAngle(Angle(-maghribAngle), afterTransit: true),
            let maghribDate = cal.date(from: maghribComponents),
            // maghrib is considered safe if it falls between sunset and isha
            sunsetDate < maghribDate, (tempIsha?.compare(maghribDate) == .orderedDescending || tempIsha == nil) {
                tempMaghrib = maghribDate
        }

        guard let fajr = tempFajr,
            let sunrise = tempSunrise,
            let dhuhr = tempDhuhr,
            let asr = tempAsr,
            let maghrib = tempMaghrib,
            let isha = tempIsha else {
                return nil
        }

        self.init(fajr: fajr, sunrise: sunrise, dhuhr: dhuhr, asr: asr, maghrib: maghrib, isha: isha, calculationParameters: calculationParameters)
    }

    /// Computes a day for the Diyanet methods, which take their times from `DiyanetSolarDay`
    private init?(diyanetSolarTime solarTime: SolarTime, calculationParameters: CalculationParameters) {
        guard let day = DiyanetSolarDay(solarTime: solarTime, elevationFromHorizon: calculationParameters.elevationFromHorizon),
            let times = day.times(calculationParameters: calculationParameters),
            // There is no Asr on winter days when the Sun doesn't rise. Diyanet shows the time
            // of Dhuhr for it, but they are separate prayers. Returning nil leaves the
            // day to the `polarCircleResolution`, like for the other methods.
            let asr = day.asr(shadowLength: calculationParameters.madhab.shadowLength) else {
            return nil
        }

        self.init(
            fajr: day.date(times.fajr),
            sunrise: day.date(times.sunrise),
            dhuhr: day.date(day.transit),
            asr: day.date(asr),
            maghrib: day.date(times.maghrib),
            isha: day.date(times.isha),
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
