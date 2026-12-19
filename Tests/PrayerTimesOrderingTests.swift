//
//  PrayerTimesOrderingTests.swift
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

import XCTest
@testable import Adhan

class PrayerTimesOrderingTests: XCTestCase {

    private let gap = PrayerDay.minimumPrayerGap

    private func t(_ offset: TimeInterval) -> Date {
        return Date(timeIntervalSince1970: 1_000_000_000 + offset)
    }

    func testAcceptsExactMinimumGap() {
        XCTAssertTrue(PrayerDay.hasMinimumGap(from: t(0), to: t(gap)))
    }

    func testAcceptsMoreThanMinimumGap() {
        XCTAssertTrue(PrayerDay.hasMinimumGap(from: t(0), to: t(gap + 1)))
    }

    func testRejectsLessThanMinimumGap() {
        XCTAssertFalse(PrayerDay.hasMinimumGap(from: t(0), to: t(gap - 1)))
    }

    func testRejectsEqualTimes() {
        XCTAssertFalse(PrayerDay.hasMinimumGap(from: t(0), to: t(0)))
    }

    func testRejectsReversedTimes() {
        XCTAssertFalse(PrayerDay.hasMinimumGap(from: t(gap), to: t(0)))
    }

    func testRejectsMissingFirstTime() {
        XCTAssertFalse(PrayerDay.hasMinimumGap(from: nil, to: t(0)))
    }

    func testRejectsMissingSecondTime() {
        XCTAssertFalse(PrayerDay.hasMinimumGap(from: t(0), to: nil))
    }

    func testRejectsTwoMissingTimes() {
        XCTAssertFalse(PrayerDay.hasMinimumGap(from: nil, to: nil))
    }

    func testPrayerDayRejectsGapOneSecondTooShort() {
        let day = PrayerDay(fajr: t(0), sunrise: t(gap), dhuhr: t(2 * gap),
                            asr: t(3 * gap - 1), maghrib: t(4 * gap), isha: t(5 * gap))
        XCTAssertNil(day)
    }

    func testCustomOffsetsCheckEveryGap() throws {
        let day = try XCTUnwrap(PrayerDay(
            fajr: t(0), sunrise: t(gap), dhuhr: t(2 * gap),
            asr: t(3 * gap), maghrib: t(4 * gap), isha: t(5 * gap)))

        XCTAssertEqual(day.addingCustomOffsets(PrayerAdjustments()), day)
        XCTAssertNil(day.addingCustomOffsets(PrayerAdjustments(fajr: 1)))
        XCTAssertNil(day.addingCustomOffsets(PrayerAdjustments(sunrise: 1)))
        XCTAssertNil(day.addingCustomOffsets(PrayerAdjustments(dhuhr: 1)))
        XCTAssertNil(day.addingCustomOffsets(PrayerAdjustments(asr: 1)))
        XCTAssertNil(day.addingCustomOffsets(PrayerAdjustments(maghrib: 1)))
        XCTAssertNil(day.addingCustomOffsets(PrayerAdjustments(isha: -1)))
    }

    func testPolarResolutionAccountsForMoonsightingDhuhrAdjustment() throws {
        let times = try XCTUnwrap(PrayerTimes(
            coordinates: Coordinates(latitude: 69.6492, longitude: 18.9553),
            date: date(year: 2026, month: 12, day: 10),
            calculationParameters: CalculationMethod.moonsightingCommittee.params))

        XCTAssertGreaterThanOrEqual(times.asr.timeIntervalSince(times.dhuhr), gap)
    }

    func testRoundingCanBringDhuhrAndAsrExactlyFiveMinutesApart() throws {
        let coordinates = Coordinates(latitude: 66, longitude: 0)
        let day = date(year: 2026, month: 12, day: 17)
        var params = CalculationMethod.muslimWorldLeague.params
        params.polarCircleResolution = .unresolved

        let times = try XCTUnwrap(PrayerTimes(coordinates: coordinates, date: day, calculationParameters: params))
        XCTAssertEqual(times.asr.timeIntervalSince(times.dhuhr), gap)

        params.rounding = .none
        XCTAssertNil(PrayerTimes(coordinates: coordinates, date: day, calculationParameters: params))
    }

    func testMaghribAdjustmentAfterRounding() throws {
        let coordinates = Coordinates(latitude: 66, longitude: 0)
        let day = date(year: 2027, month: 6, day: 9)
        var params = CalculationMethod.muslimWorldLeague.params
        params.highLatitudeRule = .seventhOfTheNight

        // Maghrib rounds to 23:29 UTC and Isha to 23:37.
        params.adjustments.maghrib = 3
        let times = try XCTUnwrap(PrayerTimes(coordinates: coordinates, date: day, calculationParameters: params))
        XCTAssertEqual(times.isha.timeIntervalSince(times.maghrib), gap)

        // A short gap, a rounding tie and a reversal must not trigger polar resolution.
        for resolution in PolarCircleResolution.allCases {
            params.polarCircleResolution = resolution
            for offset in [4, 8, 10] {
                params.adjustments.maghrib = offset
                XCTAssertNil(PrayerTimes(coordinates: coordinates, date: day, calculationParameters: params),
                             "\(resolution), Maghrib +\(offset)")
            }
        }
    }

    func testCombinedMethodAndUserAdjustments() {
        var params = CalculationMethod.moonsightingCommittee.params
        params.ishaInterval = 10
        // The method adds three minutes to Maghrib and the user adds another three.
        params.adjustments.maghrib = 3
        XCTAssertNil(PrayerTimes(coordinates: Coordinates(latitude: 0, longitude: 0),
                                 date: date(year: 2026, month: 1, day: 1),
                                 calculationParameters: params))
    }
}
