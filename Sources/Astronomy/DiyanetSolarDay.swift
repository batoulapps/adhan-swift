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
    /// Times without the safety margins, which are added with the method's adjustments
    struct TimesBeforeMargins {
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

    static let fajrAngle = 18.0
    /// The angle for Isha in Turkey and other countries that don't reach north of about 44.4°
    static let ishaAngle = 17.0
    /// The angle for Isha in countries that do
    static let internationalIshaAngle = 16.0

    /// Added to all times. Diyanet's timetables are 1.2 seconds later than this calculation,
    /// which decides how some times round to the minute.
    private static let timetableOffset = 1.2 / 60

    /// How far the times by angle are from the summer estimates when they start moving to them
    private static let transitionMinutes = 20.0

    /// From here north the 5 hour limit and the summer estimates have extra rules, see `shortestNightLimits`
    private static let farNorthLatitude = 60.0

    /// How much further an estimated Fajr is from sunrise than an estimated Isha is from Maghrib
    private static let fajrToIshaRatio = fajrAngle / internationalIshaAngle

    private static let minutesPerDay = 24.0 * 60
    /// How long the Earth takes to turn by one degree
    private static let minutesPerDegree = minutesPerDay / 360

    /// Half a year
    private static let maximumSearchDays = 183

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
        let transit = -hourAngle.degrees * Self.minutesPerDegree + Self.timetableOffset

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
    func times(calculationParameters parameters: CalculationParameters) -> TimesBeforeMargins? {
        let hasEstimates = hasSummerEstimates(fajrAngle: parameters.fajrAngle)
        return hasEstimates ? timesWithSummerEstimates(parameters) : timesFromAngles(parameters)
    }

    /// Asr, nil when the Sun stays below the horizon all day and there is no shadow
    func asr(shadowLength: Double) -> Double? {
        guard abs(observer.latitude - declination.degrees) < 90 else {
            return nil
        }
        let altitude = Astronomical.asrAltitude(
            observerLatitude: observer.latitudeAngle,
            declination: declination,
            shadowLength: shadowLength)
        return halfArc(altitude: altitude).map { transit + $0 }
    }

    /// Fajr and Isha by their angles, where Diyanet doesn't estimate them.
    ///
    /// South of about 48.5° south, as in Ushuaia, there are summer nights when the Sun doesn't
    /// go far enough below the horizon for one or both. Diyanet publishes no time then, so
    /// they are a seventh of the night from sunrise and sunset, which is what
    /// `HighLatitudeRule` recommends at these latitudes.
    private func timesFromAngles(_ parameters: CalculationParameters) -> TimesBeforeMargins? {
        guard let sunrise, let sunset,
            let fajr = morning(angle: parameters.fajrAngle) ?? seventhOfTheNightBeforeSunrise,
            let isha = evening(angle: parameters.ishaAngle) ?? seventhOfTheNightAfterSunset else {
            return nil
        }
        return TimesBeforeMargins(fajr: fajr, sunrise: sunrise, maghrib: sunset, isha: isha)
    }

    /// The start of the last seventh of the night that ends at this day's sunrise
    private var seventhOfTheNightBeforeSunrise: Double? {
        guard let sunrise, let yesterdaySunset = adding(days: -1).sunset else {
            return nil
        }
        let night = sunrise + Self.minutesPerDay - yesterdaySunset
        return sunrise - night / 7
    }

    /// The end of the first seventh of the night that starts at this day's sunset
    private var seventhOfTheNightAfterSunset: Double? {
        guard let sunset, let tomorrowSunrise = adding(days: 1).sunrise else {
            return nil
        }
        let night = tomorrowSunrise + Self.minutesPerDay - sunset
        return sunset + night / 7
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
    private func timesWithSummerEstimates(_ parameters: CalculationParameters) -> TimesBeforeMargins? {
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
        return TimesBeforeMargins(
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
            let hasNoFajr = { (day: DiyanetSolarDay) in day.morning(angle: fajrAngle) == nil }
            // Each side is searched even when June 21 has a Fajr. Around 48.56° north the Sun can
            // reach the angle on June 21 and not on June 22.
            let daysBefore = summerSolstice.countDays(step: -1, while: hasNoFajr)
            let daysAfter = summerSolstice.countDays(step: 1, while: hasNoFajr)

            var lastDayWithFajr = summerSolstice
            if hasNoFajr(summerSolstice) {
                lastDayWithFajr = summerSolstice.adding(days: -daysBefore - 1)
            }
            guard let third = lastDayWithFajr.thirdOfTheNight(fajrAngle: fajrAngle) else {
                return nil
            }
            self.days = -daysBefore...daysAfter
            self.summerSolstice = summerSolstice
            self.proportion = third / lastDayWithFajr.limitedTimesWithMargins.night
        }

        func estimate(daysFromSummerSolstice days: Int) -> (fajr: Double, isha: Double) {
            let day = summerSolstice.adding(days: days)
            let horizon = day.limitedTimesWithMargins
            let minutes = proportion * horizon.night
            var estimate = (fajr: horizon.sunrise - minutes * DiyanetSolarDay.fajrToIshaRatio, isha: horizon.maghrib + minutes)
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

    // MARK: Sunrise and Maghrib with the 5 hour limit

    private struct LimitedTimes {
        let sunrise: Double
        let maghrib: Double

        /// Minutes from Maghrib to sunrise
        var night: Double {
            return sunrise + DiyanetSolarDay.minutesPerDay - maghrib
        }
    }

    /// Sunrise and Maghrib with their safety margins, moved where needed so that the day and
    /// the night are at least 5 hours long. That includes days when the Sun doesn't rise or
    /// set at all. It makes a difference from about 60° north, around June 21 and in midwinter.
    ///
    /// Diyanet measures half of the 5 hours to each side of Dhuhr, and of the middle of the
    /// night. So in winter sunrise is at least 2.5 hours before Dhuhr, and in summer at most
    /// 9.5 hours.
    private var limitedTimesWithMargins: LimitedTimes {
        let (earliestSunrise, latestMaghrib) = shortestNightLimits
        let latestSunrise = dhuhrWithMargin - Self.shortestHalfDay
        let earliestMaghrib = dhuhrWithMargin + Self.shortestHalfDay
        return LimitedTimes(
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
        let firstDay = daysFromSummerSolstice > 0 ? 1 - daysFromSummerSolstice : -Self.maximumSearchDays
        var latest = dhuhrWithMargin
        for days in stride(from: 0, through: firstDay, by: -1) {
            let day = adding(days: days)
            guard isLimited(day) else {
                break
            }
            latest = max(latest, day.dhuhrWithMargin)
        }
        return latest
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
        return Angle(radians: acos(cosine)).degrees * Self.minutesPerDegree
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
        return Astronomical.cosineOfHourAngle(
            observerLatitude: observer.latitudeAngle,
            declination: declination,
            altitude: altitude)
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
        while count < Self.maximumSearchDays, condition(adding(days: step * (count + 1))) {
            count += 1
        }
        return count
    }
}
