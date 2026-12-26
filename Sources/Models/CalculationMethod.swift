//
//  CalculationMethod.swift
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
  Preset calculation parameters for different regions.

  Some methods ignore parameters that don't fit their calculation, which is noted in their description. In addition, `shafaq` is only
  used by `moonsightingCommittee`, and `ishaAngle` is ignored by every method that has an `ishaInterval`.

  *Descriptions of the different options*

  **muslimWorldLeague**

  Muslim World League. Standard Fajr time with an angle of 18°. Earlier Isha time with an angle of 17°.

  **egyptian**

  Egyptian General Authority of Survey. Early Fajr time using an angle 19.5° and a slightly earlier Isha time using an angle of 17.5°.

  **karachi**

  University of Islamic Sciences, Karachi. A generally applicable method that uses standard Fajr and Isha angles of 18°.

  **ummAlQura**

  Umm al-Qura University, Makkah. Uses a fixed interval of 90 minutes from maghrib to calculate Isha. And a slightly earlier Fajr time
  with an angle of 18.5°. Note: you should add a +30 minute custom adjustment for Isha during Ramadan.
  Ignores `ishaAngle`, unless `ishaInterval` is set to 0.

  **dubai**

  Used in the UAE. Slightly earlier Fajr time and slightly later Isha time with angles of 18.2° for Fajr and Isha in addition to 3 minute
  offsets for sunrise, Dhuhr, and Maghrib, and a 1 minute offset for Asr.

  **moonsightingCommittee**

  Method developed by Khalid Shaukat, founder of Moonsighting Committee Worldwide. Uses standard 18° angles for Fajr and Isha in addition
  to seasonal adjustment values. This method automatically applies the 1/7 approximation rule for locations at or beyond 55° latitude,
  north or south. Recommended for North America and the UK.
  Ignores `highLatitudeRule`, and from 55° north or south also `fajrAngle` and `ishaAngle`. If an `ishaInterval` is set, `shafaq` is ignored.

  **northAmerica**

  Also known as the ISNA method. Can be used for North America, but the moonsightingCommittee method is preferable. Gives later Fajr times and early
  Isha times with angles of 15°.

  **kuwait**

  Standard Fajr time with an angle of 18°. Slightly earlier Isha time with an angle of 17.5°.

  **qatar**

  Same Isha interval as `ummAlQura` but with the standard Fajr time using an angle of 18°.
  Ignores `ishaAngle`, unless `ishaInterval` is set to 0.

  **singapore**

  Majlis Ugama Islam Singapura (MUIS). Early Fajr time with an angle of 20° and standard Isha time with an angle of 18°.

  **malaysia**

  Jabatan Kemajuan Islam Malaysia (JAKIM). Standard Fajr and Isha times with angles of 18°. JAKIM moved Fajr from 20° to 18° in 2019.
  Adds 1 minute to Dhuhr and moves sunrise 1 minute earlier. Use `malaysiaKelantan` in the state of Kelantan.
  `malaysia(for:)` returns the right one for a state.

  **malaysiaKelantan**

  Uses the same settings as `malaysia` except for a 17° Isha angle. Fajr remains at 18°. `malaysia(for:)` returns the right one for a state.
  Both Malaysian methods use the supplied coordinates, so times may differ from JAKIM's published zone timetables.

  **indonesia**

  Kementerian Agama Republik Indonesia (Kemenag). Uses angles of 20° for Fajr, 1° for Maghrib, and 18° for Isha.
  Applies a 2-minute safety margin with additional adjustments for sunrise and Dhuhr.

  **tehran**

  Institute of Geophysics, University of Tehran. Early Isha time with an angle of 14°. Slightly later Fajr time with an angle of 17.7°.
  Calculates Maghrib based on the sun reaching an angle of 4.5° below the horizon.

  **turkey**

  Diyanet İşleri Başkanlığı, the Presidency of Religious Affairs of Turkey. The Diyanet method for Turkey, the Middle East, and other
  countries that don't reach above 44.4° north. Standard Fajr time with an angle of 18° and an Isha angle of 17°, with offsets for sunrise,
  Dhuhr, Asr, and Maghrib. `diyanet(for:)` returns the right method for a country. See DIYANET.md for details.
  Ignores `highLatitudeRule`, `ishaInterval`, and `maghribAngle`. From about 44.4° north, an `ishaAngle` above 16° is treated as 16°.

  **diyanetInternational**

  The version of the Diyanet rules for countries that reach above 44.4° north, such as those in North America and most of Europe. Uses the
  same settings as `turkey` except for a 16° Isha angle. In summer, from about 44.4° north, twilight lasts for much or all of the night. Both
  methods then estimate Fajr and Isha from the length of the night like Diyanet does. Ignores the same parameters as `turkey`.
  `diyanet(for:)` returns the right method for a country.

  **other**

  Defaults to angles of 0°, should generally be used for making a custom method and setting your own values.

*/
public enum CalculationMethod: String, Codable, CaseIterable {

    // Muslim World League
    case muslimWorldLeague

    // Egyptian General Authority of Survey
    case egyptian

    // University of Islamic Sciences, Karachi
    case karachi

    // Umm al-Qura University, Makkah
    case ummAlQura

    // UAE
    case dubai

    // Moonsighting Committee
    case moonsightingCommittee

    // ISNA
    case northAmerica

    // Kuwait
    case kuwait

    // Qatar
    case qatar

    // Singapore
    case singapore

    // Jabatan Kemajuan Islam Malaysia (JAKIM)
    case malaysia

    // Kelantan, Malaysia
    case malaysiaKelantan

    // Kementerian Agama Republik Indonesia (Kemenag)
    case indonesia

    // Institute of Geophysics, University of Tehran
    case tehran

    // Diyanet İşleri Başkanlığı, Turkey, the Middle East, and other countries that don't reach above 44.4° north
    case turkey

    // Diyanet İşleri Başkanlığı, countries that reach above 44.4° north, such as those in North America and most of Europe
    case diyanetInternational

    // Other
    case other

    public var params: CalculationParameters {
        switch(self) {
        case .muslimWorldLeague:
            var params = CalculationParameters(fajrAngle: 18, ishaAngle: 17, method: self)
            params.methodAdjustments = PrayerAdjustments(dhuhr: 1)
            return params
        case .egyptian:
            var params = CalculationParameters(fajrAngle: 19.5, ishaAngle: 17.5, method: self)
            params.methodAdjustments = PrayerAdjustments(dhuhr: 1)
            return params
        case .karachi:
            var params = CalculationParameters(fajrAngle: 18, ishaAngle: 18, method: self)
            params.methodAdjustments = PrayerAdjustments(dhuhr: 1)
            return params
        case .ummAlQura:
            return CalculationParameters(fajrAngle: 18.5, ishaInterval: 90, method: self)
        case .dubai:
            var params = CalculationParameters(fajrAngle: 18.2, ishaAngle: 18.2, method: self)
            params.methodAdjustments = PrayerAdjustments(sunrise: -3, dhuhr: 3, asr: 1, maghrib: 3)
            return params
        case .moonsightingCommittee:
            var params = CalculationParameters(fajrAngle: 18, ishaAngle: 18, method: self)
            params.methodAdjustments = PrayerAdjustments(dhuhr: 5, maghrib: 3)
            return params
        case .northAmerica:
            var params = CalculationParameters(fajrAngle: 15, ishaAngle: 15, method: self)
            params.methodAdjustments = PrayerAdjustments(dhuhr: 1)
            return params
        case .kuwait:
            return CalculationParameters(fajrAngle: 18, ishaAngle: 17.5, method: self)
        case .qatar:
            return CalculationParameters(fajrAngle: 18, ishaInterval: 90, method: self)
        case .singapore:
            var params = CalculationParameters(fajrAngle: 20, ishaAngle: 18, method: self)
            params.methodAdjustments = PrayerAdjustments(dhuhr: 1)
            params.rounding = .up
            return params
        case .malaysia, .malaysiaKelantan:
            let ishaAngle = self == .malaysiaKelantan ? 17.0 : 18.0
            var params = CalculationParameters(fajrAngle: 18, ishaAngle: ishaAngle, method: self)
            params.methodAdjustments = PrayerAdjustments(sunrise: -1, dhuhr: 1)
            params.rounding = .up
            return params
        case .indonesia:
            var params = CalculationParameters(fajrAngle: 20, maghribAngle: 1, ishaAngle: 18, method: self)
            // Kemenag adds 2 minutes to each prayer and subtracts 2 minutes from sunrise.
            // We subtract 1 more minute to approximate rounding sunrise down instead of up,
            // and another to approximate the difference in sunrise angle (see #118).
            // The extra minute for Dhuhr matches Kemenag's published timetable.
            params.methodAdjustments = PrayerAdjustments(fajr: 2, sunrise: -4, dhuhr: 3, asr: 2, maghrib: 2, isha: 2)
            params.rounding = .up
            return params
        case .tehran:
            return CalculationParameters(fajrAngle: 17.7, maghribAngle: 4.5, ishaAngle: 14, method: self)
        case .turkey, .diyanetInternational:
            let ishaAngle = self == .diyanetInternational ? DiyanetSolarDay.internationalIshaAngle : DiyanetSolarDay.ishaAngle
            var params = CalculationParameters(fajrAngle: DiyanetSolarDay.fajrAngle, ishaAngle: ishaAngle, method: self)
            params.methodAdjustments = DiyanetSolarDay.safetyMargins
            return params
        case .other:
            return CalculationParameters(fajrAngle: 0, ishaAngle: 0, method: self)
        }
    }
}
