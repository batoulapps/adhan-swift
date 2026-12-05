//
//  SolarTime.swift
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

/* The sun's transit, rising and setting for one solar day at a location. Times are
   in hours from 0h UTC on `date`.

   Initialize with `init(date:coordinates:elevationFromHorizon:)` to get the solar day
   for a calendar date, and use `nextDay()` for the day after. */
struct SolarTime {
    let observer: Coordinates
    let solar: SolarCoordinates
    let transit: DateComponents
    let sunrise: DateComponents?
    let sunset: DateComponents?

    private let date: DateComponents

    private let expectedTransit: Date
    private let startOfDay: Date
    private let elevationFromHorizon: ElevationFromHorizon
    private let prevSolar: SolarCoordinates
    private let nextSolar: SolarCoordinates
    private let approxTransit: Double
    private let transitTime: Double

    /* The solar day for `date` at the location. This is the only place a calendar date
       is used: it becomes local noon in the location's time zone. A date the time zone
       skipped moves to the next date, and a repeated date gives its first occurrence. */
    init?(date: DateComponents, coordinates: Coordinates, elevationFromHorizon: ElevationFromHorizon = ElevationFromHorizon(0)) {
        guard abs(coordinates.longitude) <= 180,
            let year = date.year, let month = date.month, let day = date.day else {
            return nil
        }

        let localNoon: Date?
        if let timeZone = coordinates.timeZone {
            localNoon = Calendar.gregorian(in: timeZone).date(from: DateComponents(year: year, month: month, day: day, hour: 12))
        } else {
            // Without a time zone the location keeps local mean time, which is what
            // the longitude alone implies
            localNoon = Calendar.gregorianUTC.date(from: DateComponents(year: year, month: month, day: day))?
                .addingTimeInterval(TimeInterval.hour * 12 - SolarTime.localMeanTimeOffset(coordinates.longitude))
        }

        guard let localNoon else {
            return nil
        }
        self.init(expectedTransit: localNoon, coordinates: coordinates, elevationFromHorizon: elevationFromHorizon)
    }

    /* The transit nearest `expectedTransit` is used. */
    private init(expectedTransit: Date, coordinates: Coordinates, elevationFromHorizon: ElevationFromHorizon) {
        let cal: Calendar = .gregorianUTC
        let date = cal.dateComponents([.year, .month, .day], from: expectedTransit)
        let startOfDay = cal.startOfDay(for: expectedTransit)
        let expectedTransitHours = expectedTransit.timeIntervalSince(startOfDay) / TimeInterval.hour

        let julianDay = Astronomical.julianDay(dateComponents: date)
        let prevSolar = SolarCoordinates(julianDay: julianDay - 1)
        let solar = SolarCoordinates(julianDay: julianDay)
        let nextSolar = SolarCoordinates(julianDay: julianDay + 1)

        func transitHours(_ m0: Double) -> Double {
            return Astronomical.correctedTransit(
                approximateTransit: m0,
                longitude: coordinates.longitudeAngle,
                siderealTime: solar.apparentSiderealTime,
                rightAscension: solar.rightAscension,
                previousRightAscension: prevSolar.rightAscension,
                nextRightAscension: nextSolar.rightAscension
            )
        }

        // The approximate transit can be off by a few seconds, so correct the transits
        // on both sides of the expected time and keep the nearer one
        var m0Before = Astronomical.approximateTransit(
            longitude: coordinates.longitudeAngle,
            siderealTime: solar.apparentSiderealTime,
            rightAscension: solar.rightAscension,
            expectedTransit: expectedTransitHours / 24
        )

        if m0Before * 24 > expectedTransitHours {
            m0Before -= 1
        }

        let m0After = m0Before + 1
        let transitBefore = transitHours(m0Before)
        let transitAfter = transitHours(m0After)
        let m0: Double
        let transitTime: Double
        if abs(transitBefore - expectedTransitHours) <= abs(transitAfter - expectedTransitHours) {
            m0 = m0Before
            transitTime = transitBefore
        } else {
            m0 = m0After
            transitTime = transitAfter
        }

        /* Standard altitude of the Sun at apparent rising and setting, accounting
           for refraction (0°34') and the semidiameter (0°16'), from Astronomical
           Algorithms page 101. As in the text and in published prayer time
           tables, the Sun's parallax (8.8", about 1 second) is not included. */
        let solarAltitude = Angle(-50.0 / 60.0)
        // An observer elevated above the horizon sees the Sun rise earlier and set
        // later, since the visible horizon is lower and the Sun's rays are
        // refracted further.
        let sunriseAltitude = solarAltitude - Astronomical.elevationCorrection(elevationFromHorizon.sunrise)
        let sunsetAltitude = solarAltitude - Astronomical.elevationCorrection(elevationFromHorizon.sunset)

        self.date = date
        self.observer = coordinates
        self.solar = solar
        self.expectedTransit = expectedTransit
        self.startOfDay = startOfDay
        self.elevationFromHorizon = elevationFromHorizon
        self.prevSolar = prevSolar
        self.nextSolar = nextSolar
        self.approxTransit = m0

        let sunriseTime = Astronomical.correctedHourAngle(
            approximateTransit: m0,
            angle: sunriseAltitude,
            coordinates: coordinates,
            afterTransit: false,
            siderealTime: solar.apparentSiderealTime,
            rightAscension: solar.rightAscension,
            previousRightAscension: prevSolar.rightAscension,
            nextRightAscension: nextSolar.rightAscension,
            declination: solar.declination,
            previousDeclination: prevSolar.declination,
            nextDeclination: nextSolar.declination
        )
        let sunsetTime = Astronomical.correctedHourAngle(
            approximateTransit: m0,
            angle: sunsetAltitude,
            coordinates: coordinates,
            afterTransit: true,
            siderealTime: solar.apparentSiderealTime,
            rightAscension: solar.rightAscension,
            previousRightAscension: prevSolar.rightAscension,
            nextRightAscension: nextSolar.rightAscension,
            declination: solar.declination,
            previousDeclination: prevSolar.declination,
            nextDeclination: nextSolar.declination
        )

        self.transitTime = transitTime
        self.transit = date.settingHour(transitTime)!
        self.sunrise = date.settingHour(sunriseTime)
        self.sunset = date.settingHour(sunsetTime)
    }

    private static func localMeanTimeOffset(_ longitude: Double) -> TimeInterval {
        return longitude / 15 * TimeInterval.hour
    }

    /* The following solar day */
    func nextDay() -> SolarTime {
        return adding(days: 1)
    }

    /* The solar day a number of days away. A solar day is within about 30 seconds of
       24 hours, so even half a year away the transit nearest this one plus that many
       days is still that day's. */
    func adding(days: Int) -> SolarTime {
        let transitDate = startOfDay.addingTimeInterval(transitTime * TimeInterval.hour)
        return SolarTime(
            expectedTransit: transitDate.addingTimeInterval(TimeInterval(days) * 24 * TimeInterval.hour),
            coordinates: observer,
            elevationFromHorizon: elevationFromHorizon
        )
    }

    /* The same solar day at another latitude */
    func atLatitude(_ latitude: Double) -> SolarTime {
        let coordinates = Coordinates(latitude: latitude, longitude: observer.longitude, timeZone: observer.timeZone)
        return SolarTime(expectedTransit: expectedTransit, coordinates: coordinates, elevationFromHorizon: elevationFromHorizon)
    }

    /* The local date of this solar day, used for seasonal adjustments */
    var localDate: DateComponents {
        if let timeZone = observer.timeZone {
            return Calendar.gregorian(in: timeZone).dateComponents([.year, .month, .day], from: expectedTransit)
        }
        return Calendar.gregorianUTC.dateComponents([.year, .month, .day], from: expectedTransit.addingTimeInterval(SolarTime.localMeanTimeOffset(observer.longitude)))
    }

    func timeForSolarAngle(_ angle: Angle, afterTransit: Bool) -> DateComponents? {
        let hours = Astronomical.correctedHourAngle(
            approximateTransit: approxTransit,
            angle: angle,
            coordinates: observer,
            afterTransit: afterTransit,
            siderealTime: solar.apparentSiderealTime,
            rightAscension: solar.rightAscension,
            previousRightAscension: prevSolar.rightAscension,
            nextRightAscension: nextSolar.rightAscension,
            declination: solar.declination,
            previousDeclination: prevSolar.declination,
            nextDeclination: nextSolar.declination
        )
        return date.settingHour(hours)
    }

    // hours from transit
    func afternoon(shadowLength: Double) -> DateComponents? {
        // The noon shadow is cast when the sun is at transit, so use the
        // declination interpolated to transit rather than the one at 0h UT.
        // Transit can be up to a day away from 0h UT depending on longitude.
        let noonDeclination = Angle(Astronomical.interpolate(
            value: solar.declination.degrees,
            previousValue: prevSolar.declination.degrees,
            nextValue: nextSolar.declination.degrees,
            factor: transitTime / 24
        ))
        let tangent = Angle(fabs(observer.latitude - noonDeclination.degrees))
        let inverse = shadowLength + tan(tangent.radians)
        let angle = Angle(radians: atan(1.0 / inverse))

        // A valid afternoon time requires that the sun's disc is fully above
        // the horizon. The hourAngle calculation is based on the midpoint of
        // the sun's disc.
        let solarAngularDiameter = 32.0 / 60.0
        guard angle.degrees > solarAngularDiameter / 2 else {
            return nil
        }

        let maxAltitude = Astronomical.altitudeOfCelestialBody(
            observerLatitude: observer.latitudeAngle,
            declination: noonDeclination,
            localHourAngle: Angle(0)
        )

        // Confirm the sun's maximum altitude on this day actually reaches the computed angle.
        guard maxAltitude.degrees >= angle.degrees else {
            return nil
        }

        // Confirm the resulting time is after solar transit (noon) to ensure this is afternoon.
        guard let result = timeForSolarAngle(angle, afterTransit: true),
            let resultDate = Calendar.gregorianUTC.date(from: result),
            let transitDate = Calendar.gregorianUTC.date(from: transit),
            resultDate > transitDate else {
                return nil
        }

        return result
    }
}
