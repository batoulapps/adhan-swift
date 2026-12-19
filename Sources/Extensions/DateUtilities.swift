//
//  Date+Extension.swift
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

internal extension Date {

    func adjusted(by offset: Minute, rounding: Rounding) -> Date {
        addingTimeInterval(offset.timeInterval).roundedMinute(rounding: rounding)
    }

    func roundedMinute(rounding: Rounding = .nearest) -> Date {
        let cal: Calendar = .gregorianUTC
        var components = cal.dateComponents([.year, .month, .day, .hour, .minute, .second], from: self)

        let minute: Double = Double(components.minute ?? 0)
        let second: Double = Double(components.second ?? 0)

        switch rounding {
        case .nearest:
            components.minute = Int(minute + round(second/60))
            components.second = 0
        case .up:
            components.minute = Int(minute + ceil(second/60))
            components.second = 0
        case .none:
            components.minute = Int(minute)
            components.second = Int(second)
        }

        return cal.date(from: components) ?? self
    }
}

internal extension DateComponents {
    
    func settingHour(_ value: Double) -> DateComponents? {
        // Floor to whole seconds before splitting into components. Compare in
        // hours because multiplying an exact second such as -61 / 3600 by
        // 3600 can put it just below that second.
        let nearest = (value * TimeInterval.hour).rounded()
        let seconds = value < nearest / TimeInterval.hour ? nearest - 1 : nearest

        // Rounding the hour down keeps minutes and seconds positive before midnight.
        let hours = value.rounded(.down)
        guard let hour = Int(exactly: hours),
              let secondsInHour = Int(exactly: seconds - hours * TimeInterval.hour) else {
            return nil
        }

        var components = self
        components.hour = hour
        components.minute = secondsInHour / 60
        components.second = secondsInHour % 60
        return components
    }
}

internal extension Calendar {
    
    /// All calculations are done using a gregorian calendar with the UTC timezone
    static let gregorianUTC: Calendar = {
        guard let utc = TimeZone(identifier: "UTC") else {
            fatalError("Unable to instantiate UTC TimeZone.")
        }

        return gregorian(in: utc)
    }()

    static func gregorian(in timeZone: TimeZone) -> Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        return cal
    }
}

internal extension TimeInterval {
    static var hour: TimeInterval {
        3600
    }
}
