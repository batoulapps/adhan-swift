//
//  PrayerTimes.swift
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

/**
  Prayer times for a location and date using the given calculation parameters.

  All prayer times are in UTC and should be displayed using a DateFormatter that
  has the correct timezone set.

  Near the polar circles the sun may not rise or set, or may not reach the
  angle required for a given prayer, on certain days of the year. By default
  `calculationParameters.polarCircleResolution` is `aqrabBalad`, which
  automatically substitutes the closest usable latitude in these cases. If a
  substitute can't be found (or `polarCircleResolution` is `unresolved`),
  initialization fails and returns nil.
 */
public struct PrayerTimes {
    public let fajr: Date
    public let sunrise: Date
    public let dhuhr: Date
    public let asr: Date
    public let maghrib: Date
    public let isha: Date

    public let coordinates: Coordinates
    public let date: DateComponents
    public let calculationParameters: CalculationParameters

    /// The solar day these times are for
    let solarTime: SolarTime

    public init?(coordinates: Coordinates, date: DateComponents, calculationParameters: CalculationParameters) {
        // Latitude must be within ±90°, longitude within ±180°, the date must include
        // a year, month and day that can form a valid calendar date, and the elevation
        // must be finite
        guard abs(coordinates.latitude) <= 90,
            abs(coordinates.longitude) <= 180,
            date.year != nil,
            date.month != nil,
            date.day != nil,
            date.isValidDate(in: .gregorianUTC),
            calculationParameters.elevationFromHorizon.isFinite,
            // Elevation only changes sunrise and sunset. Twilight angles for Fajr, Isha,
            // and Maghrib are not adjusted, following Odeh's "Calculating Prayer Times"
            // section 7-4. See ELEVATION.md for details.
            let solarTime = SolarTime(date: date, coordinates: coordinates, elevationFromHorizon: calculationParameters.elevationFromHorizon) else {
            return nil
        }

        self.init(solarTime: solarTime, date: date, calculationParameters: calculationParameters)
    }

    init?(solarTime: SolarTime, date: DateComponents? = nil, calculationParameters: CalculationParameters) {
        // Compute times for the solar day directly. This only fails near the
        // polar circles during extreme situations like midnight sun or polar night.
        var day = PrayerDay(solarTime: solarTime, calculationParameters: calculationParameters)

        // If the initial calculation failed, attempt polar circle resolution.
        // aqrabBalad uses the nearest latitude that works,
        // aqrabYaum uses the nearest day that works,
        // and unresolved leaves the result nil.
        if day == nil {
            day = calculationParameters.polarCircleResolution.resolve(
                solarTime: solarTime,
                calculationParameters: calculationParameters)
        }

        // Prayer times can't be determined for this location and date. Either
        // polarCircleResolution is unresolved or was unable to find valid times
        // for the given parameters.
        guard let day else {
            return nil
        }

        self.coordinates = solarTime.observer
        self.date = date ?? solarTime.localDate
        self.calculationParameters = calculationParameters
        self.solarTime = solarTime
        self.fajr = day.fajr
        self.sunrise = day.sunrise
        self.dhuhr = day.dhuhr
        self.asr = day.asr
        self.maghrib = day.maghrib
        self.isha = day.isha
    }

    public func currentPrayer(at time: Date = Date()) -> Prayer? {
        if isha.timeIntervalSince(time) <= 0 {
            return .isha
        } else if maghrib.timeIntervalSince(time) <= 0 {
            return .maghrib
        } else if asr.timeIntervalSince(time) <= 0 {
            return .asr
        } else if dhuhr.timeIntervalSince(time) <= 0 {
            return .dhuhr
        } else if sunrise.timeIntervalSince(time) <= 0 {
            return .sunrise
        } else if fajr.timeIntervalSince(time) <= 0 {
            return .fajr
        }

        return nil
    }

    public func nextPrayer(at time: Date = Date()) -> Prayer? {
        if isha.timeIntervalSince(time) <= 0 {
            return nil
        } else if maghrib.timeIntervalSince(time) <= 0 {
            return .isha
        } else if asr.timeIntervalSince(time) <= 0 {
            return .maghrib
        } else if dhuhr.timeIntervalSince(time) <= 0 {
            return .asr
        } else if sunrise.timeIntervalSince(time) <= 0 {
            return .dhuhr
        } else if fajr.timeIntervalSince(time) <= 0 {
            return .sunrise
        }

        return .fajr
    }

    public func time(for prayer: Prayer) -> Date {
        switch prayer {
        case .fajr:
            return fajr
        case .sunrise:
            return sunrise
        case .dhuhr:
            return dhuhr
        case .asr:
            return asr
        case .maghrib:
            return maghrib
        case .isha:
            return isha
        }
    }

    static let minimumPrayerGap: TimeInterval = 5 * 60

    static func timesInOrder(_ first: Date?, _ second: Date?) -> Bool {
        guard let first = first, let second = second else {
            return false
        }

        return second.timeIntervalSince(first) >= PrayerTimes.minimumPrayerGap
    }
}

/// Prayer times computed for a single solar day, with no awareness of polar
/// circle resolution.
struct PrayerDay: Equatable {
    let fajr: Date
    let sunrise: Date
    let dhuhr: Date
    let asr: Date
    let maghrib: Date
    let isha: Date

    init(fajr: Date, sunrise: Date, dhuhr: Date, asr: Date, maghrib: Date, isha: Date) {
        self.fajr = fajr
        self.sunrise = sunrise
        self.dhuhr = dhuhr
        self.asr = asr
        self.maghrib = maghrib
        self.isha = isha
    }

    /// Computes prayer times for a single day of solar geometry. Returns nil if
    /// any time can't be computed or the times end up out of order.
    init?(solarTime: SolarTime, calculationParameters: CalculationParameters) {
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

        // special case for moonsighting committee at or above latitude 55
        if calculationParameters.method == .moonsightingCommittee && coordinates.latitude >= 55 {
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

        if tempFajr == nil || tempFajr?.compare(safeFajr) == .orderedAscending || !PrayerTimes.timesInOrder(tempFajr, tempSunrise) {
            tempFajr = safeFajr
        }

        // Isha calculation with check against safe value
        if calculationParameters.ishaInterval > 0 {
            tempIsha = tempMaghrib?.addingTimeInterval(calculationParameters.ishaInterval.timeInterval)
        } else {
            if let ishaComponents = solarTime.timeForSolarAngle(Angle(-calculationParameters.ishaAngle), afterTransit: true) {
                tempIsha = cal.date(from: ishaComponents)
            }

            // special case for moonsighting committee at or above latitude 55
            if calculationParameters.method == .moonsightingCommittee && coordinates.latitude >= 55 {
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

            if tempIsha == nil || !PrayerTimes.timesInOrder(tempMaghrib, tempIsha) || tempIsha?.compare(safeIsha) == .orderedDescending {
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

        // Ensure all prayer times are in the correct order and that there is
        // at least a 5 minute time difference. This prevents invalid prayer times
        // for locations inside the polar circle on dates where the sun rises
        // but never leaves the horizon.
        guard PrayerTimes.timesInOrder(tempFajr, tempSunrise),
            PrayerTimes.timesInOrder(tempSunrise, tempDhuhr),
            PrayerTimes.timesInOrder(tempDhuhr, tempAsr),
            PrayerTimes.timesInOrder(tempAsr, tempMaghrib),
            PrayerTimes.timesInOrder(tempMaghrib, tempIsha) else {
                return nil
        }

        // if we don't have all prayer times then initialization failed
        guard let fajr = tempFajr,
            let sunrise = tempSunrise,
            let dhuhr = tempDhuhr,
            let asr = tempAsr,
            let maghrib = tempMaghrib,
            let isha = tempIsha else {
                return nil
        }

        // Apply all offsets and rounding to the final times
        self.init(
            fajr: fajr.addingTimeInterval(calculationParameters.adjustments.fajr.timeInterval)
                .addingTimeInterval(calculationParameters.methodAdjustments.fajr.timeInterval)
                .roundedMinute(rounding: calculationParameters.rounding),
            sunrise: sunrise.addingTimeInterval(calculationParameters.adjustments.sunrise.timeInterval)
                .addingTimeInterval(calculationParameters.methodAdjustments.sunrise.timeInterval)
                .roundedMinute(rounding: calculationParameters.rounding),
            dhuhr: dhuhr.addingTimeInterval(calculationParameters.adjustments.dhuhr.timeInterval)
                .addingTimeInterval(calculationParameters.methodAdjustments.dhuhr.timeInterval)
                .roundedMinute(rounding: calculationParameters.rounding),
            asr: asr.addingTimeInterval(calculationParameters.adjustments.asr.timeInterval)
                .addingTimeInterval(calculationParameters.methodAdjustments.asr.timeInterval)
                .roundedMinute(rounding: calculationParameters.rounding),
            maghrib: maghrib.addingTimeInterval(calculationParameters.adjustments.maghrib.timeInterval)
                .addingTimeInterval(calculationParameters.methodAdjustments.maghrib.timeInterval)
                .roundedMinute(rounding: calculationParameters.rounding),
            isha: isha.addingTimeInterval(calculationParameters.adjustments.isha.timeInterval)
                .addingTimeInterval(calculationParameters.methodAdjustments.isha.timeInterval)
                .roundedMinute(rounding: calculationParameters.rounding))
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
