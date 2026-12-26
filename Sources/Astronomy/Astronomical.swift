//
//  Astronomical.swift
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

struct Astronomical {

    /* The geometric mean longitude of the sun. */
    static func meanSolarLongitude(julianCentury T: Double) -> Angle {
        /* Equation from Astronomical Algorithms page 163 */
        let term1 = 280.4664567
        let term2 = 36000.76983 * T
        let term3 = 0.0003032 * pow(T, 2)
        let L0 = term1 + term2 + term3
        return Angle(L0).unwound()
    }

    /* The geometric mean longitude of the moon. */
    static func meanLunarLongitude(julianCentury T: Double) -> Angle {
        /* Equation from Astronomical Algorithms page 144 */
        let term1 = 218.3165
        let term2 = 481267.8813 * T
        let Lp = term1 + term2
        return Angle(Lp).unwound()
    }

    static func ascendingLunarNodeLongitude(julianCentury T: Double) -> Angle {
        /* Equation from Astronomical Algorithms page 144 */
        let term1 = 125.04452
        let term2 = 1934.136261 * T
        let term3 = 0.0020708 * pow(T, 2)
        let term4 = pow(T, 3) / 450000
        let Ω = term1 - term2 + term3 + term4
        return Angle(Ω).unwound()
    }

    /* The mean anomaly of the sun. */
    static func meanSolarAnomaly(julianCentury T: Double) -> Angle {
        /* Equation from Astronomical Algorithms page 163 */
        let term1 = 357.52911
        let term2 = 35999.05029 * T
        let term3 = 0.0001537 * pow(T, 2)
        let M = term1 + term2 - term3
        return Angle(M).unwound()
    }

    /* The Sun's equation of the center. */
    static func solarEquationOfTheCenter(julianCentury T: Double, meanAnomaly M: Angle) -> Angle {
        /* Equation from Astronomical Algorithms page 164 */
        let Mrad = M.radians
        let term1 = (1.914602 - (0.004817 * T) - (0.000014 * pow(T, 2))) * sin(Mrad)
        let term2 = (0.019993 - (0.000101 * T)) * sin(2 * Mrad)
        let term3 = 0.000289 * sin(3 * Mrad)
        return Angle(term1 + term2 + term3)
    }

    /* The apparent longitude of the Sun, referred to the
     true equinox of the date. */
    static func apparentSolarLongitude(julianCentury T: Double, meanLongitude L0: Angle) -> Angle {
        /* Equation from Astronomical Algorithms page 164 */
        let longitude = L0 + Astronomical.solarEquationOfTheCenter(julianCentury: T, meanAnomaly: Astronomical.meanSolarAnomaly(julianCentury: T))
        let Ω = Angle(125.04 - (1934.136 * T))
        let λ = Angle(longitude.degrees - 0.00569 - (0.00478 * sin(Ω.radians)))
        return λ.unwound()
    }

    /* The mean obliquity of the ecliptic, formula
     adopted by the International Astronomical Union. */
    static func meanObliquityOfTheEcliptic(julianCentury T: Double) -> Angle {
        /* Equation from Astronomical Algorithms page 147 */
        let term1 = 23.439291
        let term2 = 0.013004167 * T
        let term3 = 0.0000001639 * pow(T, 2)
        let term4 = 0.0000005036 * pow(T, 3)
        return Angle(term1 - term2 - term3 + term4)
    }

    /* The mean obliquity of the ecliptic, corrected for
     calculating the apparent position of the sun. */
    static func apparentObliquityOfTheEcliptic(julianCentury T: Double, meanObliquityOfTheEcliptic ε0: Angle) -> Angle {
        /* Equation from Astronomical Algorithms page 165 */
        let O: Double = 125.04 - (1934.136 * T)
        return Angle(ε0.degrees + (0.00256 * cos(Angle(O).radians)))
    }

    /* Mean sidereal time, the hour angle of the vernal equinox. */
    static func meanSiderealTime(julianCentury T: Double) -> Angle {
        /* Equation from Astronomical Algorithms page 165 */
        let JD = (T * 36525) + 2451545.0
        let term1 = 280.46061837
        let term2 = 360.98564736629 * (JD - 2451545)
        let term3 = 0.000387933 * pow(T, 2)
        let term4 = pow(T, 3) / 38710000
        let θ = term1 + term2 + term3 - term4
        return Angle(θ).unwound()
    }

    static func nutationInLongitude(solarLongitude L0: Angle, lunarLongitude Lp: Angle, ascendingNode Ω: Angle) -> Double {
        /* Equation from Astronomical Algorithms page 144 */
        let term1 = (-17.2/3600) * sin(Ω.radians)
        let term2 =  (1.32/3600) * sin(2 * L0.radians)
        let term3 =  (0.23/3600) * sin(2 * Lp.radians)
        let term4 =  (0.21/3600) * sin(2 * Ω.radians)
        return term1 - term2 - term3 + term4
    }

    static func nutationInObliquity(solarLongitude L0: Angle, lunarLongitude Lp: Angle, ascendingNode Ω: Angle) -> Double {
        /* Equation from Astronomical Algorithms page 144 */
        let term1 =  (9.2/3600) * cos(Ω.radians)
        let term2 = (0.57/3600) * cos(2 * L0.radians)
        let term3 = (0.10/3600) * cos(2 * Lp.radians)
        let term4 = (0.09/3600) * cos(2 * Ω.radians)
        return term1 + term2 + term3 - term4
    }

    static func altitudeOfCelestialBody(observerLatitude φ: Angle, declination δ: Angle, localHourAngle H: Angle) -> Angle {
        /* Equation from Astronomical Algorithms page 93 */
        let term1 = sin(φ.radians) * sin(δ.radians)
        let term2 = cos(φ.radians) * cos(δ.radians) * cos(H.radians)
        return Angle(radians: asin(term1 + term2))
    }

    /* The approximate transit nearest the expected transit, both as a fraction of
       the UTC day. The expected transit defaults to local mean noon. The result can
       fall outside 0 to 1 when the nearest transit is on the previous or next UTC day. */
    static func approximateTransit(longitude L: Angle, siderealTime Θ0: Angle, rightAscension α2: Angle, expectedTransit: Double? = nil) -> Double {
        /* Equation from page Astronomical Algorithms 102 */
        let Lw = L * -1
        let m0 = ((α2 + Lw - Θ0) / 360).degrees.normalizedToScale(1)
        let expectedTransit = expectedTransit ?? (12.0 - L.degrees / 15.0) / 24.0
        return m0 + (expectedTransit - m0).rounded()
    }

    /* The time at which the sun is at its highest point in the sky (in universal time) */
    static func correctedTransit(approximateTransit m0: Double, longitude L: Angle, siderealTime Θ0: Angle,
                                 rightAscension α2: Angle, previousRightAscension α1: Angle, nextRightAscension α3: Angle) -> Double {
        /* Equation from page Astronomical Algorithms 102 */
        let Lw = L * -1
        let θ = Angle(Θ0.degrees + (360.985647 * m0)).unwound()
        let α = Astronomical.interpolateAngles(value: α2, previousValue: α1, nextValue: α3, factor: m0).unwound()
        let H = (θ - Lw - α).quadrantShifted()
        let Δm = H / Angle(-360)
        return (m0 + Δm.degrees) * 24
    }

    /* The Sun's altitude at rising and setting for an observer at the
       given height in meters above their horizon. An elevated observer sees
       the Sun rise earlier and set later, since the visible horizon is lower
       and the Sun's rays are refracted further. */
    static func sunriseSunsetAltitude(elevation: Double) -> Angle {
        /* Standard altitude of the Sun at apparent rising and setting, accounting
           for refraction (0°34') and the semidiameter (0°16'), from Astronomical
           Algorithms page 101. As in the text and in published prayer time
           tables, the Sun's parallax (8.8", about 1 second) is not included. */
        let standardAltitude = Angle(-50.0 / 60.0)
        return standardAltitude - elevationCorrection(elevation)
    }

    /* The cosine of the hour angle at which a body reaches the given altitude.
       It is above 1 when the body stays below the altitude all day, and below
       -1 when it stays above. */
    static func cosineOfHourAngle(observerLatitude φ: Angle, declination δ: Angle, altitude h0: Angle) -> Double {
        /* Equation from Astronomical Algorithms page 102 */
        return (sin(h0.radians) - (sin(φ.radians) * sin(δ.radians))) / (cos(φ.radians) * cos(δ.radians))
    }

    /* The Sun's altitude at Asr, when the shadow of an object has grown by
       `shadowLength` times the object's height since noon. */
    static func asrAltitude(observerLatitude: Angle, declination: Angle, shadowLength: Double) -> Angle {
        let zenithDistanceAtNoon = Angle(fabs(observerLatitude.degrees - declination.degrees))
        let shadow = shadowLength + tan(zenithDistanceAtNoon.radians)
        return Angle(radians: atan(1.0 / shadow))
    }

    /* How far the Sun's altitude at rising and setting is lowered
       for an observer at the given height in meters above their horizon. */
    static func elevationCorrection(_ elevation: Double) -> Angle {
        guard elevation > 0 else {
            return 0
        }

        /* Astronomical Algorithms does not cover the dip of the horizon (page 96).
           Equation (8) from "Calculating Prayer Times" (حساب مواقيت الصلاة),
           Mohammad Odeh, International Astronomical Center, 2001 (revised 2004),
           section 4. The total combines the dip of the visible horizon below the
           astronomical horizon (0.02917 * sqrt(h)) and the additional refraction
           of the Sun's rays for an elevated observer (0.00617 * sqrt(h)).
           See ELEVATION.md for details. */
        return Angle(0.035333 * elevation.squareRoot())
    }

    static func correctedHourAngle(approximateTransit m0: Double, angle h0: Angle, coordinates: Coordinates, afterTransit: Bool, siderealTime Θ0: Angle,
                                   rightAscension α2: Angle, previousRightAscension α1: Angle, nextRightAscension α3: Angle,
                                   declination δ2: Angle, previousDeclination δ1: Angle, nextDeclination δ3: Angle) -> Double {
        let L = coordinates.longitudeAngle
        let φ = coordinates.latitudeAngle

        /* The altitude of the body at time m (a fraction of the day), with the
           right ascension and declination interpolated to m.
           Equations from Astronomical Algorithms page 103 */
        let Lw = L * Angle(-1)
        func altitude(at m: Double) -> (h: Angle, δ: Angle, H: Angle) {
            let θ = Angle(Θ0.degrees + (360.985647 * m)).unwound()
            let α = Astronomical.interpolateAngles(value: α2, previousValue: α1, nextValue: α3, factor: m).unwound()
            let δ = Angle(Astronomical.interpolate(value: δ2.degrees, previousValue: δ1.degrees, nextValue: δ3.degrees, factor: m))
            let H = θ - Lw - α
            let h = Astronomical.altitudeOfCelestialBody(observerLatitude: φ, declination: δ, localHourAngle: H)
            return (h, δ, H)
        }

        /* The altitude is highest at transit and lowest at the lower culmination,
           and, since the declination changes only slightly over half a day,
           changes monotonically between them. So the requested altitude is
           reached once between transit and the adjacent lower culmination if, and
           only if, it lies between the altitudes at those two instants (see Note 2
           on page 104). The lower culmination is the transit across the opposite
           meridian, L + 180°. */
        let transit = Astronomical.correctedTransit(approximateTransit: m0, longitude: L, siderealTime: Θ0,
                                                    rightAscension: α2, previousRightAscension: α1, nextRightAscension: α3) / 24
        let lowerCulmination = Astronomical.correctedTransit(approximateTransit: afterTransit ? transit + 0.5 : transit - 0.5,
                                                             longitude: L + Angle(180), siderealTime: Θ0,
                                                             rightAscension: α2, previousRightAscension: α1, nextRightAscension: α3) / 24
        guard altitude(at: transit).h.degrees > h0.degrees,
              altitude(at: lowerCulmination).h.degrees < h0.degrees else {
            return .nan
        }

        // Bracket [lo, hi] around the solution, with the altitude above h0 on the
        // transit side and below h0 on the lower culmination side.
        var lo = min(transit, lowerCulmination)
        var hi = max(transit, lowerCulmination)

        /* Approximate time from equations (15.1) and (15.2) on page 102, using the
           declination at 0h. If it does not exist or falls outside the bracket,
           start from the middle of the bracket instead. */
        let cosH0 = Astronomical.cosineOfHourAngle(observerLatitude: φ, declination: δ2, altitude: h0)
        let H0 = Angle(radians: acos(cosH0))
        var m = afterTransit ? m0 + (H0.degrees / 360) : m0 - (H0.degrees / 360)
        if m.isNaN || m <= lo || m >= hi {
            m = (lo + hi) / 2
        }

        /* Correct m by Δm = (h - h0) / (360 cos δ cos φ sin H) (page 103),
           repeating the calculation with the corrected m until the correction is
           negligible, as in Example 15.a on page 104. Near the transit or the lower
           culmination sin H approaches zero and this correction can overshoot, so
           a correction that would leave the bracket, or that is not shrinking fast
           enough, is replaced by halving the bracket, the binary search of
           Astronomical Algorithms chapter 5 (page 52). The rule for switching
           between the two is that of rtsafe in Numerical Recipes, section 9.4.
           This always converges, to the same solution the textbook iteration
           converges to when it does. */
        var Δm = hi - lo
        var previousΔm = Δm
        for _ in 0..<100 {
            let (h, δ, H) = altitude(at: m)
            let f = (h - h0).degrees
            if f == 0 {
                break
            }
            if (f > 0) == afterTransit {
                lo = m
            } else {
                hi = m
            }
            // Rate of change of the altitude, in degrees per day
            let slope = -360 * cos(δ.radians) * cos(φ.radians) * sin(H.radians)
            let newtonLeavesBracket = ((m - hi) * slope - f) * ((m - lo) * slope - f) >= 0
            let newtonTooSlow = abs(2 * f) > abs(previousΔm * slope)
            previousΔm = Δm
            if newtonLeavesBracket || newtonTooSlow {
                Δm = (hi - lo) / 2
                m = lo + Δm
            } else {
                Δm = -f / slope
                m += Δm
            }
            // About 0.1 milliseconds
            if abs(Δm) < 1e-9 {
                break
            }
        }

        return m * 24
    }

    /* Interpolation of a value given equidistant
     previous and next values and a factor
     equal to the fraction of the interpolated
     point's time over the time between values. */
    static func interpolate(value y2: Double, previousValue y1: Double, nextValue y3: Double, factor n: Double) -> Double {
        /* Equation from Astronomical Algorithms page 24 */
        let a = y2 - y1
        let b = y3 - y2
        let c = b - a
        return y2 + ((n/2) * (a + b + (n * c)))
    }

    /* Interpolation of three angles, accounting for
     angle unwinding. */
    static func interpolateAngles(value y2: Angle, previousValue y1: Angle, nextValue y3: Angle, factor n: Double) -> Angle {
        /* Equation from Astronomical Algorithms page 24 */
        let a = (y2 - y1).unwound()
        let b = (y3 - y2).unwound()
        let c = b - a
        return Angle(y2.degrees + ((n/2) * (a.degrees + b.degrees + (n * c.degrees))))
    }

    /* The Julian Day for the given Gregorian date. */
    static func julianDay(year: Int, month: Int, day: Int, hours: Double = 0) -> Double {

        /* Equation from Astronomical Algorithms page 60 */

        // NOTE: Casting to Int is done intentionally for the purpose of decimal truncation

        let Y: Int = month > 2 ? year : year - 1
        let M: Int = month > 2 ? month : month + 12
        let D: Double = Double(day) + (hours / 24)

        let A: Int = Y/100
        let B: Int = 2 - A + (A/4)

        let i0: Int = Int(365.25 * (Double(Y) + 4716))
        let i1: Int = Int(30.6001 * (Double(M) + 1))
        return Double(i0) + Double(i1) + D + Double(B) - 1524.5
    }
    
    /* The Julian Day for the given Gregorian date components. */
    static func julianDay(dateComponents: DateComponents) -> Double {
        let year = dateComponents.year ?? 1
        let month = dateComponents.month ?? 1
        let day = dateComponents.day ?? 1
        let hour: Double = Double(dateComponents.hour ?? 0)
        let minute: Double = Double(dateComponents.minute ?? 0)
        
        return Astronomical.julianDay(year: year, month: month, day: day, hours: hour + (minute / 60))
    }

    /* Julian century from the epoch. */
    static func julianCentury(julianDay JD: Double) -> Double {
        /* Equation from Astronomical Algorithms page 163 */
        return (JD - 2451545.0) / 36525
    }

    /* Checks if the given year is a leap year. */
    static func isLeapYear(_ year: Int) -> Bool {
        if year % 4 != 0 {
            return false
        }

        if year % 100 == 0 && year % 400 != 0 {
            return false
        }

        return true
    }

    /* Twilight adjustment based on observational data for use in the Moonsighting Committee calculation method. */
    static func seasonAdjustedMorningTwilight(latitude: Double, day: Int, year: Int, sunrise: Date) -> Date {
        let a: Double = 75 + ((28.65 / 55.0) * fabs(latitude))
        let b: Double = 75 + ((19.44 / 55.0) * fabs(latitude))
        let c: Double = 75 + ((32.74 / 55.0) * fabs(latitude))
        let d: Double = 75 + ((48.10 / 55.0) * fabs(latitude))

        let adjustment: Double = {
            let dyy = Double(Astronomical.daysSinceSolstice(dayOfYear: day, year: year, latitude: latitude))
            if ( dyy < 91) {
                return a + ( b - a ) / 91.0 * dyy
            } else if ( dyy < 137) {
                return b + ( c - b ) / 46.0 * ( dyy - 91 )
            } else if ( dyy < 183 ) {
                return c + ( d - c ) / 46.0 * ( dyy - 137 )
            } else if ( dyy < 229 ) {
                return d + ( c - d ) / 46.0 * ( dyy - 183 )
            } else if ( dyy < 275 ) {
                return c + ( b - c ) / 46.0 * ( dyy - 229 )
            }

            return b + ( a - b ) / 91.0 * ( dyy - 275 )
        }()

        return sunrise.addingTimeInterval(round(adjustment * -60.0))
    }

    /* Twilight adjustment based on observational data for use in the Moonsighting Committee calculation method. */
    static func seasonAdjustedEveningTwilight(latitude: Double, day: Int, year: Int, sunset: Date, shafaq: Shafaq) -> Date {
        let a, b, c, d: Double
        
        switch shafaq {
        case .general:
            a = 75 + ((25.60 / 55.0) * fabs(latitude))
            b = 75 + ((2.050 / 55.0) * fabs(latitude))
            c = 75 - ((9.210 / 55.0) * fabs(latitude))
            d = 75 + ((6.140 / 55.0) * fabs(latitude))
        case .ahmer:
            a = 62 + ((17.40 / 55.0) * fabs(latitude))
            b = 62 - ((7.160 / 55.0) * fabs(latitude))
            c = 62 + ((5.120 / 55.0) * fabs(latitude))
            d = 62 + ((19.44 / 55.0) * fabs(latitude))
        case .abyad:
            a = 75 + ((25.60 / 55.0) * fabs(latitude))
            b = 75 + ((7.160 / 55.0) * fabs(latitude))
            c = 75 + ((36.84 / 55.0) * fabs(latitude))
            d = 75 + ((81.84 / 55.0) * fabs(latitude))
        }
        
        let adjustment: Double = {
            let dyy = Double(Astronomical.daysSinceSolstice(dayOfYear: day, year: year, latitude: latitude))
            if ( dyy < 91) {
                return a + ( b - a ) / 91.0 * dyy
            } else if ( dyy < 137) {
                return b + ( c - b ) / 46.0 * ( dyy - 91 )
            } else if ( dyy < 183 ) {
                return c + ( d - c ) / 46.0 * ( dyy - 137 )
            } else if ( dyy < 229 ) {
                return d + ( c - d ) / 46.0 * ( dyy - 183 )
            } else if ( dyy < 275 ) {
                return c + ( b - c ) / 46.0 * ( dyy - 229 )
            }

            return b + ( a - b ) / 91.0 * ( dyy - 275 )
        }()

        return sunset.addingTimeInterval(round(adjustment * 60.0))
    }

    /* Solstice calculation to determine a date's seasonal progression. Used in the Moonsighting Committee calculation method. */
    static func daysSinceSolstice(dayOfYear: Int, year: Int, latitude: Double) -> Int {
        var daysSinceSolstice = 0
        let northernOffset = 10
        let southernOffset = Astronomical.isLeapYear(year) ? 173 : 172
        let daysInYear = Astronomical.isLeapYear(year) ? 366 : 365

        if (latitude >= 0) {
            daysSinceSolstice = dayOfYear + northernOffset
            if (daysSinceSolstice >= daysInYear) {
                daysSinceSolstice = daysSinceSolstice - daysInYear
            }
        } else {
            daysSinceSolstice = dayOfYear - southernOffset
            if (daysSinceSolstice < 0) {
                daysSinceSolstice = daysSinceSolstice + daysInYear
            }
        }

        return daysSinceSolstice
    }
}
