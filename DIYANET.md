# Diyanet (`turkey` and `diyanetInternational`)

How the `turkey` and `diyanetInternational` calculation methods reproduce the timetables of Diyanet İşleri Başkanlığı, the Presidency of Religious Affairs of Turkey. Diyanet publishes its criteria, but not every detail that is needed to calculate the same minute. Those details were inferred by comparing calculations with the timetables Diyanet publishes, and they are listed separately below.

## What Diyanet states

From its [criteria](https://awqatsalah.com/sub/34/tespit-kriterleri), which follow the [2021 congress on prayer times](https://awqatsalah.com/sub/12/uluslararasi-namaz-vakitleri-kongresi-sonuc-bildirgesi) and are in use since 2023, and its page on [temkin](https://vakithesaplama.diyanet.gov.tr/temkin.php):

- Fajr is at 18°. The criteria, which are for timetables outside of Turkey, use 16° for Isha.
- Precautionary minutes (temkin): sunrise −7, Dhuhr +5, Asr +4, Maghrib +7. Fajr and Isha have none.
- Asr is when the shadow has grown by one length of the object. When there is no shadow, Asr is at Dhuhr.
- The day and the night are never shorter than 5 hours.
- When the real Isha is later than a third of the night, from Maghrib to Fajr, Isha is estimated as Maghrib plus that third. Fajr is estimated as sunrise minus 18/16 of the third.
- When there is no real Fajr, the third is replaced by the share it had of the night, from sunset to sunrise, on the last day that had a Fajr.
- The estimates are introduced gradually, starting when the real time is 20 minutes away. Where Fajr occurs all year, they only apply in full on June 21.
- The estimates apply from latitude 44.5°.

These replace the 2009 decision with a limit of 80 minutes between Maghrib and Isha, which is still often quoted. The current timetables don't follow it.

## Which method to use

The methods only differ in the angle for Isha, which is 17° for `turkey` and 16° for `diyanetInternational`. From about 44.4° north both use 16°.

`CalculationMethod.diyanet(for:)` returns the right method for a country, see [Choosing a method by region](METHODS.md#choosing-a-method-by-region). To choose it yourself, go by the country, not by the user's own latitude. Use `diyanetInternational` in the whole of a country if any part of it is north of 44.4°, and `turkey` in every other country. In Europe, `turkey` is for Albania, Andorra, Bulgaria, Greece, Kosovo, Malta, Monaco, Montenegro, North Macedonia, Portugal, Spain, and Vatican City. Japan and Uzbekistan reach slightly further north, but use `turkey`. Overseas territories count as countries of their own, so Puerto Rico and Réunion use `turkey`.

## What was inferred

- **Isha is at 17° in some countries and 16° in others.** Diyanet uses 16° in the whole of a country that reaches north of about 44.4°, and 17° in Turkey and every other country. Japan and Uzbekistan reach further north but have 17°, probably because none of the cities Diyanet lists there do. This was checked for each of the 209 countries in its list, usually with three cities.
- The Sun's position is taken once per day, at 0h UT on the date, for all of the times. This is less precise than following the Sun through the day, but it is what matches. All times are 1.2 seconds later than calculated.
- The estimates begin where the real Isha on June 21 is later than a third of the night, at about 44.4° rather than exactly 44.5°.
- The third is measured from Maghrib including temkin.
- The transition is a straight line, by the day.
- The 5 hour limit applies to each half of the day, measured from Dhuhr. From 60° north, sunrise and Fajr don't go before, and Maghrib and Isha not after, their time on June 21.
- Elevation is not considered. La Paz and Denver match without it.

## Accuracy

The calculations were compared with timetables for whole years, 2190 times each.

| Compared with | Difference |
| ------------- | ---------- |
| Turkey 2027, 6 cities | At most 7 times in the year differ, by 1 minute |
| 33 cities elsewhere in 2027, from 43.5° south to 64.1° north | At most 49 times differ, by 1 minute |
| 31 more cities in 2027, picked at random after the rules were settled | No time differs by more than 1 minute |
| 171 cities in 2026, with rules and coordinates fixed from 2027 | No time differs by more than 1 minute in 168 of them. Minsk differs by 2 minutes, and Nuuk and Longyearbyen are explained below |
| 71 points in the Atlantic in 2027, from 32° south to 55° north | At most 23 times differ, by 1 minute, except at 4 points explained below |

The points in the Atlantic are the strictest test. Diyanet lists them by their exact coordinates, such as `ATLAS(44-51)`, so nothing about them is estimated.

The remaining differences of 1 minute are times that fall within about a second of the half minute where rounding changes. `DiyanetTests` checks 18 cities and 11 Atlantic points in 2027, and 7 cities in 2026.

### Where the timetables don't follow Diyanet's own rules

In a few places the published timetable has a jump that its criteria don't allow, which looks like a fault in how it is generated. The library follows the criteria there instead:

- **Fajr after midsummer, where it falls just before midnight on the clock.** This needs a latitude above 48.5° and solar noon well before 12:00, as in Oskemen in Kazakhstan and Heihe in China. In Oskemen, the 2027 timetable has Fajr at 02:15 on July 11, 23:41 on July 12, 23:56 on July 13, and 00:05 on July 14. For more than five weeks it has the real 18° time instead of the gradual transition, up to 2 hours and 14 minutes earlier than the library. Four of the Atlantic points show the same.
- **Svalbard, when the clocks change in autumn.** The gradual transition stops the day before the change and the times jump by up to 41 minutes. In 2027 the library differs by up to 36 minutes for Fajr and 10 for Isha around the start of November, in 2026 by up to 59 and 33 in late October.
- **Nuuk, for about two months in summer.** Maghrib is shown at 01:00, after Isha at about 00:55. The library has it up to 1 hour earlier, before Isha.
- **Zemplin in Slovakia** has Isha at 17°, unlike the rest of the country.
- **Far south.** The high latitude rules are not used in the southern hemisphere. When the Sun doesn't reach an angle there, as in Ushuaia, the timetable shows 00:00. On those nights the library uses a seventh of the night, which is its recommended high latitude rule there. On the first and last of them Fajr and Isha move by about 2.5 hours from one day to the next. All other nights match the timetable.

### Where the library deliberately differs

Diyanet sets Asr to the time of Dhuhr on days the Sun doesn't rise above the horizon. The library doesn't follow this, because Dhuhr and Asr are separate prayers with their own times. It handles these days like it does for every other method: Asr has to be at least 5 minutes after Dhuhr, and when there is no such time, all of the day's times are resolved with `polarCircleResolution`. By default that uses the closest latitude where the times can be calculated.

This starts at about 66° north, with a few days around December 21, and lasts longer further north. In Tromsø it is from November 21 to January 22. On those days Asr is 5 to 9 minutes after Dhuhr. Sunrise, Dhuhr, and Maghrib stay the same as Diyanet's, but Fajr is up to 14 minutes earlier and Isha up to 18 minutes later. The accuracy above doesn't include these days.

### Things to be aware of

- Diyanet calculates one time for a city, from coordinates it only publishes for Turkey. The coordinates used for cities elsewhere were estimated from the timetables.
- North of about 48.5°, the summer estimates depend on the exact day of the last real Fajr. A few hundred meters can move that day, and with it Fajr and Isha by up to 10 minutes for the rest of the summer. Results for a user's own coordinates can differ from the city's timetable by that much, even though the rules are the same.
- The rules also give all 72 times for Ankara in the 2019 test data. If Diyanet changes its criteria, these rules have to be checked again.
- `highLatitudeRule`, `ishaInterval`, `maghribAngle`, and `shafaq` are ignored, because Diyanet has its own rules for these times.
- From about 44.4° north, Isha is at 16° at most, also with a custom `ishaAngle`.
