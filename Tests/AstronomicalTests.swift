//
//  AstronomicalTests.swift
//  Adhan
//
//  Created by Ameir Al-Zoubi on 2/21/16.
//  Copyright © 2016 Batoul Apps. All rights reserved.
//

import XCTest
@testable import Adhan

fileprivate extension DateComponents {
    var timeIntervalSinceMidnight: TimeInterval {
        let hourValue = Double(hour ?? 0)
        let minuteValue = Double(minute ?? 0)
        let secondValue = Double(second ?? 0)
        
        return (hourValue * 60 * 60) + (minuteValue * 60) + secondValue
    }

    func timeString() -> String {
        let hourValue = hour ?? 0
        let minuteValue = minute ?? 0
        let secondValue = second ?? 0

        // round to the nearest minute
        let roundedMinutes = Int(Double(minuteValue) + (Double(secondValue)/60).rounded())

        return String(format: "%d:%02d", hourValue, roundedMinutes)
    }
}

class AstronomicalTests: XCTestCase {
    
    func testSolarCoordinates() {
        
        // values from Astronomical Algorithms page 165
        
        var jd = Astronomical.julianDay(year: 1992, month: 10, day: 13)
        var solar = SolarCoordinates(julianDay: jd)
        
        var T = Astronomical.julianCentury(julianDay: jd)
        var L0 = Astronomical.meanSolarLongitude(julianCentury: T)
        var ε0 = Astronomical.meanObliquityOfTheEcliptic(julianCentury: T)
        let εapp = Astronomical.apparentObliquityOfTheEcliptic(julianCentury: T, meanObliquityOfTheEcliptic: ε0)
        let M = Astronomical.meanSolarAnomaly(julianCentury: T)
        let C = Astronomical.solarEquationOfTheCenter(julianCentury: T, meanAnomaly: M)
        let λ = Astronomical.apparentSolarLongitude(julianCentury: T, meanLongitude: L0)
        let δ = solar.declination
        let α = solar.rightAscension.unwound()
        
        XCTAssertEqual(T, -0.072183436,
            accuracy: 0.00000000001)
        
        XCTAssertEqual(L0.degrees, 201.80720,
            accuracy: 0.00001)
        
        XCTAssertEqual(ε0.degrees, 23.44023,
            accuracy: 0.00001)
        
        XCTAssertEqual(εapp.degrees, 23.43999,
            accuracy: 0.00001)
        
        XCTAssertEqual(M.degrees, 278.99397,
            accuracy: 0.00001)
        
        XCTAssertEqual(C.degrees, -1.89732,
            accuracy: 0.00001)
        
        // lower accuracy than desired
        XCTAssertEqual(λ.degrees, 199.90895,
            accuracy: 0.00002)
        
        XCTAssertEqual(δ.degrees, -7.78507,
            accuracy: 0.00001)
        
        XCTAssertEqual(α.degrees, 198.38083,
            accuracy: 0.00001)
        
        // values from Astronomical Algorithms page 88
        
        jd = Astronomical.julianDay(year: 1987, month: 4, day: 10)
        solar = SolarCoordinates(julianDay: jd)
        T = Astronomical.julianCentury(julianDay: jd)
        
        let θ0 = Astronomical.meanSiderealTime(julianCentury: T)
        let θapp = solar.apparentSiderealTime
        let Ω = Astronomical.ascendingLunarNodeLongitude(julianCentury: T)
        ε0 = Astronomical.meanObliquityOfTheEcliptic(julianCentury: T)
        L0 = Astronomical.meanSolarLongitude(julianCentury: T)
        let Lp = Astronomical.meanLunarLongitude(julianCentury: T)
        let ΔΨ = Astronomical.nutationInLongitude(solarLongitude: L0, lunarLongitude: Lp, ascendingNode: Ω)
        let Δε = Astronomical.nutationInObliquity(solarLongitude: L0, lunarLongitude: Lp, ascendingNode: Ω)
        let ε = Angle(ε0.degrees + Δε)
        
        XCTAssertEqual(θ0.degrees, 197.693195,
            accuracy: 0.000001)
        
        XCTAssertEqual(θapp.degrees, 197.6922295833,
            accuracy: 0.0001)
        
        // values from Astronomical Algorithms page 148
        
        XCTAssertEqual(Ω.degrees, 11.2531,
            accuracy: 0.0001)
        
        XCTAssertEqual(ΔΨ, -0.0010522,
            accuracy:  0.0001)
        
        XCTAssertEqual(Δε, 0.0026230556,
            accuracy: 0.00001)
        
        XCTAssertEqual(ε0.degrees, 23.4409463889,
            accuracy: 0.000001)
        
        XCTAssertEqual(ε.degrees, 23.4435694444,
            accuracy: 0.00001)
    }
    
    func testAltitudeOfCelestialBody() {
        let φ: Angle = 38 + (55 / 60) + (17.0 / 3600)
        let δ: Angle = -6 - (43 / 60) - (11.61 / 3600)
        let H: Angle = 64.352133
        let h = Astronomical.altitudeOfCelestialBody(observerLatitude: φ, declination: δ, localHourAngle: H)
        XCTAssertEqual(h.degrees, 15.1249,
            accuracy: 0.0001)
    }
    
    func testTransitAndHourAngle() {
        // values from Astronomical Algorithms page 103
        let longitude: Angle = -71.0833
        let Θ: Angle = 177.74208
        let α1: Angle = 40.68021
        let α2: Angle = 41.73129
        let α3: Angle = 42.78204
        let m0 = Astronomical.approximateTransit(longitude: longitude, siderealTime: Θ, rightAscension: α2)
        
        XCTAssertEqual(m0, 0.81965,
            accuracy: 0.00001)
        
        let transit = Astronomical.correctedTransit(approximateTransit: m0, longitude: longitude, siderealTime: Θ, rightAscension: α2, previousRightAscension: α1, nextRightAscension: α3) / 24
        
        XCTAssertEqual(transit, 0.81980,
            accuracy: 0.00001)
        
        let δ1: Angle = 18.04761
        let δ2: Angle = 18.44092
        let δ3: Angle = 18.82742
        
        let rise = Astronomical.correctedHourAngle(approximateTransit: m0, angle: -0.5667, coordinates: Coordinates(latitude: 42.3333, longitude: longitude.degrees), afterTransit: false, siderealTime: Θ,
            rightAscension: α2, previousRightAscension: α1, nextRightAscension: α3, declination: δ2, previousDeclination: δ1, nextDeclination: δ3) / 24
        XCTAssertEqual(rise, 0.51766,
            accuracy: 0.00001)
    }
    
    func testSolarTime() {
        /*
        Comparison values generated from http://aa.usno.navy.mil/rstt/onedaytable?form=1&ID=AA&year=2015&month=7&day=12&state=NC&place=raleigh
        */
        
        let coordinates = Coordinates(latitude: 35 + 47/60, longitude: -78 - 39/60)
        let solar = SolarTime(date: date(year: 2015, month: 7, day: 12, hours: 0), coordinates: coordinates)!
        
        let transit = solar.transit
        let sunrise = solar.sunrise!
        let sunset = solar.sunset!
        let twilightStart = solar.timeForSolarAngle(-6, afterTransit: false)!
        let twilightEnd = solar.timeForSolarAngle(-6, afterTransit: true)!
        let invalid = solar.timeForSolarAngle(-36, afterTransit: true)
        XCTAssertEqual(twilightStart.timeString(), "9:38")
        XCTAssertEqual(sunrise.timeString(), "10:08")
        XCTAssertEqual(transit.timeString(), "17:20")
        XCTAssertEqual(sunset.timeString(), "24:32")
        XCTAssertEqual(twilightEnd.timeString(), "25:02")
        XCTAssertNil(invalid)
    }

    // Skyfield 1.55, almanac.find_transits, JPL DE440s, WGS84 at the equator
    // and sea level. Allow two seconds for the solar model and predicted UT1.
    private func assertTransit(_ solar: SolarTime, at utc: String, file: StaticString = #filePath, line: UInt = #line) throws {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let reference = try XCTUnwrap(formatter.date(from: utc), file: file, line: line)
        XCTAssertEqual(solar.unroundedTransit.timeIntervalSince(reference), 0, accuracy: 2, file: file, line: line)
    }

    func testCloserTransitNearlyTwelveHoursFromNoon() throws {
        let coordinates = Coordinates(latitude: 0, longitude: 89.025, timeZone: TimeZone(secondsFromGMT: -6 * 3600))
        let solar = try XCTUnwrap(SolarTime(date: date(year: 2027, month: 9, day: 13), coordinates: coordinates))
        let previous = solar.adding(days: -1)
        try assertTransit(previous, at: "2027-09-13T05:59:59.457Z")
        try assertTransit(solar, at: "2027-09-14T05:59:38.068Z")

        let noon = try XCTUnwrap(ISO8601DateFormatter().date(from: "2027-09-13T12:00:00-06:00"))
        XCTAssertLessThan(solar.unroundedTransit.timeIntervalSince(noon), noon.timeIntervalSince(previous.unroundedTransit))
    }

    func testConsecutiveTransitsOnSameUTCDate() throws {
        let coordinates = Coordinates(latitude: 0, longitude: 179, timeZone: TimeZone(secondsFromGMT: 0))
        let solar = try XCTUnwrap(SolarTime(date: date(year: 2027, month: 9, day: 13), coordinates: coordinates))
        let next = solar.nextDay()
        try assertTransit(solar, at: "2027-09-13T00:00:10.790Z")
        try assertTransit(next, at: "2027-09-13T23:59:49.421Z")

        // Within the model's uncertainty, check the choice against its own
        // full-precision instants. Whole seconds would give a tie.
        let noon = try XCTUnwrap(ISO8601DateFormatter().date(from: "2027-09-13T12:00:00Z"))
        XCTAssertLessThan(noon.timeIntervalSince(solar.unroundedTransit), next.unroundedTransit.timeIntervalSince(noon))
    }

    func testStepsOverUTCDateWithoutTransit() throws {
        let coordinates = Coordinates(latitude: 0, longitude: 179, timeZone: TimeZone(secondsFromGMT: 0))
        let solar = try XCTUnwrap(SolarTime(date: date(year: 2027, month: 12, day: 17), coordinates: coordinates))
        let followingDate = try XCTUnwrap(SolarTime(date: date(year: 2027, month: 12, day: 18), coordinates: coordinates))
        try assertTransit(solar.adding(days: -1), at: "2027-12-16T23:59:42.831Z")
        try assertTransit(solar, at: "2027-12-18T00:00:12.066Z")
        try assertTransit(followingDate, at: "2027-12-18T00:00:12.066Z")
        try assertTransit(solar.nextDay(), at: "2027-12-19T00:00:41.496Z")
    }

    func testHourAngleConvergesNearLowerCulmination() {
        // Reference times are when the Sun's geometric altitude reaches the angle,
        // computed with JPL DE440 (Skyfield). On these nights the Sun only just
        // reaches the angle, where a single correction of the approximate time
        // left the result about 3 minutes off.
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let cases: [(coordinates: Coordinates, date: DateComponents, angle: Angle, afterTransit: Bool, reference: Date)] = [
            // Anchorage, Fajr at 18°
            (Coordinates(latitude: 61.2181, longitude: -149.9003), date(year: 2024, month: 8, day: 25), -18, false, formatter.date(from: "2024-08-25T10:33:36.180Z")!),
            // Glasgow, Isha at 18°
            (Coordinates(latitude: 55.8642, longitude: -4.2518), date(year: 2028, month: 8, day: 9), -18, true, formatter.date(from: "2028-08-09T23:35:54.924Z")!)
        ]
        for testCase in cases {
            let solar = SolarTime(date: testCase.date, coordinates: testCase.coordinates)!
            let components = solar.timeForSolarAngle(testCase.angle, afterTransit: testCase.afterTransit)!
            let time = Calendar.gregorianUTC.date(from: components)!
            XCTAssertEqual(time.timeIntervalSince(testCase.reference), 0, accuracy: 10)
        }
    }
    
    func testRightAscensionEdgeCase() {
        let coordinates = Coordinates(latitude: 35 + 47/60, longitude: -78 - 39/60)
        let solar = [Int](0...365).map { SolarTime(date: date(year: 2016, month: 0, day: $0, hours: 0), coordinates: coordinates)! }
        for (index, time) in solar.enumerated() {
            if index > 0 {
                let previousTime = solar[index-1]

                let transit1 = time.transit.timeIntervalSinceMidnight
                let transit2 = previousTime.transit.timeIntervalSinceMidnight

                // transit from one day to another should not differ more than one minute
                XCTAssertLessThan(fabs(transit1 - transit2), 60)

                let sunrise1 = time.sunrise!.timeIntervalSinceMidnight
                let sunrise2 = previousTime.sunrise!.timeIntervalSinceMidnight

                let sunset1 = time.sunset!.timeIntervalSinceMidnight
                let sunset2 = previousTime.sunset!.timeIntervalSinceMidnight

                // sunrise and sunset from one day to another should not differ more than two minutes
                XCTAssertLessThan(fabs(sunrise1 - sunrise2), 2 * 60)
                XCTAssertLessThan(fabs(sunset1 - sunset2), 2 * 60)
            }
        }
    }

    func testApproximateTransitNearestToExpectedTransit() {
        // With these values the transit falls at 0.98 of the UTC day
        XCTAssertEqual(Astronomical.approximateTransit(longitude: 0, siderealTime: 0, rightAscension: 352.8, expectedTransit: 0.6), 0.98, accuracy: 0.0001)
        // Near the start of the day, the previous day's transit is nearer
        XCTAssertEqual(Astronomical.approximateTransit(longitude: 0, siderealTime: 0, rightAscension: 352.8, expectedTransit: 0.01), -0.02, accuracy: 0.0001)
        // Near the end of the day, the next day's transit is nearer
        XCTAssertEqual(Astronomical.approximateTransit(longitude: 0, siderealTime: 0, rightAscension: 7.2, expectedTransit: 0.99), 1.02, accuracy: 0.0001)
    }

    func testApproximateTransitNearDateLine() {
        // On Dec 1, 2025 for a location at longitude ~177°E, the solar transit falls just
        // before UTC midnight. The raw (alpha2 + Lw - theta0) / 360 value is a tiny negative
        // number (~-0.000028), which normalizedToScale wraps to ~0.9999 — placing the transit
        // at 23:59 UTC (local noon the *next* local day) instead of ~00:00 UTC (local noon on
        // the requested date). The fix detects this by comparing against the expected transit
        // for the longitude and adjusting by one cycle when they differ by more than half a day.
        let jd = Astronomical.julianDay(year: 2025, month: 12, day: 1)
        let solar = SolarCoordinates(julianDay: jd)
        let longitude: Angle = 177.2401196144623
        let m0 = Astronomical.approximateTransit(longitude: longitude, siderealTime: solar.apparentSiderealTime, rightAscension: solar.rightAscension)
        // After fix: m0 should be near 0 (transit just before/after UTC midnight = local noon Dec 1),
        // not near 1 (which would be 23:59 UTC = local noon Dec 2).
        XCTAssertLessThan(fabs(m0), 0.1, "approximateTransit near date line returned \(m0), expected value near 0")
    }

    func testSolarTimeContinuityNearDateLine() {
        // Near the International Date Line, the solar transit crosses UTC midnight on certain dates,
        // causing approximateTransit to wrap to the wrong cycle without the fix. This produces ~24h
        // jumps in raw transit/sunrise/sunset values between consecutive days (e.g. Dec 1 → Dec 2,
        // 2025 at this longitude), which breaks night-duration and safe fajr/isha calculations.
        let coordinates = Coordinates(latitude: 42.74674252600066, longitude: 177.2401196144623)
        var previousTime: SolarTime? = nil
        for i in 0...364 {
            let d = date(year: 2025, month: 11, day: 1 + i)
            guard let time = SolarTime(date: d, coordinates: coordinates) else { continue }
            if let prev = previousTime {
                let transit1 = time.transit.timeIntervalSinceMidnight
                let transit2 = prev.transit.timeIntervalSinceMidnight

                // transit from one day to another should not differ more than one minute
                XCTAssertLessThan(fabs(transit1 - transit2), 60)

                let sunrise1 = time.sunrise!.timeIntervalSinceMidnight
                let sunrise2 = prev.sunrise!.timeIntervalSinceMidnight

                let sunset1 = time.sunset!.timeIntervalSinceMidnight
                let sunset2 = prev.sunset!.timeIntervalSinceMidnight

                // sunrise and sunset from one day to another should not differ more than two minutes
                XCTAssertLessThan(fabs(sunrise1 - sunrise2), 2 * 60)
                XCTAssertLessThan(fabs(sunset1 - sunset2), 2 * 60)
            }
            previousTime = time
        }
    }
    
    func testCalendricalDate() {
        // generated from http://aa.usno.navy.mil/data/docs/RS_OneYear.php for KUKUIHAELE, HAWAII
        let coordinates = Coordinates(latitude: 20 + 7/60, longitude: -155 - 34/60)
        let day1solar = SolarTime(date: date(year: 2015, month: 4, day: 2, hours: 0), coordinates: coordinates)!
        let day2solar = SolarTime(date: date(year: 2015, month: 4, day: 3, hours: 0), coordinates: coordinates)!
        
        let day1 = day1solar.sunrise!
        let day2 = day2solar.sunrise!
        
        XCTAssertEqual(day1.timeString(), "16:15")
        XCTAssertEqual(day2.timeString(), "16:14")
    }
    
    func testInterpolation() {
        
        // values from Astronomical Algorithms page 25
        
        let interpolatedValue = Astronomical.interpolate(value: 0.877366, previousValue: 0.884226, nextValue: 0.870531, factor: 4.35/24)
        XCTAssertEqual(interpolatedValue, 0.876125,
                                            accuracy: 0.000001)
        
        let i1 = Astronomical.interpolate(value: 1, previousValue: -1, nextValue: 3, factor: 0.6)
        XCTAssertEqual(i1, 2.2, accuracy: 0.000001)
    }
    
    func testAngleInterpolation() {
        let i1 = Astronomical.interpolateAngles(value: 1, previousValue: -1, nextValue: 3, factor: 0.6)
        XCTAssertEqual(i1.degrees, 2.2, accuracy: 0.000001)
        
        let i2 = Astronomical.interpolateAngles(value: 1, previousValue: 359, nextValue: 3, factor: 0.6)
        XCTAssertEqual(i2.degrees, 2.2, accuracy: 0.000001)
    }
    
    func testJulianDay() {
        /*
        Comparison values generated from http://aa.usno.navy.mil/data/docs/JulianDate.php
        */
        
        XCTAssertEqual(Astronomical.julianDay(year: 2010, month: 1, day: 2), 2455198.500000)
        XCTAssertEqual(Astronomical.julianDay(year: 2011, month: 2, day: 4), 2455596.500000)
        XCTAssertEqual(Astronomical.julianDay(year: 2012, month: 3, day: 6), 2455992.500000)
        XCTAssertEqual(Astronomical.julianDay(year: 2013, month: 4, day: 8), 2456390.500000)
        XCTAssertEqual(Astronomical.julianDay(year: 2014, month: 5, day: 10), 2456787.500000)
        XCTAssertEqual(Astronomical.julianDay(year: 2015, month: 6, day: 12), 2457185.500000)
        XCTAssertEqual(Astronomical.julianDay(year: 2016, month: 7, day: 14), 2457583.500000)
        XCTAssertEqual(Astronomical.julianDay(year: 2017, month: 8, day: 16), 2457981.500000)
        XCTAssertEqual(Astronomical.julianDay(year: 2018, month: 9, day: 18), 2458379.500000)
        XCTAssertEqual(Astronomical.julianDay(year: 2019, month: 10, day: 20), 2458776.500000)
        XCTAssertEqual(Astronomical.julianDay(year: 2020, month: 11, day: 22), 2459175.500000)
        XCTAssertEqual(Astronomical.julianDay(year: 2021, month: 12, day: 24), 2459572.500000)
        
        let jdVal = 2457215.67708333
        XCTAssertEqual(Astronomical.julianDay(year: 2015, month: 7, day: 12, hours: 4.25), jdVal, accuracy: 0.000001)
        
        var components = DateComponents()
        components.year = 2015
        components.month = 7
        components.day = 12
        components.hour = 4
        components.minute = 15
        XCTAssertEqual(Astronomical.julianDay(dateComponents: components), jdVal, accuracy: 0.000001)
        
        XCTAssertEqual(Astronomical.julianDay(year: 2015, month: 7, day: 12, hours: 8.0), 2457215.833333, accuracy: 0.000001)
        XCTAssertEqual(Astronomical.julianDay(year: 1992, month: 10, day: 13, hours: 0.0), 2448908.5, accuracy: 0.000001)

        XCTAssertEqual(Astronomical.julianDay(dateComponents: DateComponents()), 1721425.5, accuracy: 0.000001)
    }
    
    func testJulianHours() {
        let j1 = Astronomical.julianDay(year: 2010, month: 1, day: 3)
        let j2 = Astronomical.julianDay(year: 2010, month: 1, day: 1, hours: 48)
        XCTAssertEqual(j1, j2)
    }
    
    func testLeapYear() {
        XCTAssertFalse(Astronomical.isLeapYear(2015))
        XCTAssertTrue(Astronomical.isLeapYear(2016))
        XCTAssertTrue(Astronomical.isLeapYear(1600))
        XCTAssertTrue(Astronomical.isLeapYear(2000))
        XCTAssertTrue(Astronomical.isLeapYear(2400))
        XCTAssertFalse(Astronomical.isLeapYear(1700))
        XCTAssertFalse(Astronomical.isLeapYear(1800))
        XCTAssertFalse(Astronomical.isLeapYear(1900))
        XCTAssertFalse(Astronomical.isLeapYear(2100))
        XCTAssertFalse(Astronomical.isLeapYear(2200))
        XCTAssertFalse(Astronomical.isLeapYear(2300))
        XCTAssertFalse(Astronomical.isLeapYear(2500))
        XCTAssertFalse(Astronomical.isLeapYear(2600))
    }
    
    func daysSinceSolsticeTest(_ value: Int, year: Int, month: Int, day: Int, latitude: Double) {
        // For Northern Hemisphere start from December 21
        // (DYY=0 for December 21, and counting forward, DYY=11 for January 1 and so on).
        // For Southern Hemisphere start from June 21
        // (DYY=0 for June 21, and counting forward)
        
        let cal = Calendar(identifier: Calendar.Identifier.gregorian)
        let dateComponents = date(year: year, month: month, day: day)
        let dayOfYear = (cal as NSCalendar).ordinality(of: .day, in: .year, for: cal.date(from: dateComponents as DateComponents)!)
        XCTAssertEqual(Astronomical.daysSinceSolstice(dayOfYear: dayOfYear, year: dateComponents.year!, latitude: latitude), value)
    }
    
    func testDaysSinceSolstice() {
        daysSinceSolsticeTest(11, year: 2016, month: 1, day: 1, latitude: 1)
        daysSinceSolsticeTest(10, year: 2015, month: 12, day: 31, latitude: 1)
        daysSinceSolsticeTest(10, year: 2016, month: 12, day: 31, latitude: 1)
        daysSinceSolsticeTest(0, year: 2016, month: 12, day: 21, latitude: 1)
        daysSinceSolsticeTest(1, year: 2016, month: 12, day: 22, latitude: 1)
        daysSinceSolsticeTest(71, year: 2016, month: 3, day: 1, latitude: 1)
        daysSinceSolsticeTest(70, year: 2015, month: 3, day: 1, latitude: 1)
        daysSinceSolsticeTest(365, year: 2016, month: 12, day: 20, latitude: 1)
        daysSinceSolsticeTest(364, year: 2015, month: 12, day: 20, latitude: 1)
        
        daysSinceSolsticeTest(0, year: 2015, month: 6, day: 21, latitude: -1)
        daysSinceSolsticeTest(0, year: 2016, month: 6, day: 21, latitude: -1)
        daysSinceSolsticeTest(364, year: 2015, month: 6, day: 20, latitude: -1)
        daysSinceSolsticeTest(365, year: 2016, month: 6, day: 20, latitude: -1)
    }
}
