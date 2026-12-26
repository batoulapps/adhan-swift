# Calculation Parameters Guide

## Calculation parameters

To calculate an instance of PrayerTimes, a CalculatonParameters struct is required. Instead of manually initializing this struct it is recommended to use one of the pre-populated instances by calling the `params` var on the `CalculationMethod` enum. You can then further customize the calculation parameters if needed.

```swift
var params = CalculationMethod.moonsightingCommittee.params
params.madhab = .hanafi
params.adjustments.fajr = 2
```

| Parameter | Description |
| --------- | ----------- |
| method    | Which preset from the CalculationMethod enum was used. Default value is `other`. |
| fajrAngle | Angle of the sun below the horizon used to calculate Fajr. |
| maghribAngle | Angle of the sun below the horizon used to calculate Maghrib, used for some Calculation Methods. |
| ishaAngle | Angle of the sun below the horizon used to calculate Isha. |
| ishaInterval | Minutes after Maghrib (if set, the time for Isha will be Maghrib plus ishaInterval). |
| madhab | Which setting from the Madhab enum to use for calculating Asr. |
| highLatitudeRule | Which setting from the HighLatitudeRule enum to use for calculating the minimum time for Fajr and the maximum time for Isha. |
| adjustments | PrayerAdjustments struct with custom prayer time adjustments in minutes for each prayer time. |
| rounding | The behavior for rounding prayer times. Either to nearest minute, to the higher minute, or none.  |
| shafaq | Used by the MoonsightingCommittee method to determine how to calculate Isha. See explanation of values below. |
| polarCircleResolution | Which setting from the PolarCircleResolution enum to use for resolving prayer times inside the polar circles. Default value is `aqrabBalad`. |
| elevationFromHorizon | Height in meters of the observer above the horizon, used for sunrise and Maghrib. An `ElevationFromHorizon` value with a single height for both, or separate `sunrise` and `sunset` heights. Default value is `0`. See below. |

Prayer times, including sunrise, must be at least five minutes apart and in the correct order. If the PrayerAdjustments given leaves less than five minutes between times or reverses their order, `PrayerTimes` returns `nil` without triggering a polar circle resolution.

## CalculationMethod

Preset calculation parameters for different regions.

| Value | Description |
| ----- | ----------- |
| muslimWorldLeague | Muslim World League. Standard Fajr time with an angle of 18°. Earlier Isha time with an angle of 17°. |
| egyptian | Egyptian General Authority of Survey. Early Fajr time using an angle 19.5° and a slightly earlier Isha time using an angle of 17.5°. |
| karachi | University of Islamic Sciences, Karachi. A generally applicable method that uses standard Fajr and Isha angles of 18°. |
| ummAlQura | Umm al-Qura University, Makkah. Uses a fixed interval of 90 minutes from maghrib to calculate Isha. And a slightly earlier Fajr time with an angle of 18.5°. *Note: you should add a +30 minute custom adjustment for Isha during Ramadan.* |
| dubai | Used in the UAE. Slightly earlier Fajr time and slightly later Isha time with angles of 18.2° for Fajr and Isha in addition to 3 minute offsets for sunrise, Dhuhr, and Maghrib, and a 1 minute offset for Asr. |
| qatar | Same Isha interval as `ummAlQura` but with the standard Fajr time using an angle of 18°. |
| kuwait | Standard Fajr time with an angle of 18°. Slightly earlier Isha time with an angle of 17.5°. |
| moonsightingCommittee | Method developed by Khalid Shaukat, founder of Moonsighting Committee Worldwide. Uses standard 18° angles for Fajr and Isha in addition to seasonal adjustment values. This method automatically applies the 1/7 approximation rule for locations at or beyond 55° latitude, north or south. Recommended for North America and the UK. |
| singapore | Majlis Ugama Islam Singapura (MUIS). Early Fajr time with an angle of 20° and standard Isha time with an angle of 18°. |
| malaysia | Jabatan Kemajuan Islam Malaysia (JAKIM). Uses 18° for Fajr and Isha. JAKIM moved Fajr from 20° to 18° in 2019. Adds 1 minute to Dhuhr and moves sunrise 1 minute earlier. |
| malaysiaKelantan | For the Malaysian state of Kelantan. Matches `malaysia` except for a 17° Isha angle. Fajr remains at 18°. |
| indonesia | Kementerian Agama Republik Indonesia (Kemenag). Uses angles of 20° for Fajr, 1° for Maghrib, and 18° for Isha. Applies a 2-minute safety margin with additional adjustments for sunrise and Dhuhr. |
| turkey | Diyanet İşleri Başkanlığı, the Presidency of Religious Affairs of Turkey. The Diyanet method for Turkey, the Middle East, and other countries that don't reach above 44.4° north. Standard Fajr time with an angle of 18° and an Isha angle of 17°, with offsets for sunrise, Dhuhr, Asr, and Maghrib. See [Diyanet](DIYANET.md). |
| diyanetInternational | The version of the Diyanet rules for countries that reach above 44.4° north, such as those in North America and most of Europe. Matches `turkey` except for an earlier Isha with an angle of 16°. Both methods have Diyanet's own rules for high latitudes. See [Diyanet](DIYANET.md). |
| tehran | Institute of Geophysics, University of Tehran. Early Isha time with an angle of 14°. Slightly later Fajr time with an angle of 17.7°. Calculates Maghrib based on the sun reaching an angle of 4.5° below the horizon. |
| northAmerica | Also known as the ISNA method. Can be used for North America, but the moonsightingCommittee method is preferable. Gives later Fajr times and early Isha times with angles of 15°. |
| other | Defaults to angles of 0°, should generally be used for making a custom method and setting your own values. |

If you previously used `.singapore` for Malaysia or Indonesia, switch to `.malaysiaKelantan` in Kelantan, `.malaysia` elsewhere in Malaysia, or `.indonesia` in Indonesia. The `.singapore` calculation is unchanged. Update any exhaustive `switch` statements over `CalculationMethod` to handle all three new cases.

If you use `.turkey` in a country that reaches above 44.4° north, switch to `.diyanetInternational` to match the Diyanet timetable for Isha. First check [which method to use](DIYANET.md#which-method-to-use), because there are exceptions. It is also a new case for exhaustive `switch` statements.

Both Malaysian methods calculate times at the coordinates you supply. JAKIM publishes times for entire zones using designated reference points, which can differ for sunrise and the five prayers. For exact agreement with a zone's timetable, use [JAKIM's e-Solat schedule](https://www.e-solat.gov.my/).

### Ignored parameters

Some methods ignore parameters that don't fit their calculation. Setting them has no effect.

| Method | Ignored parameters |
| ------ | ------------------ |
| moonsightingCommittee | `highLatitudeRule`. From 55° north or south also `fajrAngle` and `ishaAngle`. |
| turkey, diyanetInternational | `highLatitudeRule`, `ishaInterval`, and `maghribAngle`. From about 44.4° north, an `ishaAngle` above 16° is treated as 16°. |
| ummAlQura, qatar | `ishaAngle`, because they have an `ishaInterval`. |
| All except moonsightingCommittee | `shafaq` |

For any method that uses `ishaInterval`, setting it makes `ishaAngle` and `shafaq` ignored.

### Choosing a method by region

Diyanet and Malaysia each have two methods. `diyanet(for:)` returns the right one for a country and `malaysia(for:)` for a state.

```swift
CalculationMethod.diyanet(for: Region(isoCountryCode: "DE")) // diyanetInternational

let kelantan = Region(isoCountryCode: "MY", administrativeArea: "Kelantan")
CalculationMethod.malaysia(for: kelantan) // malaysiaKelantan
```

On Apple platforms you can also pass in the `CLPlacemark` from a geocoding request. Request it in English, because the name of the state can otherwise be in the user's language, such as 吉兰丹州 for Kelantan.

```swift
let english = Locale(identifier: "en")
if let placemark = try await CLGeocoder().reverseGeocodeLocation(location, preferredLocale: english).first {
    let params = CalculationMethod.malaysia(for: placemark).params
}
```

When you create a `Region` yourself, use the territory's own two-letter ISO country code if it has one, such as `RE` for Réunion, `HK` for Hong Kong, or `UM` for the US Minor Outlying Islands. The country it belongs to with a subdivision code, such as `FR` with `FR-RE`, can select a different Isha angle.

If the country or state is missing or unknown, they return `turkey` and `malaysia`. These have the later Isha of the two methods, so it won't be before its time.

## Madhab

Rule for calculating the time for Asr.

| Value | Description |
| ----- | ----------- |
| shafi | Earlier Asr time (use for Shafi, Maliki, Hanbali, and Jafari). |
| hanafi | Later Asr time. |

## HighLatitudeRule

Rule for approximating Fajr and Isha at high latitudes.

| Value | Description |
| ----- | ----------- |
| middleOfTheNight | Fajr won't be earlier than the midpoint of the night and isha won't be later than the midpoint of the night. This is the default value to prevent fajr and isha crossing boundaries. |
| seventhOfTheNight | Fajr will never be earlier than the beginning of the last seventh of the night and Isha will never be later than the end of the first seventh of the night. This is recommended to use for locations above 48° latitude to prevent prayer times that would be difficult to perform. |
| twilightAngle | The night is divided into portions of roughly 1/3. The exact value is derived by dividing the fajr/isha angles by 60. This can be used to prevent difficult fajr and isha times at certain locations. |

You can get the recommended High Latitude Rule for a location by calling the `recommended(for:)` function and passing in the coordinates for the location.

```
let myCoordinates = Coordinates(latitude: 48.983226, longitude: -3.216649)
let highLatRule = HighLatitudeRule.recommended(for: myCoordinates)
```

## PolarCircleResolution

Strategy used to resolve prayer times for locations inside the polar circles, where the sun may not rise or set, or may not reach the angle required for a given prayer, on certain days of the year.

| Value | Description |
| ----- | ----------- |
| aqrabBalad | (default) Finds the closest location (moving toward the equator at the same longitude) for which prayer times can be computed. |
| aqrabYaum | Finds the closest date (forward or backward) for which prayer times can be computed. |
| unresolved | Leaves prayer times unresolved, `PrayerTimes` initialization returns nil when they can't be computed. See [README](README.md#polar-circle-locations). |

#### Shafaq

Shafaq is used by the MoonsightingCommittee method to determine what type of twilight to use in order to determine the time for Isha.

| Value | Description |
| ----- | ----------- |
| general | General is a combination of Ahmer and Abyad. This is the defualt value and will provide more reasonable times for locations at higher latitudes. |
| ahmer | Ahmer means the twilight is the red glow in the sky. Used by the Shafi, Maliki, and Hanbali madhabs. This generally produces an earlier Isha time. |
| abyad | Abyad means the twilight is the white glow in the sky. Used by the Hanafi madhab. This generally produces a later Isha time. |

#### ElevationFromHorizon

An observer who is higher than the horizon can see further around the curve of the Earth, so the sun rises earlier and sets later for them. `elevationFromHorizon` is the height in meters of the observer **above the horizon they are looking at**. It changes sunrise using the `sunrise` value, and Maghrib using the `sunset` value. Times defined relative to sunrise or sunset shift with them (Isha when using `ishaInterval`, and the night length used by high latitude rules and Sunnah times). Fajr, Dhuhr, Asr, Isha, and an angle based Maghrib are not affected.

```swift
var params = CalculationMethod.muslimWorldLeague.params
// 450 meters above both the eastern and western horizon
params.elevationFromHorizon = ElevationFromHorizon(450)
// or different values for the eastern (sunrise) and western (sunset) horizon
params.elevationFromHorizon = ElevationFromHorizon(sunrise: 450, sunset: 0)
```

**This is not the elevation of the observer above sea level.** Do not pass the altitude reported by a device's GPS (such as `CLLocation.altitude`) or an elevation lookup for the user's coordinates. A city on a plateau (e.g. Denver, Mexico City, Addis Ababa, or Sana'a) is at the same elevation as its horizon, so the correct value is `0`. Using its elevation above sea level would make Maghrib about 7 to 9 minutes too late, and sunrise about as much too early. Only use this value when the height above the horizon is actually known, such as a tower or hill with an open view of a sea level horizon. Negative values, such as in a valley where the horizon is higher than the observer, are treated as `0`.

See [Elevation](ELEVATION.md) for how the adjustment is calculated, why Fajr and Isha are not adjusted, and the references used.
