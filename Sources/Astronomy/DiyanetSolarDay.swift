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
   2. The day and the night are never shorter than 5 hours, see `horizonTimes`.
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
        self.transit = transit + 1440 * ((expectedTransit - transit) / 1440).rounded()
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

        let seventhOfTheNight = (tomorrowSunrise + 1440 - sunset) / 7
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
        let june21 = DiyanetSolarDay(
            startOfDay: startOfDay,
            expectedTransit: expectedTransit,
            observer: observer,
            elevationFromHorizon: ElevationFromHorizon(0)).june21
        guard let third = june21.thirdOfTheNight(fajrAngle: fajrAngle),
            let isha = june21.evening(angle: Self.internationalIshaAngle) else {
            return true
        }
        return isha >= june21.horizonTimes.maghrib + third
    }

    /* Fajr and Isha where Diyanet estimates them for part of the summer.

       An estimated Isha is a third of the night after Maghrib. An estimated Fajr is a little
       further from sunrise than that, by 18/16, the ratio of the angles for Fajr and Isha.
       Which days are estimated depends on the latitude:

       - From about 44.4° to 48.5° north, as in Milan, the Sun reaches the angle for Fajr on
         every night of the year. Only June 21 is estimated.
       - Further north, as in Berlin, there are weeks around June 21 when it doesn't, and all
         of those days are estimated. A third of the time from Maghrib to Fajr can't be
         measured then. The last night in spring that has a Fajr shows how large that third is
         compared to the time from Maghrib to sunrise, and the estimates keep that proportion.

       On the days before and after, Fajr and Isha move from the times by angle to the
       estimates in equal steps. This starts on the day the time by angle comes within 20
       minutes of the first or last estimate, and covers those 20 minutes. The rest of the
       year uses the times by angle. */
    private func timesWithSummerEstimates(_ parameters: CalculationParameters) -> Times? {
        let fajrAngle = parameters.fajrAngle
        // This far north Diyanet uses the 16° Isha angle everywhere, so `turkey` does here too
        let ishaAngle = min(parameters.ishaAngle, Self.internationalIshaAngle)
        let june21 = self.june21
        let hasNoFajr = { (day: DiyanetSolarDay) in day.morning(angle: fajrAngle) == nil }
        // How many days in a row before June 21 the Sun doesn't reach the angle for Fajr
        let springDays = june21.countDays(step: -1, while: hasNoFajr)

        let minutesFromMaghribToIsha: (DiyanetSolarDay) -> Double
        if let third = june21.thirdOfTheNight(fajrAngle: fajrAngle) {
            minutesFromMaghribToIsha = { _ in third }
        } else {
            let lastDayWithFajr = june21.adding(days: -springDays - 1)
            guard let third = lastDayWithFajr.thirdOfTheNight(fajrAngle: fajrAngle) else {
                return nil
            }
            let proportion = third / lastDayWithFajr.night
            minutesFromMaghribToIsha = { proportion * $0.night }
        }

        func estimate(_ day: DiyanetSolarDay) -> (fajr: Double, isha: Double) {
            let horizon = day.horizonTimes
            let minutes = minutesFromMaghribToIsha(day)
            return (horizon.sunrise - minutes * 18 / 16, horizon.maghrib + minutes)
        }

        // The estimated day closest to this one, which is this day if it is estimated itself
        let step = daysFromJune21 < 0 ? -1 : 1
        let estimatedDays = step < 0 ? springDays : june21.countDays(step: step, while: hasNoFajr)
        let daysToEstimate = max(abs(daysFromJune21) - estimatedDays, 0)
        let estimatedDay = adding(days: -step * daysToEstimate)
        var estimated = estimate(estimatedDay)

        if observer.latitude >= 60 {
            // As in `farNorthLimits`, June 21 has the earliest Fajr of the days before it and
            // the latest Isha of the days after it
            if step < 0 {
                estimated.fajr = max(estimated.fajr, estimate(june21).fajr)
            } else {
                estimated.isha = min(estimated.isha, estimate(june21).isha)
            }
        }

        /// The time for this day, on its way to `estimate` from `offset` minutes away
        func transition(to estimate: Double, from offset: Double, timeByAngle: (DiyanetSolarDay) -> Double?) -> Double? {
            guard daysToEstimate > 0 else {
                return estimate
            }
            let start = estimate + offset
            let length = estimatedDay.countDays(step: step) { day in
                guard let time = timeByAngle(day) else {
                    return true
                }
                return offset > 0 ? time <= start : time >= start
            }
            guard daysToEstimate <= length else {
                return timeByAngle(self)
            }
            return estimate + offset * Double(daysToEstimate) / Double(length)
        }

        guard let fajr = transition(to: estimated.fajr, from: 20, timeByAngle: { $0.morning(angle: fajrAngle) }),
            let isha = transition(to: estimated.isha, from: -20, timeByAngle: { $0.evening(angle: ishaAngle) }) else {
            return nil
        }

        let horizon = horizonTimes
        return Times(
            fajr: fajr,
            sunrise: horizon.sunrise - Double(Self.safetyMargins.sunrise),
            maghrib: horizon.maghrib - Double(Self.safetyMargins.maghrib),
            isha: isha)
    }

    /// A third of the time from Maghrib to Fajr, nil when there is no Fajr
    private func thirdOfTheNight(fajrAngle: Double) -> Double? {
        return morning(angle: fajrAngle).map { ($0 + 1440 - horizonTimes.maghrib) / 3 }
    }

    /// Minutes from Maghrib to sunrise
    private var night: Double {
        let horizon = horizonTimes
        return horizon.sunrise + 1440 - horizon.maghrib
    }

    // MARK: Sunrise and Maghrib with the 5 hour limit

    /// Sunrise and Maghrib with their safety margins, moved where needed so that the day and
    /// the night are at least 5 hours long. That includes days when the Sun doesn't rise or
    /// set at all. It makes a difference from about 60° north, around June 21 and in midwinter.
    ///
    /// Diyanet measures half of the 5 hours to each side of Dhuhr, and of the middle of the
    /// night. So in winter sunrise is at least 2.5 hours before Dhuhr, and in summer at most
    /// 9.5 hours.
    private var horizonTimes: (sunrise: Double, maghrib: Double) {
        let limits = observer.latitude >= 60
            ? farNorthLimits
            : (earliestSunrise: dhuhr - Self.longestHalfDay, latestMaghrib: dhuhr + Self.longestHalfDay)
        return (
            min(max(unlimitedSunrise, limits.earliestSunrise), dhuhr - Self.shortestHalfDay),
            max(min(unlimitedMaghrib, limits.latestMaghrib), dhuhr + Self.shortestHalfDay))
    }

    private static let shortestHalfDay = 2.5 * 60
    private static let longestHalfDay = 9.5 * 60

    /* The earliest sunrise and latest Maghrib that leave a 5 hour night, from 60° north. The
       limits are needed for a few weeks around June 21 in Helsinki, and for over three months
       in Tromsø.

       Dhuhr shifts by a few minutes during those weeks, and a limit that is a fixed time from
       Dhuhr shifts with it. In Diyanet's timetables from 60° north that is held back in two
       ways. Diyanet doesn't mention or explain this, it was found by comparing times:

       - Before June 21 the limit for sunrise is never earlier than on June 21. After June 21
         the limit for Maghrib is never later than on June 21.
       - Before June 21, once Maghrib is limited, its limit can move later but not earlier
         again. After June 21 the same goes for sunrise. */
    private var farNorthLimits: (earliestSunrise: Double, latestMaghrib: Double) {
        let june21 = self.june21
        if daysFromJune21 <= 0 {
            let latestDhuhr = self.latestDhuhr(whileLimited: { $0.unlimitedMaghrib > $0.dhuhr + Self.longestHalfDay })
            return (max(dhuhr, june21.dhuhr) - Self.longestHalfDay, latestDhuhr + Self.longestHalfDay)
        } else {
            let latestDhuhr = self.latestDhuhr(whileLimited: { $0.unlimitedSunrise < $0.dhuhr - Self.longestHalfDay })
            return (latestDhuhr - Self.longestHalfDay, min(dhuhr, june21.dhuhr) + Self.longestHalfDay)
        }
    }

    /// The latest Dhuhr of this day and the days before it that a limit has applied without a
    /// break. After June 21 only the days since then count.
    private func latestDhuhr(whileLimited isLimited: (DiyanetSolarDay) -> Bool) -> Double {
        guard isLimited(self) else {
            return dhuhr
        }
        var days = countDays(step: -1, while: isLimited)
        if daysFromJune21 > 0 {
            days = min(days, daysFromJune21 - 1)
        }
        return (0...days).map { adding(days: -$0).dhuhr }.max() ?? dhuhr
    }

    private var dhuhr: Double {
        return transit + Double(Self.safetyMargins.dhuhr)
    }

    private var unlimitedSunrise: Double {
        return transit - halfDay(altitude: sunriseAltitude) + Double(Self.safetyMargins.sunrise)
    }

    private var unlimitedMaghrib: Double {
        return transit + halfDay(altitude: sunsetAltitude) + Double(Self.safetyMargins.maghrib)
    }

    // MARK: Position of the Sun

    /// The Sun's altitude at sunrise and sunset, the same as in `SolarTime`
    private var sunriseAltitude: Angle {
        return Angle(-50.0 / 60.0) - Astronomical.elevationCorrection(elevationFromHorizon.sunrise)
    }

    private var sunsetAltitude: Angle {
        return Angle(-50.0 / 60.0) - Astronomical.elevationCorrection(elevationFromHorizon.sunset)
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
        return halfArc(altitude: altitude) ?? (cosineOfHourAngle(altitude: altitude) > 1 ? 0 : 720)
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

    /// June 21 of the same year, which Diyanet uses as the longest day
    private var june21: DiyanetSolarDay {
        return adding(days: -daysFromJune21)
    }

    /// Negative before June 21
    private var daysFromJune21: Int {
        let cal: Calendar = .gregorianUTC
        let year = cal.component(.year, from: startOfDay)
        guard let june21 = cal.date(from: DateComponents(year: year, month: 6, day: 21)) else {
            return 0
        }
        return Int((startOfDay.timeIntervalSince(june21) / (24 * TimeInterval.hour)).rounded())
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
