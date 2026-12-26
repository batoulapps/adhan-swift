//
//  Coordinates.swift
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

public struct Coordinates: Codable, Equatable {
    let latitude: Double
    let longitude: Double
    let timeZone: TimeZone?

    /// - Parameters:
    ///   - latitude: Degrees (value must be between -90 and 90).
    ///   - longitude: Finite degrees, normalized to the range -180 to 180.
    ///   - timeZone: The location's own time zone, not the device's. Required for
    ///     locations near the International Date Line, which otherwise may get the
    ///     previous or next day's times.
    public init(latitude: Double, longitude: Double, timeZone: TimeZone? = nil) {
        self.latitude = latitude
        self.timeZone = timeZone

        // Keep the sign at 180° so local mean time distinguishes UTC+12 from UTC-12.
        let remainder = longitude.truncatingRemainder(dividingBy: 360)
        if remainder > 180 {
            self.longitude = remainder - 360
        } else if remainder < -180 {
            self.longitude = remainder + 360
        } else {
            // A longitude such as -360 leaves a remainder of -0.0, which is stored as 0
            self.longitude = remainder == 0 ? 0 : remainder
        }
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            latitude: values.decode(Double.self, forKey: .latitude),
            longitude: values.decode(Double.self, forKey: .longitude),
            timeZone: values.decodeIfPresent(TimeZone.self, forKey: .timeZone)
        )
    }
    
    var latitudeAngle: Angle {
        return Angle(latitude)
    }
    
    var longitudeAngle: Angle {
        return Angle(longitude)
    }
}
