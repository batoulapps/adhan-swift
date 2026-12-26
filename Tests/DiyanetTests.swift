//
//  DiyanetTests.swift
//  AdhanTests
//
//  Copyright © 2026 Batoul Apps. All rights reserved.
//

import XCTest
@testable import Adhan

/* Compares the turkey and diyanetInternational methods with the timetables Diyanet publishes, for
   2027 at https://namazvakitleri.diyanet.gov.tr/tr-TR/<id> and for 2026 at
   https://awqatsalah.com. See DIYANET.md. */
class DiyanetTests: XCTestCase {
    private struct City: Decodable {
        let city: String
        /// Nil for the points in the Atlantic
        let country: String?
        let id: Int
        let latitude: Double
        let longitude: Double
        let ishaAngle: Double
        /// Day of the year and the offset from UTC in minutes from that day on
        let utcOffsets: [[Int]]
        /// Fajr, sunrise, Dhuhr, Asr, Maghrib and Isha in local time for each day of the year
        let times: [String]

        var coordinates: Coordinates {
            return Coordinates(latitude: latitude, longitude: longitude)
        }
    }

    private let prayers: [Prayer] = [.fajr, .sunrise, .dhuhr, .asr, .maghrib, .isha]
    private let calendar: Calendar = .gregorianUTC

    private func cities(_ file: String) throws -> [City] {
        let url = try XCTUnwrap(Bundle.module.url(forResource: file, withExtension: "json", subdirectory: "Diyanet"))
        return try JSONDecoder().decode([City].self, from: Data(contentsOf: url))
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> DateComponents {
        return DateComponents(year: year, month: month, day: day)
    }

    private func minutes(_ first: Date, _ second: Date) -> Double {
        return second.timeIntervalSince(first) / 60
    }

    /// Compares a year with its published timetable. Returns how many times differ, and
    /// fails when one does by more than `allowed` minutes.
    private func differences(_ city: City, year: Int, method: CalculationMethod, allowed: Int) throws -> Int {
        XCTAssertEqual(city.times.count, 365)
        let startOfYear = try XCTUnwrap(calendar.date(from: date(year, 1, 1)))
        let params = method.params
        var differences = 0

        for (index, line) in city.times.enumerated() {
            let day = startOfYear.addingTimeInterval(Double(index) * 24 * 60 * 60)
            let components = calendar.dateComponents([.year, .month, .day], from: day)
            let offset = try XCTUnwrap(city.utcOffsets.last { $0[0] <= index + 1 })[1]
            let times = try XCTUnwrap(PrayerTimes(coordinates: city.coordinates, date: components, calculationParameters: params))

            let published = line.split(separator: " ").map { time -> Int in
                let parts = time.split(separator: ":").compactMap { Int($0) }
                return parts[0] * 60 + parts[1]
            }
            // Diyanet has Asr at or right after Dhuhr when the Sun barely rises or doesn't. This
            // is deliberately not followed, see testAsrIsAfterDhuhrWithoutShadow.
            let hasAsr = published[3] - published[2] >= 5
            if !hasAsr {
                XCTAssertGreaterThan(city.latitude, 66)
                XCTAssertGreaterThanOrEqual(minutes(times.dhuhr, times.asr), 5)
            }

            for (prayer, published) in zip(prayers, published) where hasAsr || [.sunrise, .dhuhr, .maghrib].contains(prayer) {
                let calculated = Int(minutes(day, times.time(for: prayer))) + offset
                // Fajr and Isha can be on the other side of midnight
                var difference = (published - calculated) % 1440
                if difference > 720 { difference -= 1440 }
                if difference < -720 { difference += 1440 }

                XCTAssertLessThanOrEqual(abs(difference), allowed, "\(city.city) \(prayer) on day \(index + 1) of \(year)")
                differences += difference == 0 ? 0 : 1
            }
        }
        return differences
    }

    /// The method for the city's country, which has to have the Isha angle of the timetable
    private func method(for city: City) -> CalculationMethod {
        guard let country = city.country else {
            return city.ishaAngle == 16 ? .diyanetInternational : .turkey
        }
        let method = CalculationMethod.diyanet(for: Region(isoCountryCode: country))
        XCTAssertEqual(method.params.ishaAngle, city.ishaAngle, city.city)
        return method
    }

    func testPublishedTimetables2027() throws {
        for city in try cities("2027") {
            // Fajr in Tromsø is off by 2 minutes on one day
            let count = try differences(city, year: 2027, method: method(for: city), allowed: city.latitude > 66 ? 2 : 1)
            // Coordinates outside of Turkey were estimated, which puts some times on the
            // other side of a half minute. The most is 49 of a year's 2190 times, in Paris,
            // and 7 with the coordinates Diyanet publishes for Turkey.
            XCTAssertLessThanOrEqual(count, city.utcOffsets == [[1, 180]] ? 7 : 55, city.city)
        }
    }

    func testPublishedTimetables2026() throws {
        for city in try cities("2026") {
            let count = try differences(city, year: 2026, method: method(for: city), allowed: 1)
            XCTAssertLessThanOrEqual(count, 55, city.city)
        }
    }

    /// Diyanet names these points in the Atlantic after their exact coordinates, so nothing
    /// about them is estimated
    func testPublishedTimetablesAtExactCoordinates() throws {
        for point in try cities("2027-ocean") {
            let count = try differences(point, year: 2027, method: method(for: point), allowed: 1)
            XCTAssertLessThanOrEqual(count, 25, point.city)
        }
    }

    /// The choice of method only matters south of about 44.4°
    func testMethodsAreTheSameAtHighLatitudes() throws {
        for (latitude, same) in [(40.0, false), (44.3, false), (44.5, true), (52.5, true), (65, true)] {
            let coordinates = Coordinates(latitude: latitude, longitude: 10)
            for month in 1...12 {
                let turkey = try XCTUnwrap(PrayerTimes(coordinates: coordinates, date: date(2027, month, 21), calculationParameters: CalculationMethod.turkey.params))
                let international = try XCTUnwrap(PrayerTimes(coordinates: coordinates, date: date(2027, month, 21), calculationParameters: CalculationMethod.diyanetInternational.params))
                XCTAssertEqual(turkey.fajr, international.fajr)
                XCTAssertEqual(turkey.maghrib, international.maghrib)
                XCTAssertEqual(turkey.isha == international.isha, same, "\(latitude) in month \(month)")
            }
        }
    }

    func testDayAndNightAreAtLeastFiveHours() throws {
        let tromso = Coordinates(latitude: 69.658, longitude: 18.9558)
        let params = CalculationMethod.turkey.params

        let summer = try XCTUnwrap(PrayerTimes(coordinates: tromso, date: date(2027, 6, 21), calculationParameters: params))
        XCTAssertEqual(minutes(summer.sunrise, summer.maghrib), 19 * 60, accuracy: 1)

        let winter = try XCTUnwrap(PrayerTimes(coordinates: tromso, date: date(2027, 12, 21), calculationParameters: params))
        XCTAssertEqual(minutes(winter.sunrise, winter.maghrib), 5 * 60, accuracy: 1)
    }

    /// Diyanet sets Asr to Dhuhr when the Sun doesn't rise. The library resolves the day like
    /// it does for the other methods instead.
    func testAsrIsAfterDhuhrWithoutShadow() throws {
        let tromso = Coordinates(latitude: 69.658, longitude: 18.9558)
        for method in [CalculationMethod.turkey, .diyanetInternational] {
            var params = method.params
            for resolution in [PolarCircleResolution.aqrabBalad, .aqrabYaum] {
                params.polarCircleResolution = resolution
                let winter = try XCTUnwrap(PrayerTimes(coordinates: tromso, date: date(2027, 12, 21), calculationParameters: params))
                XCTAssertGreaterThanOrEqual(minutes(winter.dhuhr, winter.asr), 5)
                XCTAssertEqual(winter.currentPrayer(at: winter.dhuhr), .dhuhr)
            }

            params.polarCircleResolution = .unresolved
            XCTAssertNil(PrayerTimes(coordinates: tromso, date: date(2027, 12, 21), calculationParameters: params))
        }
    }

    func testHighLatitudeRuleIsIgnored() throws {
        for latitude in [-54.79, 52.52] {
            let coordinates = Coordinates(latitude: latitude, longitude: 13.3795)
            for month in [6, 12] {
                var params = CalculationMethod.turkey.params
                let expected = try XCTUnwrap(PrayerTimes(coordinates: coordinates, date: date(2027, month, 21), calculationParameters: params))
                for rule in HighLatitudeRule.allCases {
                    params.highLatitudeRule = rule
                    let times = try XCTUnwrap(PrayerTimes(coordinates: coordinates, date: date(2027, month, 21), calculationParameters: params))
                    XCTAssertEqual(times.fajr, expected.fajr)
                    XCTAssertEqual(times.isha, expected.isha)
                }
            }
        }
    }

    /// The date is the local one also where the time zone is far from the longitude
    func testLocalDateFarFromLongitude() throws {
        let zone = try XCTUnwrap(TimeZone(identifier: "Pacific/Apia"))
        let apia = Coordinates(latitude: -13.83, longitude: -171.76, timeZone: zone)
        let times = try XCTUnwrap(PrayerTimes(coordinates: apia, date: date(2027, 3, 1), calculationParameters: CalculationMethod.turkey.params))
        let local = Calendar.gregorian(in: zone).dateComponents([.year, .month, .day, .hour], from: times.dhuhr)
        XCTAssertEqual(local, DateComponents(year: 2027, month: 3, day: 1, hour: 12))
    }

    /// The 5 hour night doesn't get around the minimum gap and order of `PrayerDay`
    func testMinimumGapWhenSunDoesNotSet() throws {
        for method in [CalculationMethod.turkey, .diyanetInternational] {
            for latitude in stride(from: 67.0, through: 84, by: 1) {
                let coordinates = Coordinates(latitude: latitude, longitude: 20)
                var params = method.params
                // The day has to be valid by itself, without a closer latitude
                params.polarCircleResolution = .unresolved
                let times = try XCTUnwrap(PrayerTimes(coordinates: coordinates, date: date(2027, 6, 21), calculationParameters: params))
                XCTAssertNil(times.solarTime.sunset)
                // Maghrib only moves later while the limit applies, by 2 minutes at most
                XCTAssertEqual(minutes(times.sunrise, times.maghrib), 19 * 60, accuracy: 2)

                let ordered = prayers.map { times.time(for: $0) }
                for (first, second) in zip(ordered, ordered.dropFirst()) {
                    XCTAssertGreaterThanOrEqual(minutes(first, second), 5, "\(latitude)")
                }

                // Leaves 5 minutes between Maghrib and Isha, and then 4
                let gap = Int(minutes(times.maghrib, times.isha))
                params.adjustments = PrayerAdjustments(maghrib: gap - 5)
                XCTAssertNotNil(PrayerTimes(coordinates: coordinates, date: date(2027, 6, 21), calculationParameters: params))
                params.adjustments = PrayerAdjustments(maghrib: gap - 4)
                XCTAssertNil(PrayerTimes(coordinates: coordinates, date: date(2027, 6, 21), calculationParameters: params))
            }
        }
    }

    /// Isha has to come before Fajr of the next day. South of 65° south is left out, where
    /// the default polar circle resolution can combine days from different latitudes.
    func testIshaIsBeforeNextFajr() throws {
        for method in [CalculationMethod.turkey, .diyanetInternational] {
            for latitude in [-65, -60, -54.79, -51.7, -48.5, 0, 44.3, 44.5, 48.6, 52.5, 60, 66, 69.7, 78] {
                let coordinates = Coordinates(latitude: latitude, longitude: 20)
                var isha: Date?
                for day in 1...366 {
                    let day = try XCTUnwrap(calendar.date(from: date(2027, 1, day)))
                    let components = calendar.dateComponents([.year, .month, .day], from: day)
                    let times = try XCTUnwrap(PrayerTimes(coordinates: coordinates, date: components, calculationParameters: method.params))
                    if let isha {
                        XCTAssertGreaterThanOrEqual(minutes(isha, times.fajr), 5, "\(latitude) on \(components)")
                    }
                    isha = times.isha
                }
            }
        }
    }

    /// Diyanet's timetable for Ushuaia in 2027 has no Isha until January 28 and no Fajr until
    /// February 1, because the Sun doesn't go far enough below the horizon
    func testFarSouthNightsWithoutFajrOrIsha() throws {
        let ushuaia = Coordinates(latitude: -54.79, longitude: -68.299)
        func times(_ month: Int, _ day: Int) throws -> PrayerTimes {
            return try XCTUnwrap(PrayerTimes(coordinates: ushuaia, date: date(2027, month, day), calculationParameters: CalculationMethod.turkey.params))
        }
        func utc(_ month: Int, _ day: Int, _ hour: Int, _ minute: Int) throws -> Date {
            return try XCTUnwrap(calendar.date(from: DateComponents(year: 2027, month: month, day: day, hour: hour, minute: minute)))
        }

        // Without the 7 minutes on each side of the night
        let day = try times(1, 11)
        let tomorrow = try times(1, 12)
        let seventh = (minutes(day.maghrib, tomorrow.sunrise) + 14) / 7
        XCTAssertEqual(minutes(day.maghrib, day.isha) + 7, seventh, accuracy: 1)
        XCTAssertEqual(minutes(tomorrow.fajr, tomorrow.sunrise) + 7, seventh, accuracy: 1)

        // The first nights with a time in the timetable, 1:23 and 2:16 at UTC-3. They
        // are by angle.
        XCTAssertEqual(minutes(try utc(1, 30, 4, 23), try times(1, 29).isha), 0, accuracy: 1)
        XCTAssertEqual(minutes(try utc(2, 2, 5, 16), try times(2, 2).fajr), 0, accuracy: 1)
    }

    /// A missing Fajr is a seventh of the night that ends that morning, not of the one that follows
    func testFarSouthFajrUsesTheNightBefore() throws {
        let ushuaia = Coordinates(latitude: -54.79, longitude: -68.299)
        var params = CalculationMethod.turkey.params
        params.rounding = .none
        let yesterday = try XCTUnwrap(PrayerTimes(coordinates: ushuaia, date: date(2027, 1, 10), calculationParameters: params))
        let today = try XCTUnwrap(PrayerTimes(coordinates: ushuaia, date: date(2027, 1, 11), calculationParameters: params))

        // Without the 7 minutes on each side of the night
        let night = minutes(yesterday.maghrib, today.sunrise) + 14
        XCTAssertEqual(minutes(today.fajr, today.sunrise) + 7, night / 7, accuracy: 0.05)
    }

    /// At this latitude the Sun reaches 18° on June 21 but not on June 22, so June 22 is estimated
    /// as well. If it isn't, Isha is half a minute earlier.
    func testDayAfterSolsticeWithoutFajr() throws {
        let coordinates = Coordinates(latitude: 48.5634, longitude: 10)
        var params = CalculationMethod.diyanetInternational.params
        params.rounding = .none
        let times = try XCTUnwrap(PrayerTimes(coordinates: coordinates, date: date(2027, 6, 22), calculationParameters: params))
        let expected = try XCTUnwrap(calendar.date(from: DateComponents(year: 2027, month: 6, day: 22, hour: 20, minute: 49, second: 33)))
        XCTAssertEqual(times.isha.timeIntervalSince(expected), 0, accuracy: 5)
    }

    /// Genoa is just north of where the summer estimates begin. An elevation makes Maghrib
    /// later there, but must not turn the estimates off.
    func testElevationDoesNotTurnOffEstimates() throws {
        let genoa = Coordinates(latitude: 44.416, longitude: 8.92405)
        var params = CalculationMethod.diyanetInternational.params
        let level = try XCTUnwrap(PrayerTimes(coordinates: genoa, date: date(2027, 6, 21), calculationParameters: params))
        params.elevationFromHorizon = ElevationFromHorizon(100)
        let elevated = try XCTUnwrap(PrayerTimes(coordinates: genoa, date: date(2027, 6, 21), calculationParameters: params))
        // The estimate is measured from sunrise and Maghrib, so it still moves a little.
        // Without it Fajr would be 10 minutes earlier.
        XCTAssertEqual(minutes(level.fajr, elevated.fajr), 0, accuracy: 4)
    }

    func testTimesAreInOrderEverywhere() throws {
        for madhab in [Madhab.shafi, .hanafi] {
            var params = CalculationMethod.turkey.params
            params.madhab = madhab
            for latitude in stride(from: -90.0, through: 90, by: 3) {
                for day in stride(from: 1, through: 366, by: 9) {
                    // Months roll over, so this is a day of the year
                    let day = try XCTUnwrap(calendar.date(from: date(2028, 1, day)))
                    let components = calendar.dateComponents([.year, .month, .day], from: day)
                    guard let times = PrayerTimes(coordinates: Coordinates(latitude: latitude, longitude: 20), date: components, calculationParameters: params) else {
                        XCTFail("No times at \(latitude) on \(components)")
                        continue
                    }
                    let ordered = prayers.map { times.time(for: $0) }
                    for (first, second) in zip(ordered, ordered.dropFirst()) {
                        XCTAssertGreaterThanOrEqual(minutes(first, second), 5, "\(latitude) on \(components)")
                    }
                }
            }
        }
    }
}
