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
        // Latitude must be within ±90°, longitude must be finite, the date must include
        // a year, month and day that can form a valid calendar date, and the elevation
        // must be finite
        guard abs(coordinates.latitude) <= 90,
            coordinates.longitude.isFinite,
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
        var day = PrayerDay(solarTime: solarTime, calculationParameters: calculationParameters)

        if day == nil {
            day = calculationParameters.polarCircleResolution.resolve(
                solarTime: solarTime,
                calculationParameters: calculationParameters)
        }

        guard let day else {
            return nil
        }

        // Add custom offsets after doing polar resolution so they aren't taken into account
        // for determining if polar resolution is needed or not
        guard let adjustedDay = day.addingCustomOffsets(calculationParameters.adjustments) else {
            return nil
        }

        self.coordinates = solarTime.observer
        self.date = date ?? solarTime.localDate
        self.calculationParameters = calculationParameters
        self.solarTime = solarTime
        self.fajr = adjustedDay.fajr
        self.sunrise = adjustedDay.sunrise
        self.dhuhr = adjustedDay.dhuhr
        self.asr = adjustedDay.asr
        self.maghrib = adjustedDay.maghrib
        self.isha = adjustedDay.isha
    }

    public func currentPrayer(at time: Date = Date()) -> Prayer? {
        guard time.timeIntervalSinceReferenceDate.isFinite else {
            return nil
        }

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
        guard time.timeIntervalSinceReferenceDate.isFinite else {
            return nil
        }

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
}
