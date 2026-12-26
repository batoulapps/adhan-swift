//
//  DiyanetSolarDay.swift
//  Adhan
//
//  Copyright © 2026 Batoul Apps. All rights reserved.
//

import Foundation

/* One day calculated the way Diyanet calculates its timetables, for the `turkey` and
   `diyanetInternational` methods. It differs from `SolarTime` in three ways:

   1. The Sun's position is taken once, at 0:00 UTC, and used for all of the day's times.
      `SolarTime` follows the Sun through the day. That is more precise, but gives times up
      to 2 minutes away from Diyanet's.
   2. The day and the night are never shorter than 5 hours, see `limitedTimesWithMargins`.
   3. In summer, from about 44.4° north, Fajr and Isha are estimated from the length of the
      night, see `timesWithSummerEstimates`.

   All times are in minutes from 0:00 UTC on the date. DIYANET.md lists which rules Diyanet
   publishes and which were found by comparing with its timetables. */
struct DiyanetSolarDay {
    struct Times {
        let fajr: Double
        let sunrise: Double
        let maghrib: Double
        let isha: Double
    }

    /// Minutes Diyanet adds to its calculated times as a precaution, for example so that
    /// nobody breaks their fast before sunset
    static var safetyMargins: PrayerAdjustments {
        return PrayerAdjustments(sunrise: -7, dhuhr: 5, asr: 4, maghrib: 7)
    }

    /// The angle for Isha that Diyanet uses in countries that reach north of about 44.4°
    static let internationalIshaAngle = 16.0

    /// Added to all times. Diyanet's timetables are 1.2 seconds later than this calculation,
    /// which decides how some times round to the minute.
    private static let timetableOffset = 1.2 / 60

    /// How far the times by angle are from the summer estimates when they start moving to them
    private static let transitionMinutes = 20.0

    /// From here north the 5 hour limit and the summer estimates have extra rules, see `shortestNightLimits`
    private static let farNorthLatitude = 60.0

    private static let minutesPerDay = 24.0 * 60

    let observer: Coordinates
    /// When the Sun is highest, which is Dhuhr without its safety margin
    let transit: Double

    private let startOfDay: Date
    /// Local noon. `transit` is the one nearest to it.
    private let expectedTransit: Double
    private let declination: Angle
    private let elevationFromHorizon: ElevationFromHorizon

    init?(solarTime: SolarTime, elevationFromHorizon: ElevationFromHorizon) {
        guard let startOfDay = Calendar.gregorianUTC.date(from: solarTime.localDate) else {
            return nil
        }
        self.init(
            startOfDay: startOfDay,
            expectedTransit: solarTime.unroundedTransit.timeIntervalSince(startOfDay) / 60,
            observer: solarTime.observer,
            elevationFromHorizon: elevationFromHorizon)
    }

    private init(startOfDay: Date, expectedTransit: Double, observer: Coordinates, elevationFromHorizon: ElevationFromHorizon) {
        let date = Calendar.gregorianUTC.dateComponents([.year, .month, .day], from: startOfDay)
        let solar = SolarCoordinates(julianDay: Astronomical.julianDay(dateComponents: date))
        let hourAngle = Angle(solar.apparentSiderealTime.degrees + observer.longitude - solar.rightAscension.degrees)
        let transit = -hourAngle.degrees * 4 + Self.timetableOffset

        self.startOfDay = startOfDay
        self.expectedTransit = expectedTransit
        self.observer = observer
        self.elevationFromHorizon = elevationFromHorizon
        self.declination = solar.declination
        self.transit = transit + Self.minutesPerDay * ((expectedTransit - transit) / Self.minutesPerDay).rounded()
    }

    func date(_ minutes: Double) -> Date {
        return startOfDay.addingTimeInterval(minutes * 60)
    }

    // MARK: Prayer times

    /// Fajr, sunrise, Maghrib and Isha without the safety margins. Nil when the Sun doesn't
    /// rise or set and Diyanet has no rule for it, which is only in the southern hemisphere.
    ///
    /// Diyanet has its own rules for Maghrib, Isha and high latitudes, so `maghribAngle`,
    /// `ishaInterval` and `highLatitudeRule` are ignored.
    func times(calculationParameters parameters: CalculationParameters) -> Times? {
        let hasEstimates = hasSummerEstimates(fajrAngle: parameters.fajrAngle)
        return hasEstimates ? timesWithSummerEstimates(parameters) : timesFromAngles(parameters)
    }

    /// Asr, nil when the Sun stays below the horizon all day and there is no shadow
    func asr(shadowLength: Double) -> Double? {
        let zenithDistance = Angle(abs(observer.latitude - declination.degrees))
        guard zenithDistance.degrees < 90 else {
            return nil
        }
        let altitude = Angle(radians: atan(1 / (shadowLength + tan(zenithDistance.radians))))
        return halfArc(altitude: altitude).map { transit + $0 }
    }

    /// Fajr and Isha by their angles, where Diyanet doesn't estimate them.
    ///
    /// South of about 48.5° south, as in Ushuaia, there are summer nights when the Sun doesn't
    /// go far enough below the horizon for one or both. Diyanet publishes no time then, so
    /// they are a seventh of the night from sunrise and sunset, which is what
    /// `HighLatitudeRule` recommends at these latitudes.
    private func timesFromAngles(_ parameters: CalculationParameters) -> Times? {
        guard let sunrise, let sunset, let tomorrowSunrise = adding(days: 1).sunrise else {
            return nil
        }

        let seventhOfTheNight = (tomorrowSunrise + Self.minutesPerDay - sunset) / 7
        return Times(
            fajr: morning(angle: parameters.fajrAngle) ?? sunrise - seventhOfTheNight,
            sunrise: sunrise,
            maghrib: sunset,
            isha: evening(angle: parameters.ishaAngle) ?? sunset + seventhOfTheNight)
    }

    // MARK: Summer estimates of Fajr and Isha

    /// Whether Diyanet estimates Fajr and Isha for part of the summer at this latitude. It
    /// does from about 44.4° north, all the way to the pole.
    ///
    /// The shortest night of the year decides, June 21. Either the Sun doesn't go far enough
    /// below the horizon for Fajr that night, which is the case from about 48.5° north. Or it
    /// takes so long to reach the angle for Isha that a third of the time between Maghrib and
    /// Fajr has already passed.
    ///
    /// An observer's elevation makes Maghrib later, but it is left out here. Otherwise two
    /// people in the same city could get different rules for Fajr.
    private func hasSummerEstimates(fajrAngle: Double) -> Bool {
        // Diyanet doesn't do this in the southern hemisphere. Up to 40° north the nights are
        // always long enough, so there is no need to calculate June 21.
        guard observer.latitude > 40 else {
            return false
        }
        let summerSolstice = DiyanetSolarDay(
            startOfDay: startOfDay,
            expectedTransit: expectedTransit,
            observer: observer,
            elevationFromHorizon: ElevationFromHorizon(0)).summerSolstice
        guard let third = summerSolstice.thirdOfTheNight(fajrAngle: fajrAngle),
            let isha = summerSolstice.evening(angle: Self.internationalIshaAngle) else {
            return true
        }
        return isha >= summerSolstice.limitedTimesWithMargins.maghrib + third
    }

    /// Fajr and Isha where Diyanet estimates them for part of the summer. The days around June 21
    /// use the estimates, see `SummerEstimates`. The days next to those move towards them, see
    /// `transition`, and the rest of the year uses the times by angle.
    private func timesWithSummerEstimates(_ parameters: CalculationParameters) -> Times? {
        guard let summer = SummerEstimates(summerSolstice: summerSolstice, fajrAngle: parameters.fajrAngle) else {
            return nil
        }
        // This far north Diyanet uses the 16° Isha angle everywhere, so `turkey` does here too
        let ishaAngle = min(parameters.ishaAngle, Self.internationalIshaAngle)

        // The estimated day closest to this one, which is this day if it is estimated itself
        let closestDay = daysFromSummerSolstice.clamped(to: summer.days)
        let estimate = summer.estimate(daysFromSummerSolstice: closestDay)
        let daysAway = daysFromSummerSolstice - closestDay

        let fajr = transition(daysAway: daysAway, to: estimate.fajr, from: Self.transitionMinutes) { day in
            day.morning(angle: parameters.fajrAngle)
        }
        let isha = transition(daysAway: daysAway, to: estimate.isha, from: -Self.transitionMinutes) { day in
            day.evening(angle: ishaAngle)
        }
        guard let fajr, let isha else {
            return nil
        }

        let horizon = limitedTimesWithMargins
        return Times(
            fajr: fajr,
            sunrise: horizon.sunrise - Double(Self.safetyMargins.sunrise),
            maghrib: horizon.maghrib - Double(Self.safetyMargins.maghrib),
            isha: isha)
    }

    /// The time for this day when the closest estimated day is `daysAway`, negative before it.
    ///
    /// The time moves from the one by angle to the estimate in equal steps. This starts on the day
    /// the time by angle comes within `offset` minutes of the estimate, and covers those minutes.
    /// Days further away use the time by angle. The offset is positive when the time by angle is
    /// later than the estimate and gets earlier, as for Fajr, and negative for Isha.
    private func transition(daysAway: Int, to estimate: Double, from offset: Double, timeByAngle: (DiyanetSolarDay) -> Double?) -> Double? {
        guard daysAway != 0 else {
            return estimate
        }
        let start = estimate + offset
        let length = adding(days: -daysAway).countDays(step: daysAway.signum()) { day in
            guard let time = timeByAngle(day) else {
                return true
            }
            if offset > 0 {
                return time <= start
            }
            return time >= start
        }
        guard abs(daysAway) <= length else {
            return timeByAngle(self)
        }
        return estimate + offset * Double(abs(daysAway)) / Double(length)
    }

    /* The days around June 21 when Fajr and Isha are estimated, and their estimates.

       An estimated Isha is a third of the night after Maghrib. An estimated Fajr is a little
       further from sunrise than that, by 18/16, the ratio of the angles for Fajr and Isha.
       Which days are estimated depends on the latitude:

       - From about 44.4° to 48.5° north, as in Milan, the Sun reaches the angle for Fajr on
         every night of the year. Only June 21 is estimated.
       - Further north, as in Berlin, there are weeks around June 21 when it doesn't, and all
         of those days are estimated. A third of the time from Maghrib to Fajr can't be
         measured then. The last night in spring that has a Fajr shows how large that third is
         compared to the time from Maghrib to sunrise, and the estimates keep that proportion. */
    private struct SummerEstimates {
        /// Counted from the solstice
        let days: ClosedRange<Int>
        private let summerSolstice: DiyanetSolarDay
        /// A third of the time from Maghrib to Fajr, compared to the time from Maghrib to sunrise
        private let proportion: Double

        init?(summerSolstice: DiyanetSolarDay, fajrAngle: Double) {
            var days = 0...0
            var lastDayWithFajr = summerSolstice
            if summerSolstice.morning(angle: fajrAngle) == nil {
                let hasNoFajr = { (day: DiyanetSolarDay) in day.morning(angle: fajrAngle) == nil }
                days = -summerSolstice.countDays(step: -1, while: hasNoFajr)...summerSolstice.countDays(step: 1, while: hasNoFajr)
                lastDayWithFajr = summerSolstice.adding(days: days.lowerBound - 1)
            }
            guard let third = lastDayWithFajr.thirdOfTheNight(fajrAngle: fajrAngle) else {
                return nil
            }
            self.days = days
            self.summerSolstice = summerSolstice
            self.proportion = third / lastDayWithFajr.night
        }

        func estimate(daysFromSummerSolstice days: Int) -> (fajr: Double, isha: Double) {
            let day = summerSolstice.adding(days: days)
            let horizon = day.limitedTimesWithMargins
            let minutes = proportion * day.night
            var estimate = (fajr: horizon.sunrise - minutes * 18 / 16, isha: horizon.maghrib + minutes)
            if summerSolstice.observer.latitude >= DiyanetSolarDay.farNorthLatitude, days != 0 {
                // As in `shortestNightLimits`, June 21 has the earliest Fajr of the days before it and
                // the latest Isha of the days after it
                let limit = self.estimate(daysFromSummerSolstice: 0)
                if days < 0 {
                    estimate.fajr = max(estimate.fajr, limit.fajr)
                } else {
                    estimate.isha = min(estimate.isha, limit.isha)
                }
            }
            return estimate
        }
    }

    /// A third of the time from Maghrib to Fajr, nil when there is no Fajr
    private func thirdOfTheNight(fajrAngle: Double) -> Double? {
        return morning(angle: fajrAngle).map { ($0 + Self.minutesPerDay - limitedTimesWithMargins.maghrib) / 3 }
    }

    /// Minutes from Maghrib to sunrise
    private var night: Double {
        let horizon = limitedTimesWithMargins
        return horizon.sunrise + Self.minutesPerDay - horizon.maghrib
    }

    // MARK: Sunrise and Maghrib with the 5 hour limit

    /// Sunrise and Maghrib with their safety margins, moved where needed so that the day and
    /// the night are at least 5 hours long. That includes days when the Sun doesn't rise or
    /// set at all. It makes a difference from about 60° north, around June 21 and in midwinter.
    ///
    /// Diyanet measures half of the 5 hours to each side of Dhuhr, and of the middle of the
    /// night. So in winter sunrise is at least 2.5 hours before Dhuhr, and in summer at most
    /// 9.5 hours.
    private var limitedTimesWithMargins: (sunrise: Double, maghrib: Double) {
        let (earliestSunrise, latestMaghrib) = shortestNightLimits
        let latestSunrise = dhuhrWithMargin - Self.shortestHalfDay
        let earliestMaghrib = dhuhrWithMargin + Self.shortestHalfDay
        return (
            sunrise: sunriseWithMargin.clamped(to: earliestSunrise...latestSunrise),
            maghrib: maghribWithMargin.clamped(to: earliestMaghrib...latestMaghrib))
    }

    private static let shortestHalfDay = 2.5 * 60
    private static let longestHalfDay = 9.5 * 60

    /* The earliest sunrise and latest Maghrib that leave a 5 hour night. They are needed for
       a few weeks around June 21 in Helsinki, and for over three months in Tromsø.

       Dhuhr shifts by a few minutes during those weeks, and a limit that is a fixed time from
       Dhuhr shifts with it. In Diyanet's timetables from 60° north that is held back in two
       ways. Diyanet doesn't mention or explain this, it was found by comparing times:

       - Before June 21 the limit for sunrise is never earlier than on June 21. After June 21
         the limit for Maghrib is never later than on June 21.
       - Before June 21, once Maghrib is limited, its limit can move later but not earlier
         again. After June 21 the same goes for sunrise. */
    private var shortestNightLimits: (earliestSunrise: Double, latestMaghrib: Double) {
        // The Dhuhr that each limit is measured from
        var dhuhrForSunrise = dhuhrWithMargin
        var dhuhrForMaghrib = dhuhrWithMargin

        if observer.latitude >= Self.farNorthLatitude {
            if daysFromSummerSolstice <= 0 {
                dhuhrForSunrise = max(dhuhrWithMargin, summerSolstice.dhuhrWithMargin)
                dhuhrForMaghrib = latestDhuhr(whileLimited: { $0.isMaghribTooLate })
            } else {
                dhuhrForSunrise = latestDhuhr(whileLimited: { $0.isSunriseTooEarly })
                dhuhrForMaghrib = min(dhuhrWithMargin, summerSolstice.dhuhrWithMargin)
            }
        }
        return (dhuhrForSunrise - Self.longestHalfDay, dhuhrForMaghrib + Self.longestHalfDay)
    }

    private var isSunriseTooEarly: Bool {
        return sunriseWithMargin < dhuhrWithMargin - Self.longestHalfDay
    }

    private var isMaghribTooLate: Bool {
        return maghribWithMargin > dhuhrWithMargin + Self.longestHalfDay
    }

    /// The latest Dhuhr of this day and the days before it that a limit has applied without a
    /// break. After June 21 only the days since then count.
    private func latestDhuhr(whileLimited isLimited: (DiyanetSolarDay) -> Bool) -> Double {
        guard isLimited(self) else {
            return dhuhrWithMargin
        }
        var days = countDays(step: -1, while: isLimited)
        if daysFromSummerSolstice > 0 {
            days = min(days, daysFromSummerSolstice - 1)
        }
        return (0...days).map { adding(days: -$0).dhuhrWithMargin }.max() ?? dhuhrWithMargin
    }

    private var dhuhrWithMargin: Double {
        return transit + Double(Self.safetyMargins.dhuhr)
    }

    /// Before the 5 hour limit, see `limitedTimesWithMargins`
    private var sunriseWithMargin: Double {
        return transit - halfDay(altitude: sunriseAltitude) + Double(Self.safetyMargins.sunrise)
    }

    /// Before the 5 hour limit, see `limitedTimesWithMargins`
    private var maghribWithMargin: Double {
        return transit + halfDay(altitude: sunsetAltitude) + Double(Self.safetyMargins.maghrib)
    }

    // MARK: Position of the Sun

    private var sunriseAltitude: Angle {
        return Astronomical.sunriseSunsetAltitude(elevation: elevationFromHorizon.sunrise)
    }

    private var sunsetAltitude: Angle {
        return Astronomical.sunriseSunsetAltitude(elevation: elevationFromHorizon.sunset)
    }

    /// nil when the Sun doesn't rise or set
    private var sunrise: Double? {
        return halfArc(altitude: sunriseAltitude).map { transit - $0 }
    }

    /// nil when the Sun doesn't rise or set
    private var sunset: Double? {
        return halfArc(altitude: sunsetAltitude).map { transit + $0 }
    }

    /// When the Sun is this many degrees below the horizon before sunrise, nil when it doesn't go that low
    private func morning(angle: Double) -> Double? {
        return halfArc(altitude: Angle(-angle)).map { transit - $0 }
    }

    /// When the Sun is this many degrees below the horizon after sunset, nil when it doesn't go that low
    private func evening(angle: Double) -> Double? {
        return halfArc(altitude: Angle(-angle)).map { transit + $0 }
    }

    /// Minutes between transit and the Sun passing an altitude, nil when it stays above or below it
    private func halfArc(altitude: Angle) -> Double? {
        let cosine = cosineOfHourAngle(altitude: altitude)
        guard abs(cosine) <= 1 else {
            return nil
        }
        return Angle(radians: acos(cosine)).degrees * 4
    }

    /// Like `halfArc`, but 0 when the Sun stays below the altitude and 12 hours when it stays above
    private func halfDay(altitude: Angle) -> Double {
        if let halfArc = halfArc(altitude: altitude) {
            return halfArc
        }
        let staysBelow = cosineOfHourAngle(altitude: altitude) > 1
        return staysBelow ? 0 : Self.minutesPerDay / 2
    }

    private func cosineOfHourAngle(altitude: Angle) -> Double {
        let latitude = observer.latitudeAngle.radians
        return (sin(altitude.radians) - sin(latitude) * sin(declination.radians)) / (cos(latitude) * cos(declination.radians))
    }

    // MARK: Other days

    private func adding(days: Int) -> DiyanetSolarDay {
        return DiyanetSolarDay(
            startOfDay: startOfDay.addingTimeInterval(TimeInterval(days) * 24 * TimeInterval.hour),
            expectedTransit: expectedTransit,
            observer: observer,
            elevationFromHorizon: elevationFromHorizon)
    }

    /// The longest day of the same year. Diyanet always uses June 21, also when the solstice is a day
    /// earlier or later. Only used in the northern hemisphere.
    private var summerSolstice: DiyanetSolarDay {
        return adding(days: -daysFromSummerSolstice)
    }

    /// Negative before the solstice
    private var daysFromSummerSolstice: Int {
        let cal: Calendar = .gregorianUTC
        let year = cal.component(.year, from: startOfDay)
        guard let summerSolstice = cal.date(from: DateComponents(year: year, month: 6, day: 21)) else {
            return 0
        }
        return Int((startOfDay.timeIntervalSince(summerSolstice) / (24 * TimeInterval.hour)).rounded())
    }

    /// How many days in a row meet a condition, not counting this one. Goes forward with a
    /// step of 1 and back with -1, for half a year at most.
    private func countDays(step: Int, while condition: (DiyanetSolarDay) -> Bool) -> Int {
        var count = 0
        while count < 183, condition(adding(days: step * (count + 1))) {
            count += 1
        }
        return count
    }
}
