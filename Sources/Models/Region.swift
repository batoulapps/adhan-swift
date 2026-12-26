//
//  Region.swift
//  Adhan
//
//  Copyright © 2026 Batoul Apps. All rights reserved.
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

/// Where a location is, in the two properties that a geocoding request returns for it. The names
/// match `CLPlacemark`, which conforms to this on Apple platforms.
public protocol RegionProtocol {
    /// The two letter ISO 3166-1 code of the country, such as "MY".
    var isoCountryCode: String? { get }

    /// The state or province, such as "Kelantan".
    var administrativeArea: String? { get }
}

/// A region for when there is no `CLPlacemark`, such as when the user picks a country from a list.
public struct Region: RegionProtocol, Codable, Equatable {
    public var isoCountryCode: String?
    public var administrativeArea: String?

    public init(isoCountryCode: String?, administrativeArea: String? = nil) {
        self.isoCountryCode = isoCountryCode
        self.administrativeArea = administrativeArea
    }
}

#if canImport(CoreLocation)
import CoreLocation

extension CLPlacemark: RegionProtocol {}
#endif

extension CalculationMethod {

    /// Returns the Diyanet method for the country of the region.
    ///
    /// Uses `isoCountryCode`, and `administrativeArea` for territories of the United States. Returns
    /// `turkey` if the country is missing or unknown.
    ///
    /// For a territory with its own country code, use that code, such as "RE" for Réunion. "FR" with
    /// "FR-RE" can select a different Isha angle.
    public static func diyanet(for region: RegionProtocol) -> CalculationMethod {
        let countryCode = region.isoCountryCode?.uppercased() ?? ""
        let state = region.administrativeArea?.uppercased() ?? ""
        // Also accept ISO 3166-2 codes, such as "US-PR"
        let territory = state.hasPrefix("US-") ? String(state.dropFirst(3)) : state
        if countryCode == "US" && southernUSTerritories.contains(territory) {
            return .turkey
        }
        return diyanetInternationalCountries.contains(countryCode) ? .diyanetInternational : .turkey
    }

    /// Returns the Malaysian method for the state of the region.
    ///
    /// Only uses `administrativeArea`, either the state's name in English or Malay or its ISO 3166-2
    /// code. Returns `malaysia` if it's missing or unknown.
    public static func malaysia(for region: RegionProtocol) -> CalculationMethod {
        let state = region.administrativeArea?.uppercased() ?? ""
        return state.contains("KELANTAN") || state == "MY-03" ? .malaysiaKelantan : .malaysia
    }

    /// The countries and territories where Diyanet's timetables have Isha at 16°. These are the ones that
    /// reach above 44.4° north, except for Japan and Uzbekistan, where Diyanet uses 17°.
    private static let diyanetInternationalCountries: Set<String> = [
        "AT", "AX", "BA", "BE", "BY", "CA", "CH", "CN", "CZ", "DE", "DK", "EE", "FI", "FO", "FR",
        "GB", "GG", "GL", "HR", "HU", "IE", "IM", "IS", "IT", "JE", "KZ", "LI", "LT", "LU", "LV",
        "MD", "MN", "NL", "NO", "PL", "PM", "RO", "RS", "RU", "SE", "SI", "SJ", "SK", "UA", "US",
    ]

    /// Diyanet treats territories as countries of their own, so these don't use the method of the United
    /// States. They have their own country codes, but Apple's geocoder returns some of them as states of "US".
    private static let southernUSTerritories: Set<String> = [
        "PR", "PUERTO RICO", "GU", "GUAM", "VI", "UNITED STATES VIRGIN ISLANDS", "U.S. VIRGIN ISLANDS",
        "VIRGIN ISLANDS", "AS", "AMERICAN SAMOA", "MP", "NORTHERN MARIANA ISLANDS",
    ]
}
