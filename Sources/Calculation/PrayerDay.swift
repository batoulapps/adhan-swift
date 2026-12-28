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

    static func hasMinimumGap(from first: Date, to second: Date) -> Bool {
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

        let isha = twilight.isha
        self.init(
            fajr: twilight.fajr,
            sunrise: twilight.sunrise,
            dhuhr: dhuhr,
            asr: asr,
            maghrib: twilight.maghrib(before: isha),
            isha: isha,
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
