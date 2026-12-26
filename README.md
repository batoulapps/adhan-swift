# Adhan Swift

Adhan Swift is a well tested and well documented library for calculating Islamic prayer times.

All astronomical calculations are high precision equations directly from the book _“Astronomical Algorithms” by Jean Meeus_. This book is recommended by the Astronomical Applications Department of the U.S. Naval Observatory and the Earth System Research Laboratory of the National Oceanic and Atmospheric Administration.

Implementations of Adhan in other languages can be found in the parent repo [Adhan](https://github.com/batoulapps/Adhan).

## Installation

### Swift Package Manager

- Project > Package Dependencies
- Add https://github.com/batoulapps/adhan-swift.git
- Select "Up to Next Major" with "1.5.0"

## Usage

To get prayer times initialize the `PrayerTimes` struct passing in coordinates,
date, and calculation parameters.

```swift
let prayers = PrayerTimes(coordinates: coordinates, date: date, calculationParameters: params)
```

### Initialization parameters

#### Coordinates

Create a `Coordinates` struct with the latitude and longitude for the location
you want prayer times for.

```swift
let coordinates = Coordinates(latitude: 35.78056, longitude: -78.6389)
```

Latitude must be within ±90°. Any finite longitude is accepted and wrapped
into the range −180° to +180°. For example, −190° becomes +170°. Without a
time zone, +180° uses UTC+12 and −180° uses UTC−12.

You can also pass in the location's time zone. Without it, certain places near
the international date line (South Pacific Islands) may get either the previous
or next day's times instead. Use the time zone of the location, not the device's.

```swift
let coordinates = Coordinates(latitude: -21.1368, longitude: -175.2011,
                              timeZone: TimeZone(identifier: "Pacific/Tongatapu")) // Nuku'alofa
```

#### Date

To avoid confusion with timezones, the date parameter passed in should be an instance of
`DateComponents`. The year, month, and day components need to be populated. All other
components will be ignored. The year, month and day values should be for the local date
that you want prayer times for. These date components are expected to be for the Gregorian calendar.

```swift
let cal = Calendar(identifier: Calendar.Identifier.gregorian)
let date = cal.dateComponents([.year, .month, .day], from: Date())
```

### Calculation parameters & Calculation Methods

The rest of the needed information is contained within the `CalculationParameters` struct.

[Calculation Parameters & Methods Guide](METHODS.md)

Diyanet and Malaysia have different methods for different regions. The library can choose the right one, see
[Choosing a method by region](METHODS.md#choosing-a-method-by-region).

```swift
let region = Region(isoCountryCode: "DE")
let params = CalculationMethod.diyanet(for: region).params
```

If the location is above its horizon, such as a hill or tower overlooking the
sea, see [Elevation](ELEVATION.md) for adjusting sunrise and Maghrib.
See [Diyanet](DIYANET.md) for how the `turkey` and `diyanetInternational` methods follow the timetables published by Diyanet.

### Prayer Times

Once the `PrayerTimes` struct has been initialized it will contain members
for all five prayer times and the time for sunrise. The prayer times will be instances
of `Date` and as such will refer to a fixed point in universal time. To display these
times for the local timezone you will need to create a date formatter and set
the appropriate timezone.

```swift
let formatter = DateFormatter()
formatter.timeStyle = .medium
formatter.timeZone = TimeZone(identifier: "America/New_York")!

print("fajr \(formatter.string(from: prayers.fajr))")
```

#### Polar circle locations

Near the polar circles (latitudes beyond ±66.56°) the sun may not rise or
set, or may not reach the angle required for a given prayer, on certain days
of the year. By default, the `polarCircleResolution` calculation parameter is
set to `aqrabBalad`, which automatically substitutes the closest latitude
(at the same longitude) for which prayer times can be computed, so this is
handled for you in almost every case.

It's still possible, though rare, for a substitute to not be found (or if
you've set `polarCircleResolution` to `unresolved` yourself), in which case
`PrayerTimes` cannot compute that day's times and initialization returns nil.

See [`polarCircleResolution`](METHODS.md#polarcircleresolution) for the other
available resolution strategies.

## Full Example

```swift
let formatter = DateFormatter()
formatter.timeStyle = .medium
formatter.timeZone = TimeZone(identifier: "America/New_York")!

let cal = Calendar(identifier: Calendar.Identifier.gregorian)
let date = cal.dateComponents([.year, .month, .day], from: Date())

let coordinates = Coordinates(latitude: 35.78056, longitude: -78.6389)

var params = CalculationMethod.northAmerica.params
params.madhab = .hanafi

if let prayers = PrayerTimes(coordinates: coordinates, date: date, calculationParameters: params) {
    print("fajr \(formatter.string(from: prayers.fajr))")
    print("sunrise \(formatter.string(from: prayers.sunrise))")
    print("dhuhr \(formatter.string(from: prayers.dhuhr))")
    print("asr \(formatter.string(from: prayers.asr))")
    print("maghrib \(formatter.string(from: prayers.maghrib))")
    print("isha \(formatter.string(from: prayers.isha))")
}
```

## Convenience Utilities

The `PrayerTimes` struct has functions for getting the current prayer and the next prayer. You can also get the time for a specified prayer, making it
easier to dynamically show countdowns until the next prayer.

```swift
let prayerTimes = PrayerTimes(coordinates: coordinates, date: date, calculationParameters: params)

let current = prayerTimes.currentPrayer()
let next = prayerTimes.nextPrayer()
let countdown = prayerTimes.time(for: next)
```

## Sunnah Times

The Adhan library can also calulate Sunnah times. Given an instance of `PrayerTimes`, you can get a `SunnahTimes` struct with the times for Qiyam.

```swift
if let sunnahTimes = SunnahTimes(from: todayPrayers) {
	print(dateFormatter.string(from: sunnahTimes.lastThirdOfTheNight)
	print(dateFormatter.string(from: sunnahTimes.middleOfTheNight)
}
```

`SunnahTimes` internally computes a second `PrayerTimes` for the following
day (using the same coordinates and calculation parameters) to determine the
length of the night. That computation can fail independently of the
`PrayerTimes` you passed in - near the polar circle, today's times may be
computable while tomorrow's aren't - so `SunnahTimes` initialization can
return nil even when the `PrayerTimes` you passed in is valid.

## Qibla Direction

Get the direction, in degrees from North, of the Qibla from a given set of coordinates.

```swift
let nyc = Coordinates(latitude: 40.7128, longitude: -74.0059)
let qiblaDirection = Qibla(coordinates: nyc).direction
```

## Contributing

Adhan is made publicly available to provide a well tested and well documented library for Islamic prayer times to all
developers. We accept feature contributions provided that they are properly documented and include the appropriate
unit tests. We are also looking for contributions in the form of unit tests of of prayer times for different
locations, we do ask that the source of the comparison values be properly documented. For all pull requests, 
use `develop` as the base branch.

## License

Adhan is available under the MIT license. See the LICENSE file for more info.
