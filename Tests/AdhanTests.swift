//
//  AdhanTests.swift
//  AdhanTests
//
//  Created by Ameir Al-Zoubi on 2/21/16.
//  Copyright © 2016 Batoul Apps. All rights reserved.
//

import XCTest
@testable import Adhan

func date(year: Int, month: Int, day: Int, hours: Double = 0) -> DateComponents {
    var cal = Calendar(identifier: Calendar.Identifier.gregorian)
    cal.timeZone = TimeZone(identifier: "UTC")!
    var comps = DateComponents()
    (comps as NSDateComponents).calendar = cal
    comps.year = year
    comps.month = month
    comps.day = day
    comps.hour = Int(hours)
    comps.minute = Int((hours - floor(hours)) * 60)
    return comps
}

func setDateTimeFormat(_ formatter: DateFormatter) {
    formatter.dateFormat = "h:mm a"
}

class AdhanTests: XCTestCase {
    
    func testNightPortion() {
        let coordinates = Coordinates(latitude: 0, longitude: 0)

        var p1 = CalculationParameters(fajrAngle: 18, ishaAngle: 18)
        p1.highLatitudeRule = .middleOfTheNight
        XCTAssertEqual(p1.nightPortions(using: coordinates).fajr, 0.5)
        XCTAssertEqual(p1.nightPortions(using: coordinates).isha, 0.5)
        
        var p2 = CalculationParameters(fajrAngle: 18, ishaAngle: 18)
        p2.highLatitudeRule = .seventhOfTheNight
        XCTAssertEqual(p2.nightPortions(using: coordinates).fajr, 1/7)
        XCTAssertEqual(p2.nightPortions(using: coordinates).isha, 1/7)
        
        var p3 = CalculationParameters(fajrAngle: 10, ishaAngle: 15)
        p3.highLatitudeRule = .twilightAngle
        XCTAssertEqual(p3.nightPortions(using: coordinates).fajr, 10/60)
        XCTAssertEqual(p3.nightPortions(using: coordinates).isha, 15/60)
    }
    
    func testCalculationMethods() {
        let p1 = CalculationMethod.muslimWorldLeague.params
        XCTAssertEqual(p1.fajrAngle, 18)
        XCTAssertEqual(p1.ishaAngle, 17)
        XCTAssertEqual(p1.ishaInterval, 0)
        XCTAssertEqual(p1.method, CalculationMethod.muslimWorldLeague)
        
        let p2 = CalculationMethod.egyptian.params
        XCTAssertEqual(p2.fajrAngle, 19.5)
        XCTAssertEqual(p2.ishaAngle, 17.5)
        XCTAssertEqual(p2.ishaInterval, 0)
        XCTAssertEqual(p2.method, CalculationMethod.egyptian)
        
        let p3 = CalculationMethod.karachi.params
        XCTAssertEqual(p3.fajrAngle, 18)
        XCTAssertEqual(p3.ishaAngle, 18)
        XCTAssertEqual(p3.ishaInterval, 0)
        XCTAssertEqual(p3.method, CalculationMethod.karachi)
        
        let p4 = CalculationMethod.ummAlQura.params
        XCTAssertEqual(p4.fajrAngle, 18.5)
        XCTAssertEqual(p4.ishaAngle, 0)
        XCTAssertEqual(p4.ishaInterval, 90)
        XCTAssertEqual(p4.method, CalculationMethod.ummAlQura)
        
        let p5 = CalculationMethod.dubai.params
        XCTAssertEqual(p5.fajrAngle, 18.2)
        XCTAssertEqual(p5.ishaAngle, 18.2)
        XCTAssertEqual(p5.ishaInterval, 0)
        XCTAssertEqual(p5.method, CalculationMethod.dubai)
        
        let p6 = CalculationMethod.moonsightingCommittee.params
        XCTAssertEqual(p6.fajrAngle, 18)
        XCTAssertEqual(p6.ishaAngle, 18)
        XCTAssertEqual(p6.ishaInterval, 0)
        XCTAssertEqual(p6.method, CalculationMethod.moonsightingCommittee)
        
        let p7 = CalculationMethod.northAmerica.params
        XCTAssertEqual(p7.fajrAngle, 15)
        XCTAssertEqual(p7.ishaAngle, 15)
        XCTAssertEqual(p7.ishaInterval, 0)
        XCTAssertEqual(p7.method, CalculationMethod.northAmerica)
        
        let p8 = CalculationMethod.other.params
        XCTAssertEqual(p8.fajrAngle, 0)
        XCTAssertEqual(p8.ishaAngle, 0)
        XCTAssertEqual(p8.ishaInterval, 0)
        XCTAssertEqual(p8.method, CalculationMethod.other)
        
        let p9 = CalculationMethod.kuwait.params
        XCTAssertEqual(p9.fajrAngle, 18)
        XCTAssertEqual(p9.ishaAngle, 17.5)
        XCTAssertEqual(p9.ishaInterval, 0)
        XCTAssertEqual(p9.method, CalculationMethod.kuwait)
        
        let p10 = CalculationMethod.qatar.params
        XCTAssertEqual(p10.fajrAngle, 18)
        XCTAssertEqual(p10.ishaAngle, 0)
        XCTAssertEqual(p10.ishaInterval, 90)
        XCTAssertEqual(p10.method, CalculationMethod.qatar)
        
        let p11 = CalculationMethod.singapore.params
        XCTAssertEqual(p11.fajrAngle, 20)
        XCTAssertEqual(p11.ishaAngle, 18)
        XCTAssertEqual(p11.ishaInterval, 0)
        XCTAssertEqual(p11.method, CalculationMethod.singapore)
        
        let p12 = CalculationMethod.malaysia.params
        XCTAssertEqual(p12.fajrAngle, 18)
        XCTAssertEqual(p12.ishaAngle, 18)
        XCTAssertEqual(p12.ishaInterval, 0)
        XCTAssertEqual(p12.method, CalculationMethod.malaysia)
        XCTAssertEqual(p12.rounding, .up)
        XCTAssertEqual(p12.methodAdjustments.sunrise, -1)
        XCTAssertEqual(p12.methodAdjustments.dhuhr, 1)

        let p13 = CalculationMethod.indonesia.params
        XCTAssertEqual(p13.fajrAngle, 20)
        XCTAssertEqual(p13.maghribAngle, 1)
        XCTAssertEqual(p13.ishaAngle, 18)
        XCTAssertEqual(p13.ishaInterval, 0)
        XCTAssertEqual(p13.method, CalculationMethod.indonesia)
        XCTAssertEqual(p13.rounding, .up)
        XCTAssertEqual(p13.methodAdjustments.fajr, 2)
        XCTAssertEqual(p13.methodAdjustments.sunrise, -4)
        XCTAssertEqual(p13.methodAdjustments.dhuhr, 3)
        XCTAssertEqual(p13.methodAdjustments.asr, 2)
        XCTAssertEqual(p13.methodAdjustments.maghrib, 2)
        XCTAssertEqual(p13.methodAdjustments.isha, 2)

        let p14 = CalculationMethod.tehran.params
        XCTAssertEqual(p14.fajrAngle, 17.7)
        XCTAssertEqual(p14.maghribAngle, 4.5)
        XCTAssertEqual(p14.ishaAngle, 14)
        XCTAssertEqual(p14.ishaInterval, 0)
        XCTAssertEqual(p14.method, CalculationMethod.tehran)
    }
    
    func testMalaysiaKelantanParameters() {
        var expected = CalculationMethod.malaysia.params
        expected.method = .malaysiaKelantan
        expected.ishaAngle = 17
        XCTAssertEqual(CalculationMethod.malaysiaKelantan.params, expected)
    }

    func testPrayerTimes() {
        var comps = DateComponents()
        comps.year = 2015
        comps.month = 7
        comps.day = 12
        var params = CalculationMethod.northAmerica.params
        params.madhab = .hanafi
        let p = PrayerTimes(coordinates: Coordinates(latitude: 35.7750, longitude: -78.6336), date: comps, calculationParameters: params)!
        
        let dateFormatter = DateFormatter()
        dateFormatter.timeZone = TimeZone(identifier: "America/New_York")!
        setDateTimeFormat(dateFormatter)
        
        XCTAssertEqual(dateFormatter.string(from: p.fajr), "4:42 AM")
        XCTAssertEqual(dateFormatter.string(from: p.sunrise), "6:08 AM")
        XCTAssertEqual(dateFormatter.string(from: p.dhuhr), "1:21 PM")
        XCTAssertEqual(dateFormatter.string(from: p.asr), "6:22 PM")
        XCTAssertEqual(dateFormatter.string(from: p.maghrib), "8:32 PM")
        XCTAssertEqual(dateFormatter.string(from: p.isha), "9:57 PM")
    }
    
    func testOffsets() {
        
        let dateFormatter = DateFormatter()
        dateFormatter.timeZone = TimeZone(identifier: "America/New_York")!
        setDateTimeFormat(dateFormatter)
        
        var comps = DateComponents()
        comps.year = 2015
        comps.month = 12
        comps.day = 1
        
        var params = CalculationMethod.muslimWorldLeague.params
        params.madhab = .shafi
        if let p = PrayerTimes(coordinates: Coordinates(latitude: 35.7750, longitude: -78.6336), date: comps, calculationParameters: params) {
            XCTAssertEqual(dateFormatter.string(from: p.fajr), "5:35 AM")
            XCTAssertEqual(dateFormatter.string(from: p.sunrise), "7:06 AM")
            XCTAssertEqual(dateFormatter.string(from: p.dhuhr), "12:05 PM")
            XCTAssertEqual(dateFormatter.string(from: p.asr), "2:42 PM")
            XCTAssertEqual(dateFormatter.string(from: p.maghrib), "5:01 PM")
            XCTAssertEqual(dateFormatter.string(from: p.isha), "6:26 PM")
        } else {
            XCTAssert(false)
        }
        
        params.adjustments.fajr = 10
        params.adjustments.sunrise = 10
        params.adjustments.dhuhr = 10
        params.adjustments.asr = 10
        params.adjustments.maghrib = 10
        params.adjustments.isha = 10
        if let p2 = PrayerTimes(coordinates: Coordinates(latitude: 35.7750, longitude: -78.6336), date: comps, calculationParameters: params) {
            XCTAssertEqual(dateFormatter.string(from: p2.fajr), "5:45 AM")
            XCTAssertEqual(dateFormatter.string(from: p2.sunrise), "7:16 AM")
            XCTAssertEqual(dateFormatter.string(from: p2.dhuhr), "12:15 PM")
            XCTAssertEqual(dateFormatter.string(from: p2.asr), "2:52 PM")
            XCTAssertEqual(dateFormatter.string(from: p2.maghrib), "5:11 PM")
            XCTAssertEqual(dateFormatter.string(from: p2.isha), "6:36 PM")
        } else {
            XCTAssert(false)
        }
        
        params.adjustments = PrayerAdjustments()
        if let p3 = PrayerTimes(coordinates: Coordinates(latitude: 35.7750, longitude: -78.6336), date: comps, calculationParameters: params) {
            XCTAssertEqual(dateFormatter.string(from: p3.fajr), "5:35 AM")
            XCTAssertEqual(dateFormatter.string(from: p3.sunrise), "7:06 AM")
            XCTAssertEqual(dateFormatter.string(from: p3.dhuhr), "12:05 PM")
            XCTAssertEqual(dateFormatter.string(from: p3.asr), "2:42 PM")
            XCTAssertEqual(dateFormatter.string(from: p3.maghrib), "5:01 PM")
            XCTAssertEqual(dateFormatter.string(from: p3.isha), "6:26 PM")
        } else {
            XCTAssert(false)
        }
    }
    
    func testMaghribAdjustmentDoesNotMoveIshaInterval() throws {
        let makkah = Coordinates(latitude: 21.4225, longitude: 39.8262)
        let day = date(year: 2026, month: 3, day: 21)
        var params = CalculationMethod.ummAlQura.params
        let original = try XCTUnwrap(PrayerTimes(coordinates: makkah, date: day, calculationParameters: params))

        params.adjustments.maghrib = 3
        let adjusted = try XCTUnwrap(PrayerTimes(coordinates: makkah, date: day, calculationParameters: params))

        XCTAssertEqual(adjusted.maghrib.timeIntervalSince(original.maghrib), 3 * 60)
        XCTAssertEqual(adjusted.isha, original.isha)
    }

    func testMoonsightingMethod() {
        // Values from http://www.moonsighting.com/pray.php
        var comps = DateComponents()
        comps.year = 2016
        comps.month = 1
        comps.day = 31
        let p = PrayerTimes(coordinates: Coordinates(latitude: 35.7750, longitude: -78.6336), date: comps, calculationParameters: CalculationMethod.moonsightingCommittee.params)!
        
        let dateFormatter = DateFormatter()
        dateFormatter.timeZone = TimeZone(identifier: "America/New_York")!
        setDateTimeFormat(dateFormatter)
        
        XCTAssertEqual(dateFormatter.string(from: p.fajr), "5:48 AM")
        XCTAssertEqual(dateFormatter.string(from: p.sunrise), "7:16 AM")
        XCTAssertEqual(dateFormatter.string(from: p.dhuhr), "12:33 PM")
        XCTAssertEqual(dateFormatter.string(from: p.asr), "3:19 PM")
        XCTAssertEqual(dateFormatter.string(from: p.maghrib), "5:43 PM")
        XCTAssertEqual(dateFormatter.string(from: p.isha), "7:05 PM")
    }
    
    func testMoonsightingMethodHighLat() {
        // Values from http://www.moonsighting.com/pray.php
        var comps = DateComponents()
        comps.year = 2016
        comps.month = 1
        comps.day = 1
        var params = CalculationMethod.moonsightingCommittee.params
        params.madhab = .hanafi
        let p = PrayerTimes(coordinates: Coordinates(latitude: 59.9094, longitude: 10.7349), date: comps, calculationParameters: params)!
        
        let dateFormatter = DateFormatter()
        dateFormatter.timeZone = TimeZone(identifier: "Europe/Oslo")!
        setDateTimeFormat(dateFormatter)
        
        XCTAssertEqual(dateFormatter.string(from: p.fajr), "7:34 AM")
        XCTAssertEqual(dateFormatter.string(from: p.sunrise), "9:19 AM")
        XCTAssertEqual(dateFormatter.string(from: p.dhuhr), "12:25 PM")
        XCTAssertEqual(dateFormatter.string(from: p.asr), "1:35 PM")
        XCTAssertEqual(dateFormatter.string(from: p.maghrib), "3:25 PM")
        XCTAssertEqual(dateFormatter.string(from: p.isha), "5:02 PM")
    }
    
    func testMoonsightingMethodUsesSeventhOfTheNightInBothHemispheres() throws {
        var params = CalculationMethod.moonsightingCommittee.params
        params.methodAdjustments = PrayerAdjustments()
        params.rounding = .none

        func times(latitude: Double, _ components: DateComponents) throws -> PrayerTimes {
            return try XCTUnwrap(PrayerTimes(coordinates: Coordinates(latitude: latitude, longitude: 0), date: components, calculationParameters: params))
        }

        // Early summer in each hemisphere, when a seventh of the night is closer to
        // sunrise and sunset than the seasonal twilight values are
        for (latitude, month) in [(55.0, 6), (58.0, 6), (-55.0, 12), (-58.0, 12)] {
            let today = try times(latitude: latitude, DateComponents(year: 2026, month: month, day: 1))
            let tomorrow = try times(latitude: latitude, DateComponents(year: 2026, month: month, day: 2))
            let seventh = tomorrow.sunrise.timeIntervalSince(today.maghrib) / 7

            XCTAssertEqual(today.sunrise.timeIntervalSince(today.fajr), seventh, accuracy: 1, "Fajr at \(latitude)°")
            XCTAssertEqual(today.isha.timeIntervalSince(today.maghrib), seventh, accuracy: 1, "Isha at \(latitude)°")
        }

        // The rule doesn't apply closer to the equator than 55°
        for (latitude, month) in [(54.9, 6), (-54.9, 12)] {
            let today = try times(latitude: latitude, DateComponents(year: 2026, month: month, day: 1))
            let tomorrow = try times(latitude: latitude, DateComponents(year: 2026, month: month, day: 2))
            let seventh = tomorrow.sunrise.timeIntervalSince(today.maghrib) / 7

            XCTAssertGreaterThan(today.sunrise.timeIntervalSince(today.fajr), seventh + 60, "Fajr at \(latitude)°")
        }
    }

    func testTehranMethod() {
        // Values from http://praytimes.org/code/
        var comps = DateComponents()
        comps.year = 2016
        comps.month = 12
        comps.day = 15
        let p = PrayerTimes(coordinates: Coordinates(latitude: 35.715298, longitude: 51.404343), date: comps, calculationParameters: CalculationMethod.tehran.params)!
        
        let dateFormatter = DateFormatter()
        dateFormatter.timeZone = TimeZone(identifier: "Asia/Tehran")!
        setDateTimeFormat(dateFormatter)
        
        XCTAssertEqual(dateFormatter.string(from: p.fajr), "5:37 AM")
        XCTAssertEqual(dateFormatter.string(from: p.sunrise), "7:07 AM")
        XCTAssertEqual(dateFormatter.string(from: p.dhuhr), "12:00 PM")
        XCTAssertEqual(dateFormatter.string(from: p.asr), "2:34 PM")
        XCTAssertEqual(dateFormatter.string(from: p.maghrib), "5:13 PM")
        XCTAssertEqual(dateFormatter.string(from: p.isha), "6:03 PM")
        
        var comps2 = DateComponents()
        comps2.year = 2019
        comps2.month = 6
        comps2.day = 16
        let p2 = PrayerTimes(coordinates: Coordinates(latitude: 35.715298, longitude: 51.404343), date: comps2, calculationParameters: CalculationMethod.tehran.params)!
        
        XCTAssertEqual(dateFormatter.string(from: p2.fajr), "4:01 AM")
        XCTAssertEqual(dateFormatter.string(from: p2.sunrise), "5:48 AM")
        XCTAssertEqual(dateFormatter.string(from: p2.dhuhr), "1:05 PM")
        XCTAssertEqual(dateFormatter.string(from: p2.asr), "4:54 PM")
        XCTAssertEqual(dateFormatter.string(from: p2.maghrib), "8:43 PM")
        XCTAssertEqual(dateFormatter.string(from: p2.isha), "9:43 PM")
    }

    func testDiyanet() {
        // values from https://namazvakitleri.diyanet.gov.tr/en-US/9541/prayer-time-for-istanbul
        let coords = Coordinates(latitude: 41.005616, longitude: 28.976380)
        let params = CalculationMethod.turkey.params


        let dateFormatter = DateFormatter()
        dateFormatter.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        setDateTimeFormat(dateFormatter)

        var comps1 = DateComponents()
        comps1.year = 2020
        comps1.month = 4
        comps1.day = 16

        let p1 = PrayerTimes(coordinates: coords, date: comps1, calculationParameters: params)!

        XCTAssertEqual(dateFormatter.string(from: p1.fajr), "4:44 AM")
        XCTAssertEqual(dateFormatter.string(from: p1.sunrise), "6:16 AM")
        XCTAssertEqual(dateFormatter.string(from: p1.dhuhr), "1:09 PM")
        XCTAssertEqual(dateFormatter.string(from: p1.asr), "4:52 PM")
        XCTAssertEqual(dateFormatter.string(from: p1.maghrib), "7:52 PM")
        XCTAssertEqual(dateFormatter.string(from: p1.isha), "9:19 PM") // original time 9:18 PM
    }

    func testEgyptian() {
        let coords = Coordinates(latitude: 30.028703, longitude: 31.249528)
        let params = CalculationMethod.egyptian.params


        let dateFormatter = DateFormatter()
        dateFormatter.timeZone = TimeZone(identifier: "Africa/Cairo")!
        setDateTimeFormat(dateFormatter)

        var comps1 = DateComponents()
        comps1.year = 2020
        comps1.month = 1
        comps1.day = 1

        let p1 = PrayerTimes(coordinates: coords, date: comps1, calculationParameters: params)!

        XCTAssertEqual(dateFormatter.string(from: p1.fajr), "5:18 AM")
        XCTAssertEqual(dateFormatter.string(from: p1.sunrise), "6:51 AM")
        XCTAssertEqual(dateFormatter.string(from: p1.dhuhr), "11:59 AM")
        XCTAssertEqual(dateFormatter.string(from: p1.asr), "2:47 PM")
        XCTAssertEqual(dateFormatter.string(from: p1.maghrib), "5:06 PM")
        XCTAssertEqual(dateFormatter.string(from: p1.isha), "6:29 PM")
    }
    
    func testTimeForPrayer() {
        var comps = DateComponents()
        comps.year = 2016
        comps.month = 7
        comps.day = 1
        var params = CalculationMethod.muslimWorldLeague.params
        params.madhab = .hanafi
        params.highLatitudeRule = .twilightAngle
        let p = PrayerTimes(coordinates: Coordinates(latitude: 59.9094, longitude: 10.7349), date: comps, calculationParameters: params)!
        XCTAssertEqual(p.fajr, p.time(for: .fajr))
        XCTAssertEqual(p.sunrise, p.time(for: .sunrise))
        XCTAssertEqual(p.dhuhr, p.time(for: .dhuhr))
        XCTAssertEqual(p.asr, p.time(for: .asr))
        XCTAssertEqual(p.maghrib, p.time(for: .maghrib))
        XCTAssertEqual(p.isha, p.time(for: .isha))
    }
    
    func testCurrentPrayer() {
        var comps = DateComponents()
        comps.year = 2015
        comps.month = 9
        comps.day = 1
        var params = CalculationMethod.karachi.params
        params.madhab = .hanafi
        params.highLatitudeRule = .twilightAngle
        let p = PrayerTimes(coordinates: Coordinates(latitude: 33.720817, longitude: 73.090032), date: comps, calculationParameters: params)!
        XCTAssertNil(p.currentPrayer(at: p.fajr.addingTimeInterval(-1)))
        XCTAssertEqual(p.currentPrayer(at: p.fajr), Prayer.fajr)
        XCTAssertEqual(p.currentPrayer(at: p.fajr.addingTimeInterval(1)), Prayer.fajr)
        XCTAssertEqual(p.currentPrayer(at: p.sunrise.addingTimeInterval(1)), Prayer.sunrise)
        XCTAssertEqual(p.currentPrayer(at: p.dhuhr.addingTimeInterval(1)), Prayer.dhuhr)
        XCTAssertEqual(p.currentPrayer(at: p.asr.addingTimeInterval(1)), Prayer.asr)
        XCTAssertEqual(p.currentPrayer(at: p.maghrib.addingTimeInterval(1)), Prayer.maghrib)
        XCTAssertEqual(p.currentPrayer(at: p.isha.addingTimeInterval(1)), Prayer.isha)
    }
    
    func testNextPrayer() {
        var comps = DateComponents()
        comps.year = 2015
        comps.month = 9
        comps.day = 1
        var params = CalculationMethod.karachi.params
        params.madhab = .hanafi
        params.highLatitudeRule = .twilightAngle
        let p = PrayerTimes(coordinates: Coordinates(latitude: 33.720817, longitude: 73.090032), date: comps, calculationParameters: params)!
        XCTAssertEqual(p.nextPrayer(at: p.fajr.addingTimeInterval(-1)), Prayer.fajr)
        XCTAssertEqual(p.nextPrayer(at: p.fajr), Prayer.sunrise)
        XCTAssertEqual(p.nextPrayer(at: p.fajr.addingTimeInterval(1)), Prayer.sunrise)
        XCTAssertEqual(p.nextPrayer(at: p.sunrise.addingTimeInterval(1)), Prayer.dhuhr)
        XCTAssertEqual(p.nextPrayer(at: p.dhuhr.addingTimeInterval(1)), Prayer.asr)
        XCTAssertEqual(p.nextPrayer(at: p.asr.addingTimeInterval(1)), Prayer.maghrib)
        XCTAssertEqual(p.nextPrayer(at: p.maghrib.addingTimeInterval(1)), Prayer.isha)
        XCTAssertNil(p.nextPrayer(at: p.isha.addingTimeInterval(1)))
    }

    func testCurrentAndNextPrayerReturnNilForNonFiniteDates() throws {
        let p = try XCTUnwrap(PrayerTimes(
            coordinates: Coordinates(latitude: 33.720817, longitude: 73.090032),
            date: date(year: 2015, month: 9, day: 1),
            calculationParameters: CalculationMethod.karachi.params))

        for interval in [Double.nan, .infinity, -.infinity] {
            let time = Date(timeIntervalSinceReferenceDate: interval)
            XCTAssertNil(p.currentPrayer(at: time), "\(interval)")
            XCTAssertNil(p.nextPrayer(at: time), "\(interval)")
        }
    }

    func testInvalidDate() {
        let comps1 = DateComponents()
        let p1 = PrayerTimes(coordinates: Coordinates(latitude: 33.720817, longitude: 73.090032), date: comps1, calculationParameters: CalculationMethod.muslimWorldLeague.params)
        XCTAssertNil(p1)

        var comps2 = DateComponents()
        comps2.year = -1
        comps2.month = 99
        comps2.day = 99
        let p2 = PrayerTimes(coordinates: Coordinates(latitude: 33.720817, longitude: 73.090032), date: comps2, calculationParameters: CalculationMethod.muslimWorldLeague.params)
        XCTAssertNil(p2)
    }

    func testIncompleteOrOutOfRangeDate() {
        let coordinates = Coordinates(latitude: 33.720817, longitude: 73.090032)
        let params = CalculationMethod.muslimWorldLeague.params
        let invalidDates = [
            DateComponents(month: 6, day: 21),
            DateComponents(year: 2020, day: 21),
            DateComponents(year: 2020, month: 6),
            DateComponents(year: 2020, month: 2, day: 30),
            DateComponents(year: 2021, month: 2, day: 29),
            DateComponents(year: 2020, month: 1, day: 32),
            DateComponents(year: 2020, month: 13, day: 1),
        ]

        for date in invalidDates {
            XCTAssertNil(PrayerTimes(coordinates: coordinates, date: date, calculationParameters: params), "\(date)")
        }

        XCTAssertNotNil(PrayerTimes(coordinates: coordinates, date: DateComponents(year: 2020, month: 2, day: 29), calculationParameters: params))
    }

    func testInvalidLocation() {
        var comps = DateComponents()
        comps.year = 2019
        comps.month = 1
        comps.day = 1
        let params = CalculationMethod.muslimWorldLeague.params
        let p1 = PrayerTimes(coordinates: Coordinates(latitude: 999, longitude: 999), date: comps, calculationParameters: params)
        XCTAssertNil(p1)

        for longitude in [Double.nan, .infinity, -.infinity] {
            XCTAssertNil(PrayerTimes(coordinates: Coordinates(latitude: 0, longitude: longitude), date: comps, calculationParameters: params), "\(longitude)")
        }

        for longitude in [-180.0, 180.0] {
            XCTAssertNotNil(PrayerTimes(coordinates: Coordinates(latitude: 0, longitude: longitude), date: comps, calculationParameters: params), "\(longitude)")
        }
    }

    func testWrappedLongitudes() throws {
        let cases: [(Double, Double)] = [
            (181, -179), (-181, 179), (-190, 170), (200, -160),
            (360, 0), (-720, 0), (540, 180), (-540, -180), (1080.25, 0.25)
        ]
        let d = date(year: 2027, month: 11, day: 12)
        let params = CalculationMethod.muslimWorldLeague.params
        for (input, normalized) in cases {
            for zone in [nil, TimeZone(secondsFromGMT: 12 * 3600)] {
                let wrapped = Coordinates(latitude: 0, longitude: input, timeZone: zone)
                let canonical = Coordinates(latitude: 0, longitude: normalized, timeZone: zone)
                XCTAssertEqual(wrapped.longitude, normalized)
                XCTAssertEqual(Qibla(coordinates: wrapped).direction, Qibla(coordinates: canonical).direction)
                let actual = try XCTUnwrap(PrayerTimes(coordinates: wrapped, date: d, calculationParameters: params))
                let expected = try XCTUnwrap(PrayerTimes(coordinates: canonical, date: d, calculationParameters: params))
                for prayer in Prayer.allCases {
                    XCTAssertEqual(actual.time(for: prayer), expected.time(for: prayer))
                }
                let night = try XCTUnwrap(SunnahTimes(from: actual))
                XCTAssertEqual(night.lastThirdOfTheNight, SunnahTimes(from: expected)?.lastThirdOfTheNight)
            }
        }
    }

    func testDecodedCoordinatesNormalizeLongitude() throws {
        let data = Data(#"{"latitude":0,"longitude":-190}"#.utf8)
        let decoded = try JSONDecoder().decode(Coordinates.self, from: data)
        XCTAssertEqual(decoded, Coordinates(latitude: 0, longitude: 170))
    }

    func testExtremeLocation() {
        var unresolvedParams = CalculationMethod.muslimWorldLeague.params
        unresolvedParams.polarCircleResolution = .unresolved

        var comps1 = DateComponents()
        comps1.year = 2018
        comps1.month = 1
        comps1.day = 1
        let p1 = PrayerTimes(coordinates: Coordinates(latitude: 71.275009, longitude: -156.761368), date: comps1, calculationParameters: unresolvedParams)
        XCTAssertNil(p1)

        // the default polar circle resolution resolves the same date
        let p1Resolved = PrayerTimes(coordinates: Coordinates(latitude: 71.275009, longitude: -156.761368), date: comps1, calculationParameters: CalculationMethod.muslimWorldLeague.params)
        XCTAssertNotNil(p1Resolved)

        var comps2 = DateComponents()
        comps2.year = 2018
        comps2.month = 3
        comps2.day = 1
        let p2 = PrayerTimes(coordinates: Coordinates(latitude: 71.275009, longitude: -156.761368), date: comps2, calculationParameters: CalculationMethod.muslimWorldLeague.params)
        XCTAssertNotNil(p2)
    }

    func testHighLatitudeRule() {
        let coords = Coordinates(latitude: 55.983226, longitude: -3.216649)
        var params = CalculationMethod.muslimWorldLeague.params

        let dateFormatter = DateFormatter()
        dateFormatter.timeZone = TimeZone(identifier: "Europe/London")!
        setDateTimeFormat(dateFormatter)

        var comps1 = DateComponents()
        comps1.year = 2020
        comps1.month = 6
        comps1.day = 15

        params.highLatitudeRule = .middleOfTheNight
        let p1 = PrayerTimes(coordinates: coords, date: comps1, calculationParameters: params)!

        XCTAssertEqual(dateFormatter.string(from: p1.fajr), "1:14 AM")
        XCTAssertEqual(dateFormatter.string(from: p1.sunrise), "4:26 AM")
        XCTAssertEqual(dateFormatter.string(from: p1.dhuhr), "1:14 PM")
        XCTAssertEqual(dateFormatter.string(from: p1.asr), "5:46 PM")
        XCTAssertEqual(dateFormatter.string(from: p1.maghrib), "10:01 PM")
        XCTAssertEqual(dateFormatter.string(from: p1.isha), "1:14 AM")

        params.highLatitudeRule = .seventhOfTheNight
        let p2 = PrayerTimes(coordinates: coords, date: comps1, calculationParameters: params)!

        XCTAssertEqual(dateFormatter.string(from: p2.fajr), "3:31 AM")
        XCTAssertEqual(dateFormatter.string(from: p2.sunrise), "4:26 AM")
        XCTAssertEqual(dateFormatter.string(from: p2.dhuhr), "1:14 PM")
        XCTAssertEqual(dateFormatter.string(from: p2.asr), "5:46 PM")
        XCTAssertEqual(dateFormatter.string(from: p2.maghrib), "10:01 PM")
        XCTAssertEqual(dateFormatter.string(from: p2.isha), "10:56 PM")

        params.highLatitudeRule = .twilightAngle
        let p3 = PrayerTimes(coordinates: coords, date: comps1, calculationParameters: params)!

        XCTAssertEqual(dateFormatter.string(from: p3.fajr), "2:31 AM")
        XCTAssertEqual(dateFormatter.string(from: p3.sunrise), "4:26 AM")
        XCTAssertEqual(dateFormatter.string(from: p3.dhuhr), "1:14 PM")
        XCTAssertEqual(dateFormatter.string(from: p3.asr), "5:46 PM")
        XCTAssertEqual(dateFormatter.string(from: p3.maghrib), "10:01 PM")
        XCTAssertEqual(dateFormatter.string(from: p3.isha), "11:50 PM")

        params.highLatitudeRule = nil
        let pAuto = PrayerTimes(coordinates: coords, date: comps1, calculationParameters: params)!
        let expectedAuto = p2

        XCTAssertEqual(pAuto.fajr, expectedAuto.fajr)
        XCTAssertEqual(pAuto.sunrise, expectedAuto.sunrise)
        XCTAssertEqual(pAuto.dhuhr, expectedAuto.dhuhr)
        XCTAssertEqual(pAuto.asr, expectedAuto.asr)
        XCTAssertEqual(pAuto.maghrib, expectedAuto.maghrib)
        XCTAssertEqual(pAuto.isha, expectedAuto.isha)
    }

    func testRecommendedHighLatitudeRule() {
        let coords1 = Coordinates(latitude: 45.983226, longitude: -3.216649)
        XCTAssertEqual(HighLatitudeRule.recommended(for: coords1), .middleOfTheNight)

        let coords2 = Coordinates(latitude: 48.983226, longitude: -3.216649)
        XCTAssertEqual(HighLatitudeRule.recommended(for: coords2), .seventhOfTheNight)
    }

    // Regression test: `HighLatitudeRule.recommended(for:)` must compare against the latitude's
    // absolute value so southern-hemisphere locations beyond 48° are treated the same as northern
    // ones. A prior version compared `coordinates.latitude > 48` directly, which silently never
    // triggered `.seventhOfTheNight` for any negative (southern) latitude.
    func testRecommendedHighLatitudeRuleSouthernHemisphere() {
        // Real-world southern high-latitude locations that should recommend seventhOfTheNight.
        let ushuaiaArgentina = Coordinates(latitude: -54.8019, longitude: -68.3030)
        XCTAssertEqual(HighLatitudeRule.recommended(for: ushuaiaArgentina), .seventhOfTheNight)

        let puntaArenasChile = Coordinates(latitude: -53.1638, longitude: -70.9171)
        XCTAssertEqual(HighLatitudeRule.recommended(for: puntaArenasChile), .seventhOfTheNight)

        let dunedinNewZealand = Coordinates(latitude: -45.8788, longitude: 170.5028)
        XCTAssertEqual(HighLatitudeRule.recommended(for: dunedinNewZealand), .middleOfTheNight)

        // Mirror-image check: identical distance from the equator, opposite sign, must agree.
        let coordsNorth = Coordinates(latitude: 45.983226, longitude: -3.216649)
        let coordsSouth = Coordinates(latitude: -45.983226, longitude: -3.216649)
        XCTAssertEqual(HighLatitudeRule.recommended(for: coordsNorth), HighLatitudeRule.recommended(for: coordsSouth))
        XCTAssertEqual(HighLatitudeRule.recommended(for: coordsSouth), .middleOfTheNight)

        let coordsNorthHigh = Coordinates(latitude: 48.983226, longitude: -3.216649)
        let coordsSouthHigh = Coordinates(latitude: -48.983226, longitude: -3.216649)
        XCTAssertEqual(HighLatitudeRule.recommended(for: coordsNorthHigh), HighLatitudeRule.recommended(for: coordsSouthHigh))
        XCTAssertEqual(HighLatitudeRule.recommended(for: coordsSouthHigh), .seventhOfTheNight)

        // Boundary: exactly ±48° is not "beyond" 48°, so both should stay middleOfTheNight.
        let boundaryNorth = Coordinates(latitude: 48, longitude: 0)
        let boundarySouth = Coordinates(latitude: -48, longitude: 0)
        XCTAssertEqual(HighLatitudeRule.recommended(for: boundaryNorth), .middleOfTheNight)
        XCTAssertEqual(HighLatitudeRule.recommended(for: boundarySouth), .middleOfTheNight)

        // Just past the boundary on both sides should flip to seventhOfTheNight.
        let justPastNorth = Coordinates(latitude: 48.0001, longitude: 0)
        let justPastSouth = Coordinates(latitude: -48.0001, longitude: 0)
        XCTAssertEqual(HighLatitudeRule.recommended(for: justPastNorth), .seventhOfTheNight)
        XCTAssertEqual(HighLatitudeRule.recommended(for: justPastSouth), .seventhOfTheNight)

        // The equator and southern-hemisphere low latitudes should stay middleOfTheNight.
        let equator = Coordinates(latitude: 0, longitude: 0)
        XCTAssertEqual(HighLatitudeRule.recommended(for: equator), .middleOfTheNight)

        let jakartaIndonesia = Coordinates(latitude: -6.2088, longitude: 106.8456)
        XCTAssertEqual(HighLatitudeRule.recommended(for: jakartaIndonesia), .middleOfTheNight)
    }

    func testShafaqGeneral() {
        let coords = Coordinates(latitude: 43.494, longitude: -79.844)
        var params = CalculationMethod.moonsightingCommittee.params
        params.shafaq = .general
        params.madhab = .hanafi
        
        let dateFormatter = DateFormatter()
        dateFormatter.timeZone = TimeZone(identifier: "America/New_York")!
        setDateTimeFormat(dateFormatter)

        var comps = DateComponents()
        comps.year = 2021
        comps.month = 1
        comps.day = 1
        
        var p = PrayerTimes(coordinates: coords, date: comps, calculationParameters: params)!

        XCTAssertEqual(dateFormatter.string(from: p.fajr), "6:16 AM")
        XCTAssertEqual(dateFormatter.string(from: p.sunrise), "7:52 AM")
        XCTAssertEqual(dateFormatter.string(from: p.dhuhr), "12:28 PM")
        XCTAssertEqual(dateFormatter.string(from: p.asr), "3:12 PM")
        XCTAssertEqual(dateFormatter.string(from: p.maghrib), "4:57 PM")
        XCTAssertEqual(dateFormatter.string(from: p.isha), "6:27 PM")
        
        comps.year = 2021
        comps.month = 4
        comps.day = 1
        p = PrayerTimes(coordinates: coords, date: comps, calculationParameters: params)!

        XCTAssertEqual(dateFormatter.string(from: p.fajr), "5:28 AM")
        XCTAssertEqual(dateFormatter.string(from: p.sunrise), "7:01 AM")
        XCTAssertEqual(dateFormatter.string(from: p.dhuhr), "1:28 PM")
        XCTAssertEqual(dateFormatter.string(from: p.asr), "5:53 PM")
        XCTAssertEqual(dateFormatter.string(from: p.maghrib), "7:49 PM")
        XCTAssertEqual(dateFormatter.string(from: p.isha), "9:01 PM")
        
        comps.year = 2021
        comps.month = 7
        comps.day = 1
        p = PrayerTimes(coordinates: coords, date: comps, calculationParameters: params)!

        XCTAssertEqual(dateFormatter.string(from: p.fajr), "3:52 AM")
        XCTAssertEqual(dateFormatter.string(from: p.sunrise), "5:42 AM")
        XCTAssertEqual(dateFormatter.string(from: p.dhuhr), "1:28 PM")
        XCTAssertEqual(dateFormatter.string(from: p.asr), "6:42 PM")
        XCTAssertEqual(dateFormatter.string(from: p.maghrib), "9:07 PM")
        XCTAssertEqual(dateFormatter.string(from: p.isha), "10:22 PM")
        
        comps.year = 2021
        comps.month = 11
        comps.day = 1
        p = PrayerTimes(coordinates: coords, date: comps, calculationParameters: params)!

        XCTAssertEqual(dateFormatter.string(from: p.fajr), "6:22 AM")
        XCTAssertEqual(dateFormatter.string(from: p.sunrise), "7:55 AM")
        XCTAssertEqual(dateFormatter.string(from: p.dhuhr), "1:08 PM")
        XCTAssertEqual(dateFormatter.string(from: p.asr), "4:27 PM")
        XCTAssertEqual(dateFormatter.string(from: p.maghrib), "6:13 PM")
        XCTAssertEqual(dateFormatter.string(from: p.isha), "7:35 PM")
    }
    
    func testShafaqAhmer() {
        let coords = Coordinates(latitude: 43.494, longitude: -79.844)
        var params = CalculationMethod.moonsightingCommittee.params
        params.shafaq = .ahmer
        
        let dateFormatter = DateFormatter()
        dateFormatter.timeZone = TimeZone(identifier: "America/New_York")!
        setDateTimeFormat(dateFormatter)

        var comps = DateComponents()
        comps.year = 2021
        comps.month = 1
        comps.day = 1
        
        var p = PrayerTimes(coordinates: coords, date: comps, calculationParameters: params)!

        XCTAssertEqual(dateFormatter.string(from: p.fajr), "6:16 AM")
        XCTAssertEqual(dateFormatter.string(from: p.sunrise), "7:52 AM")
        XCTAssertEqual(dateFormatter.string(from: p.dhuhr), "12:28 PM")
        XCTAssertEqual(dateFormatter.string(from: p.asr), "2:36 PM")
        XCTAssertEqual(dateFormatter.string(from: p.maghrib), "4:57 PM")
        XCTAssertEqual(dateFormatter.string(from: p.isha), "6:07 PM") // value from source is 6:08 PM
        
        comps.year = 2021
        comps.month = 4
        comps.day = 1
        p = PrayerTimes(coordinates: coords, date: comps, calculationParameters: params)!

        XCTAssertEqual(dateFormatter.string(from: p.fajr), "5:28 AM")
        XCTAssertEqual(dateFormatter.string(from: p.sunrise), "7:01 AM")
        XCTAssertEqual(dateFormatter.string(from: p.dhuhr), "1:28 PM")
        XCTAssertEqual(dateFormatter.string(from: p.asr), "4:58 PM")
        XCTAssertEqual(dateFormatter.string(from: p.maghrib), "7:49 PM")
        XCTAssertEqual(dateFormatter.string(from: p.isha), "8:45 PM")
        
        comps.year = 2021
        comps.month = 7
        comps.day = 1
        p = PrayerTimes(coordinates: coords, date: comps, calculationParameters: params)!

        XCTAssertEqual(dateFormatter.string(from: p.fajr), "3:52 AM")
        XCTAssertEqual(dateFormatter.string(from: p.sunrise), "5:42 AM")
        XCTAssertEqual(dateFormatter.string(from: p.dhuhr), "1:28 PM")
        XCTAssertEqual(dateFormatter.string(from: p.asr), "5:29 PM")
        XCTAssertEqual(dateFormatter.string(from: p.maghrib), "9:07 PM")
        XCTAssertEqual(dateFormatter.string(from: p.isha), "10:19 PM")
        
        comps.year = 2021
        comps.month = 11
        comps.day = 1
        p = PrayerTimes(coordinates: coords, date: comps, calculationParameters: params)!

        XCTAssertEqual(dateFormatter.string(from: p.fajr), "6:22 AM")
        XCTAssertEqual(dateFormatter.string(from: p.sunrise), "7:55 AM")
        XCTAssertEqual(dateFormatter.string(from: p.dhuhr), "1:08 PM")
        XCTAssertEqual(dateFormatter.string(from: p.asr), "3:46 PM")
        XCTAssertEqual(dateFormatter.string(from: p.maghrib), "6:13 PM")
        XCTAssertEqual(dateFormatter.string(from: p.isha), "7:15 PM")
    }
    
    func testShafaqAbyad() {
        let coords = Coordinates(latitude: 43.494, longitude: -79.844)
        var params = CalculationMethod.moonsightingCommittee.params
        params.shafaq = .abyad
        params.madhab = .hanafi
        
        let dateFormatter = DateFormatter()
        dateFormatter.timeZone = TimeZone(identifier: "America/New_York")!
        setDateTimeFormat(dateFormatter)

        var comps = DateComponents()
        comps.year = 2021
        comps.month = 1
        comps.day = 1
        
        var p = PrayerTimes(coordinates: coords, date: comps, calculationParameters: params)!

        XCTAssertEqual(dateFormatter.string(from: p.fajr), "6:16 AM")
        XCTAssertEqual(dateFormatter.string(from: p.sunrise), "7:52 AM")
        XCTAssertEqual(dateFormatter.string(from: p.dhuhr), "12:28 PM")
        XCTAssertEqual(dateFormatter.string(from: p.asr), "3:12 PM")
        XCTAssertEqual(dateFormatter.string(from: p.maghrib), "4:57 PM")
        XCTAssertEqual(dateFormatter.string(from: p.isha), "6:28 PM")
        
        comps.year = 2021
        comps.month = 4
        comps.day = 1
        p = PrayerTimes(coordinates: coords, date: comps, calculationParameters: params)!

        XCTAssertEqual(dateFormatter.string(from: p.fajr), "5:28 AM")
        XCTAssertEqual(dateFormatter.string(from: p.sunrise), "7:01 AM")
        XCTAssertEqual(dateFormatter.string(from: p.dhuhr), "1:28 PM")
        XCTAssertEqual(dateFormatter.string(from: p.asr), "5:53 PM")
        XCTAssertEqual(dateFormatter.string(from: p.maghrib), "7:49 PM")
        XCTAssertEqual(dateFormatter.string(from: p.isha), "9:12 PM")
        
        comps.year = 2021
        comps.month = 7
        comps.day = 1
        p = PrayerTimes(coordinates: coords, date: comps, calculationParameters: params)!

        XCTAssertEqual(dateFormatter.string(from: p.fajr), "3:52 AM")
        XCTAssertEqual(dateFormatter.string(from: p.sunrise), "5:42 AM")
        XCTAssertEqual(dateFormatter.string(from: p.dhuhr), "1:28 PM")
        XCTAssertEqual(dateFormatter.string(from: p.asr), "6:42 PM")
        XCTAssertEqual(dateFormatter.string(from: p.maghrib), "9:07 PM")
        XCTAssertEqual(dateFormatter.string(from: p.isha), "11:17 PM")
        
        comps.year = 2021
        comps.month = 11
        comps.day = 1
        p = PrayerTimes(coordinates: coords, date: comps, calculationParameters: params)!

        XCTAssertEqual(dateFormatter.string(from: p.fajr), "6:22 AM")
        XCTAssertEqual(dateFormatter.string(from: p.sunrise), "7:55 AM")
        XCTAssertEqual(dateFormatter.string(from: p.dhuhr), "1:08 PM")
        XCTAssertEqual(dateFormatter.string(from: p.asr), "4:27 PM")
        XCTAssertEqual(dateFormatter.string(from: p.maghrib), "6:13 PM")
        XCTAssertEqual(dateFormatter.string(from: p.isha), "7:37 PM")
    }

    func testPrayerTimesOrderNearDateLine1() {
        var comps = DateComponents()
        comps.year = 2025
        comps.month = 12
        comps.day = 1
        checkPrayersOrder(date: comps, coordinates: Coordinates(latitude: 42.74674252600066, longitude: 177.2401196144623))
    }

    func testPrayerTimesOrderNearDateLine2() {
        var comps = DateComponents()
        comps.year = 2025
        comps.month = 12
        comps.day = 1
        checkPrayersOrder(date: comps, coordinates: Coordinates(latitude: 47.082209457885355, longitude: 177.24642294208638))
    }

    func testPrayerTimesOrderedSunBarelyClearsAsrThresholdAt67N() {
        var comps = DateComponents()
        comps.year = 2026
        comps.month = 1
        comps.day = 9
        let coordinates = Coordinates(latitude: 67.37800510772394, longitude: -67.26246475893095)
        let params = CalculationMethod.muslimWorldLeague.params
        guard let p = PrayerTimes(coordinates: coordinates, date: comps, calculationParameters: params) else {
            XCTFail("Expected prayer times to be computable")
            return
        }
        XCTAssertLessThan(p.fajr, p.sunrise)
        XCTAssertLessThan(p.sunrise, p.dhuhr)
        XCTAssertLessThan(p.dhuhr, p.asr)
        XCTAssertLessThan(p.asr, p.maghrib)
        XCTAssertLessThan(p.maghrib, p.isha)
    }

    func testPrayerTimesNilWhenSunCannotReachRequiredAltitudeAt67N() {
        var comps = DateComponents()
        comps.year = 2026
        comps.month = 1
        comps.day = 5
        let coordinates = Coordinates(latitude: 67.37800510772394, longitude: -67.26246475893095)
        var params = CalculationMethod.muslimWorldLeague.params
        params.polarCircleResolution = .unresolved
        let p = PrayerTimes(coordinates: coordinates, date: comps, calculationParameters: params)
        XCTAssertNil(p)
    }

    func testIshaFallsBackToHighLatitudeRuleWhenSunDoesNotReachIshaAngle() {
        // On this night the Sun does not reach 15° below the horizon (confirmed with
        // JPL DE440), so Isha is the seventh of the night time. Previously a
        // spurious 15° time 32 minutes earlier was used instead.
        let coordinates = Coordinates(latitude: 61.2181, longitude: -149.9003)
        var params = CalculationMethod.northAmerica.params
        params.highLatitudeRule = .seventhOfTheNight
        let p = PrayerTimes(coordinates: coordinates, date: date(year: 2025, month: 4, day: 26), calculationParameters: params)!
        XCTAssertEqual(p.isha, ISO8601DateFormatter().date(from: "2025-04-27T07:02:00Z"))
    }

    func testAsrUsesSolarDeclinationAtTransit() {
        // Reference times are when the Sun's geometric altitude satisfies
        // cot(a) = shadowLength + tan(|latitude - declination at transit|),
        // computed with JPL DE440 (Skyfield). In Toronto transit is ~17.5h after
        // 0h UT, so using the declination at 0h UT shifted Asr by up to ~65s.
        let coordinates = Coordinates(latitude: 43.6532, longitude: -79.3832)
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let cases: [(date: DateComponents, madhab: Madhab, reference: Date)] = [
            // Declination increasing: the 0h UT declination made Asr late
            (date(year: 2023, month: 2, day: 13), .shafi, formatter.date(from: "2023-02-13T20:18:55.092Z")!),
            // Declination decreasing: the 0h UT declination made Asr early
            (date(year: 2023, month: 10, day: 15), .hanafi, formatter.date(from: "2023-10-15T20:49:20.706Z")!)
        ]
        for testCase in cases {
            var params = CalculationMethod.muslimWorldLeague.params
            params.madhab = testCase.madhab
            params.rounding = .none
            let p = PrayerTimes(coordinates: coordinates, date: testCase.date, calculationParameters: params)!
            XCTAssertEqual(p.asr.timeIntervalSince(testCase.reference), 0, accuracy: 5)
        }
    }

    func testTimeZoneEastOfDateLine() {
        // Nuku'alofa, Tonga keeps UTC+13 at 175°W
        let tonga = TimeZone(secondsFromGMT: 13 * 3600)!
        let coordinates = Coordinates(latitude: -21.1368, longitude: -175.2011, timeZone: tonga)
        let p = PrayerTimes(coordinates: coordinates, date: date(year: 2027, month: 11, day: 12), calculationParameters: CalculationMethod.muslimWorldLeague.params)!
        XCTAssertEqual(localTime(p.fajr, in: tonga), "2027-11-12 4:33 AM")
        XCTAssertEqual(localTime(p.dhuhr, in: tonga), "2027-11-12 12:26 PM")
        XCTAssertEqual(localTime(p.isha, in: tonga), "2027-11-12 8:12 PM")
    }

    func testTimeZoneWestOfDateLine() {
        // Shemya, Alaska keeps UTC-10 at 174°E
        let adak = TimeZone(secondsFromGMT: -10 * 3600)!
        let coordinates = Coordinates(latitude: 52.72, longitude: 174.11, timeZone: adak)
        let p = PrayerTimes(coordinates: coordinates, date: date(year: 2027, month: 11, day: 12), calculationParameters: CalculationMethod.muslimWorldLeague.params)!
        XCTAssertEqual(localTime(p.fajr, in: adak), "2027-11-12 7:41 AM")
        XCTAssertEqual(localTime(p.dhuhr, in: adak), "2027-11-12 2:09 PM")
        XCTAssertEqual(localTime(p.isha, in: adak), "2027-11-12 8:27 PM")
    }

    func testTimeZoneUnchangedWhenLongitudeGivesTheRightDay() {
        // Pago Pago, American Samoa keeps UTC-11 at 170°W
        let samoa = TimeZone(secondsFromGMT: -11 * 3600)!
        let params = CalculationMethod.muslimWorldLeague.params
        let d = date(year: 2027, month: 11, day: 12)
        let withTimeZone = PrayerTimes(coordinates: Coordinates(latitude: -14.28, longitude: -170.7, timeZone: samoa), date: d, calculationParameters: params)!
        let withoutTimeZone = PrayerTimes(coordinates: Coordinates(latitude: -14.28, longitude: -170.7), date: d, calculationParameters: params)!
        XCTAssertEqual(withTimeZone.dhuhr, withoutTimeZone.dhuhr)
        XCTAssertEqual(localTime(withTimeZone.dhuhr, in: samoa), "2027-11-12 12:08 PM")
    }

    func testTimeZoneCarriedIntoSunnahTimes() {
        let tonga = TimeZone(secondsFromGMT: 13 * 3600)!
        let coordinates = Coordinates(latitude: -21.1368, longitude: -175.2011, timeZone: tonga)
        let p = PrayerTimes(coordinates: coordinates, date: date(year: 2027, month: 11, day: 12), calculationParameters: CalculationMethod.muslimWorldLeague.params)!
        let sunnahTimes = SunnahTimes(from: p)!
        XCTAssertEqual(localTime(sunnahTimes.middleOfTheNight, in: tonga), "2027-11-12 11:45 PM")
    }

    func testTimeZoneCarriedIntoPolarCircleResolution() {
        // Wrangel Island, Russia keeps UTC+12 at 179°W and has polar night in December
        let chukotka = TimeZone(secondsFromGMT: 12 * 3600)!
        let coordinates = Coordinates(latitude: 71.23, longitude: -179.4, timeZone: chukotka)
        for resolution in [PolarCircleResolution.aqrabBalad, .aqrabYaum] {
            var params = CalculationMethod.muslimWorldLeague.params
            params.polarCircleResolution = resolution
            let p = PrayerTimes(coordinates: coordinates, date: date(year: 2027, month: 12, day: 21), calculationParameters: params)!
            XCTAssertTrue(localTime(p.dhuhr, in: chukotka).hasPrefix("2027-12-21 "), "\(resolution): \(localTime(p.dhuhr, in: chukotka))")
        }
    }

    func testTimeZoneFarFromSolarTimeKeepsTheRequestedDate() {
        // Solar noon at 179°E is just before midnight UTC
        let utc = TimeZone(identifier: "UTC")!
        let coordinates = Coordinates(latitude: 0, longitude: 179, timeZone: utc)
        let p = PrayerTimes(coordinates: coordinates, date: date(year: 2027, month: 11, day: 12), calculationParameters: CalculationMethod.muslimWorldLeague.params)!
        XCTAssertEqual(localTime(p.dhuhr, in: utc), "2027-11-12 11:49 PM")
    }

    func testNextDayWhenTimeZoneIsFarFromSolarTime() {
        // Solar noon is about 12 hours from local noon, so the transit nearest local noon
        // could be on either side of it. The next day should still be the next transit.
        let utc = TimeZone(identifier: "UTC")!
        let coordinates = Coordinates(latitude: 0, longitude: 179, timeZone: utc)
        let params = CalculationMethod.muslimWorldLeague.params
        let dec16 = PrayerTimes(coordinates: coordinates, date: date(year: 2027, month: 12, day: 16), calculationParameters: params)!
        XCTAssertEqual(localTime(SunnahTimes(from: dec16)!.lastThirdOfTheNight, in: utc), "2027-12-17 1:08 PM")
        let dec17 = PrayerTimes(coordinates: coordinates, date: date(year: 2027, month: 12, day: 17), calculationParameters: params)!
        XCTAssertEqual(localTime(SunnahTimes(from: dec17)!.lastThirdOfTheNight, in: utc), "2027-12-18 1:09 PM")
        let sep13 = PrayerTimes(coordinates: coordinates, date: date(year: 2027, month: 9, day: 13), calculationParameters: params)!
        XCTAssertEqual(localTime(SunnahTimes(from: sep13)!.lastThirdOfTheNight, in: utc), "2027-09-13 1:13 PM")
    }

    func testTransitNearestLocalNoonWhenBothAreAboutHalfADayAway() {
        // Transits at September 13, 05:59:59 UTC and September 14, 05:59:38 UTC are both
        // about 12 hours from local noon. The second is 23 seconds closer.
        let zone = TimeZone(secondsFromGMT: -6 * 3600)!
        var params = CalculationMethod.ummAlQura.params
        params.rounding = .none
        let p = PrayerTimes(coordinates: Coordinates(latitude: 0, longitude: 89.025, timeZone: zone), date: date(year: 2027, month: 9, day: 13), calculationParameters: params)!
        XCTAssertEqual(p.dhuhr, ISO8601DateFormatter().date(from: "2027-09-13T23:59:38-06:00"))
    }

    func testLongitudeMinus180WithoutTimeZoneIsWestOfDateLine() {
        let params = CalculationMethod.muslimWorldLeague.params
        let d = date(year: 2027, month: 11, day: 12)
        let minus180 = PrayerTimes(coordinates: Coordinates(latitude: 0, longitude: -180), date: d, calculationParameters: params)!
        let minus179 = PrayerTimes(coordinates: Coordinates(latitude: 0, longitude: -179.999), date: d, calculationParameters: params)!
        XCTAssertEqual(minus180.dhuhr, minus179.dhuhr)
        XCTAssertEqual(localTime(minus180.dhuhr, in: TimeZone(secondsFromGMT: -12 * 3600)!), "2027-11-12 11:45 AM")
    }

    func testTimeZoneWithMidnightDaylightSavingChange() {
        // Havana moved its clocks from 00:00 to 01:00 on March 8, 2026
        let params = CalculationMethod.muslimWorldLeague.params
        let d = date(year: 2026, month: 3, day: 8)
        let withTimeZone = PrayerTimes(coordinates: Coordinates(latitude: 23.1136, longitude: -82.3666, timeZone: TimeZone(identifier: "America/Havana")!), date: d, calculationParameters: params)!
        let withoutTimeZone = PrayerTimes(coordinates: Coordinates(latitude: 23.1136, longitude: -82.3666), date: d, calculationParameters: params)!
        for prayer in Prayer.allCases {
            XCTAssertEqual(withTimeZone.time(for: prayer), withoutTimeZone.time(for: prayer), "\(prayer)")
        }
    }

    func testSkippedDateGivesTheNextDate() {
        // Samoa skipped December 30, 2011 when it moved across the date line
        let apia = TimeZone(identifier: "Pacific/Apia")!
        let coordinates = Coordinates(latitude: -13.83, longitude: -171.76, timeZone: apia)
        let params = CalculationMethod.muslimWorldLeague.params
        let skipped = PrayerTimes(coordinates: coordinates, date: date(year: 2011, month: 12, day: 30), calculationParameters: params)!
        let next = PrayerTimes(coordinates: coordinates, date: date(year: 2011, month: 12, day: 31), calculationParameters: params)!
        XCTAssertEqual(skipped.dhuhr, next.dhuhr)
        XCTAssertEqual(localTime(skipped.dhuhr, in: apia), "2011-12-31 1:31 PM")
    }

    func testDayBeforeSkippedDate() {
        let apia = TimeZone(identifier: "Pacific/Apia")!
        let coordinates = Coordinates(latitude: -13.83, longitude: -171.76, timeZone: apia)
        let p = PrayerTimes(coordinates: coordinates, date: date(year: 2011, month: 12, day: 29), calculationParameters: CalculationMethod.muslimWorldLeague.params)!
        XCTAssertEqual(localTime(SunnahTimes(from: p)!.lastThirdOfTheNight, in: apia), "2011-12-31 2:27 AM")
    }

    func testRepeatedDate() {
        // Kwajalein repeated September 30, 1969 when it moved across the date line
        let kwajalein = TimeZone(identifier: "Pacific/Kwajalein")!
        let coordinates = Coordinates(latitude: 9.09, longitude: 167.33, timeZone: kwajalein)
        let p = PrayerTimes(coordinates: coordinates, date: date(year: 1969, month: 9, day: 30), calculationParameters: CalculationMethod.muslimWorldLeague.params)!
        XCTAssertEqual(localTime(p.dhuhr, in: kwajalein), "1969-09-30 11:42 AM")
        XCTAssertEqual(localTime(SunnahTimes(from: p)!.lastThirdOfTheNight, in: kwajalein), "1969-09-30 1:54 AM")
    }

    func testExtremeAndFractionalDateLineTimeZones() {
        let params = CalculationMethod.muslimWorldLeague.params

        // Kiritimati keeps UTC+14 at 157°W
        let kiritimati = TimeZone(identifier: "Pacific/Kiritimati")!
        let kiritimatiCoords = Coordinates(latitude: 1.8721, longitude: -157.4278, timeZone: kiritimati)
        let kp = PrayerTimes(coordinates: kiritimatiCoords, date: date(year: 2027, month: 11, day: 12), calculationParameters: params)!
        XCTAssertEqual(localTime(kp.fajr, in: kiritimati), "2027-11-12 5:01 AM")
        XCTAssertEqual(localTime(kp.dhuhr, in: kiritimati), "2027-11-12 12:15 PM")
        XCTAssertEqual(localTime(kp.isha, in: kiritimati), "2027-11-12 7:23 PM")
        XCTAssertEqual(localTime(SunnahTimes(from: kp)!.lastThirdOfTheNight, in: kiritimati), "2027-11-13 1:26 AM")

        // Chatham Islands keep UTC+12:45 (standard) and UTC+13:45 (DST) at 176.5°W
        let chatham = TimeZone(identifier: "Pacific/Chatham")!
        let chathamCoords = Coordinates(latitude: -43.95, longitude: -176.55, timeZone: chatham)
        let winter = PrayerTimes(coordinates: chathamCoords, date: date(year: 2027, month: 6, day: 21), calculationParameters: params)!
        let summer = PrayerTimes(coordinates: chathamCoords, date: date(year: 2027, month: 11, day: 12), calculationParameters: params)!
        XCTAssertEqual(localTime(winter.dhuhr, in: chatham), "2027-06-21 12:34 PM")
        XCTAssertEqual(localTime(summer.dhuhr, in: chatham), "2027-11-12 1:16 PM")
    }

    private func localTime(_ time: Date, in timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd h:mm a"
        return formatter.string(from: time)
    }

    private func checkPrayersOrder(date: DateComponents, coordinates: Coordinates) {
        var params = CalculationMethod.muslimWorldLeague.params
        params.madhab = .shafi
        params.highLatitudeRule = .twilightAngle
        let p = PrayerTimes(coordinates: coordinates, date: date, calculationParameters: params)!
        XCTAssertLessThan(p.fajr, p.sunrise)
        XCTAssertLessThan(p.sunrise, p.dhuhr)
        XCTAssertLessThan(p.dhuhr, p.asr)
        XCTAssertLessThan(p.asr, p.maghrib)
        XCTAssertLessThan(p.maghrib, p.isha)
    }
}
