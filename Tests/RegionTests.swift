//
//  RegionTests.swift
//  Adhan
//
//  Copyright © 2026 Batoul Apps. All rights reserved.
//

import XCTest
@testable import Adhan
#if canImport(MapKit) && canImport(Contacts)
import Contacts
import MapKit
#endif

class RegionTests: XCTestCase {

    private func diyanet(_ countryCode: String?) -> CalculationMethod {
        return .diyanet(for: Region(isoCountryCode: countryCode))
    }

    private func malaysia(_ state: String?) -> CalculationMethod {
        return .malaysia(for: Region(isoCountryCode: "MY", administrativeArea: state))
    }

    // Countries that reach above 44.4° north and also have cities south of it. This is where the two
    // methods give different times. Diyanet's timetables of December 26, 2026 have Isha at 16° there.
    func testDiyanetInternationalCountries() {
        for code in ["BA", "CA", "CN", "FR", "HR", "IT", "KZ", "MN", "RO", "RS", "RU", "US"] {
            XCTAssertEqual(diyanet(code), .diyanetInternational, code)
        }
        XCTAssertEqual(diyanet("de"), .diyanetInternational)
    }

    func testDiyanetTurkeyCountries() {
        // Includes the countries closest to 44.4° north, and Japan and Uzbekistan, which reach above it
        for code in ["TR", "SA", "MY", "BG", "ES", "GE", "JP", "KG", "ME", "UZ", "XK"] {
            XCTAssertEqual(diyanet(code), .turkey, code)
        }
        // Territories don't follow the country they belong to
        for code in ["GP", "GU", "HK", "MO", "PR", "RE"] {
            XCTAssertEqual(diyanet(code), .turkey, code)
        }
    }

    // Apple's geocoder returns the first three territories as states of the United States
    func testDiyanetUSTerritories() {
        for state in ["PR", "Puerto Rico", "Guam", "United States Virgin Islands", "Virgin Islands",
                      "AS", "American Samoa", "MP", "Northern Mariana Islands", "US-PR", "US-GU", "US-VI", "US-AS", "US-MP"] {
            XCTAssertEqual(CalculationMethod.diyanet(for: Region(isoCountryCode: "US", administrativeArea: state)), .turkey, state)
        }
        for state in ["NY", "New York", "HI", "PA", "US-NY", nil] {
            XCTAssertEqual(CalculationMethod.diyanet(for: Region(isoCountryCode: "US", administrativeArea: state)), .diyanetInternational, state ?? "nil")
        }
    }

    func testDiyanetUnknownCountry() {
        XCTAssertEqual(diyanet(nil), .turkey)
        XCTAssertEqual(diyanet(""), .turkey)
        XCTAssertEqual(diyanet("Germany"), .turkey)
    }

    func testMalaysia() {
        for state in ["Kelantan", "KELANTAN", "Kelantan Darul Naim", "MY-03", "my-03"] {
            XCTAssertEqual(malaysia(state), .malaysiaKelantan, state)
        }
        for state in ["Selangor", "Terengganu", "MY-11", "", nil] {
            XCTAssertEqual(malaysia(state), .malaysia, state ?? "nil")
        }
    }

    #if canImport(MapKit) && canImport(Contacts)
    func testPlacemark() {
        let address = CNMutablePostalAddress()
        address.isoCountryCode = "MY"
        address.state = "Kelantan"
        let kotaBharu = CLLocationCoordinate2D(latitude: 6.125, longitude: 102.238)
        let placemark: CLPlacemark = MKPlacemark(coordinate: kotaBharu, postalAddress: address)

        XCTAssertEqual(CalculationMethod.malaysia(for: placemark), .malaysiaKelantan)
        XCTAssertEqual(CalculationMethod.diyanet(for: placemark), .turkey)
    }
    #endif
}
