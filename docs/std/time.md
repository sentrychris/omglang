<!-- Made from std/time.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/time

Dates, times of day and time zones.

```omg
import "std/time" as time

alloc start := time.parse("2026-12-26T09:30:00+01:00")
time.format(start, "%A, %-d %B %Y, %H:%M", "Europe/Berlin")
    # "Saturday, 26 December 2026, 09:30"
time.format(start, "%H:%M %Z", "Asia/Tokyo")       # "17:30 JST"
time.iso(start)                                    # "2026-12-26T08:30:00Z"
time.fields(start, "UTC").weekday                  # 6
```

A moment is a number, the milliseconds since the beginning of 1970 in UTC, as the builtin
`time_ms()` gives them for now. It is the same number everywhere on earth. What a clock on
the wall shows at that moment depends on where the wall is, so every proc that has to do
with years, days or hours takes a zone as its last argument:

- `""`: where this computer is, which is what counts without one
- `"UTC"`
- `"Europe/Berlin"`: a name of the IANA database
- `"+05:30"`: so far ahead of UTC all year
- `"CET-1CEST,M3.5.0,M10.5.0/3"`: a rule, as POSIX has them for the variable TZ

Where the computer is says the variable TZ, and without it the system. The past of a zone
is in the system's files (/usr/share/zoneinfo). Where there are none, as on Windows and in
a browser, a zone has the rule that it has today for all years.

What is wrong raises a ValueError: a date that there is not, a text that is no time, a zone
that nobody knows.

| | |
| --- | --- |
| [`SECOND`](#second) | So many milliseconds has a second, and the others below accordingly. |
| [`MINUTE`](#minute) | Milliseconds. |
| [`HOUR`](#hour) | Milliseconds. |
| [`DAY`](#day) | Milliseconds. |
| [`WEEK`](#week) | Milliseconds. |
| [`MONTHS`](#months) | The names of the months, in English. |
| [`DAYS`](#days) | The names of the days, Sunday first, in English. |
| [`days_of`](#days_of) | How many days a date is behind the first of January 1970, or below 0 before it. |
| [`date_of`](#date_of) | The way back: `[year, month, day]`. |
| [`is_leap`](#is_leap) | Does the year have a 29th of February? |
| [`days_in`](#days_in) | How many days a month has. |
| [`weekday_of`](#weekday_of) | The day of the week for a number of days since 1970. |
| [`is_zone`](#is_zone) | Is this a zone, so that nothing here raises because of it? |
| [`zone_names`](#zone_names) | The names of all places, in the order of the alphabet: "Africa/Abidjan" and so on. |
| [`fields`](#fields) | What a clock and a calendar show at a moment: `{year, month, day, hour, minute, second, ms, weekday, yearday, offset, zone}`. |
| [`moment`](#moment) | The way back: the moment when a clock and a calendar show this. |
| [`date`](#date) | Midnight before a day. |
| [`add`](#add) | A moment so much later, or earlier for numbers below 0: `{years, months, weeks, days, hours, minutes, seconds, ms}`, any of them. |
| [`days_between`](#days_between) | How many midnights are between two moments, below 0 when `to` is earlier. |
| [`start_of`](#start_of) | The beginning of the "year", "month", "week" (its Monday), "day", "hour" or "minute" that a moment is in. |
| [`week_of`](#week_of) | The number of a week as calendars in Europe have it (ISO 8601), and the year that the week belongs to: `[year, week]`. |
| [`format`](#format) | A moment as text. |
| [`iso`](#iso) | A moment as ISO 8601 and RFC 3339 have it, with `.123` behind the seconds where there are milliseconds. |
| [`parse`](#parse) | The moment that a text means as ISO 8601 and RFC 3339 write it: "2026-12-26", "2026-12-26 09:30", "2026-12-26T09:30:15.250+01:00". |
| [`parse_as`](#parse_as) | The moment that a text means that is written after a pattern of `format`. |

## SECOND

```omg
time.SECOND
```

So many milliseconds has a second, and the others below accordingly.

## MINUTE

```omg
time.MINUTE
```

Milliseconds.

## HOUR

```omg
time.HOUR
```

Milliseconds.

## DAY

```omg
time.DAY
```

Milliseconds.

## WEEK

```omg
time.WEEK
```

Milliseconds.

## MONTHS

```omg
time.MONTHS
```

The names of the months, in English.

## DAYS

```omg
time.DAYS
```

The names of the days, Sunday first, in English.

## days_of

```omg
time.days_of(year: Int, month: Int, day: Int): Int
```

How many days a date is behind the first of January 1970, or below 0 before it. The day
may lie outside of the month: 0 is the last one before it.

```omg
time.days_of(1970, 1, 2)                   # 1
```

## date_of

```omg
time.date_of(days: Int): [Int]
```

The way back: `[year, month, day]`.

```omg
time.date_of(1)                            # [1970, 1, 2]
```

## is_leap

```omg
time.is_leap(year: Int): Bool
```

Does the year have a 29th of February?

```omg
time.is_leap(2028)                         # true
```

## days_in

```omg
time.days_in(year: Int, month: Int): Int
```

How many days a month has.

```omg
time.days_in(2028, 2)                      # 29
```

## weekday_of

```omg
time.weekday_of(days: Int): Int
```

The day of the week for a number of days since 1970. 0 is Sunday.

```omg
time.weekday_of(time.days_of(2026, 12, 26))        # 6
```

## is_zone

```omg
time.is_zone(name: String): Bool
```

Is this a zone, so that nothing here raises because of it?

```omg
time.is_zone("Asia/Tokyo")                 # true
time.is_zone("Atlantis")                   # false
```

## zone_names

```omg
time.zone_names(): [String]
```

The names of all places, in the order of the alphabet: "Africa/Abidjan" and so on.

```omg
time.zone_names()[0]                       # "Africa/Abidjan"
```

## fields

```omg
time.fields(ms: Int, zone: String := ""): Dict
```

What a clock and a calendar show at a moment: `{year, month, day, hour, minute, second, ms,
weekday, yearday, offset, zone}`. `month`, `day` and `yearday` count from 1, `weekday` from
0, which is Sunday. `offset` is how many seconds the clock is ahead of UTC then, and `zone`
what it is called.

```omg
alloc f := time.fields(0, "UTC")
[f.year, f.month, f.day, f.weekday]        # [1970, 1, 1, 4]
```

## moment

```omg
time.moment(what: Dict, zone: String := ""): Int
```

The way back: the moment when a clock and a calendar show this. What is not said is the
first there is, so `{year: 2027}` is midnight before the first of January. A dict that
`fields` gave can be changed and handed in; `weekday`, `yearday` and `zone` in it count for
nothing, and `offset` only for an hour that comes twice.

```omg
time.iso(time.moment({year: 2027, month: 1, day: 1, hour: 20}, "UTC"))     # "2027-01-01T20:00:00Z"
time.moment({year: 2027, month: 2, day: 30})                               # ValueError
```

## date

```omg
time.date(year: Int, month: Int, day: Int, zone: String := ""): Int
```

Midnight before a day.

```omg
time.date(1970, 1, 2, "UTC")               # 86400000
```

## add

```omg
time.add(ms: Int, much: Dict, zone: String := ""): Int
```

A moment so much later, or earlier for numbers below 0: `{years, months, weeks, days, hours,
minutes, seconds, ms}`, any of them. Years to days keep the time of day, also when the clock
is changed in between, and a month that is too short ends with its last day. Hours and what
is smaller are added behind that, and are always as long.

```omg
alloc party := time.date(2027, 1, 31, "UTC")
time.iso(time.add(party, {months: 1}, "UTC"))              # "2027-02-28T00:00:00Z"
time.iso(time.add(party, {days: -1, hours: 12}, "UTC"))    # "2027-01-30T12:00:00Z"
```

## days_between

```omg
time.days_between(from: Int, to: Int, zone: String := ""): Int
```

How many midnights are between two moments, below 0 when `to` is earlier.

```omg
time.days_between(time.date(2026, 12, 26), time.date(2027, 1, 1))      # 6
```

## start_of

```omg
time.start_of(ms: Int, unit: String, zone: String := ""): Int
```

The beginning of the "year", "month", "week" (its Monday), "day", "hour" or "minute" that a
moment is in.

```omg
time.iso(time.start_of(time.parse("2026-12-26T09:30:00Z"), "month", "UTC"))    # "2026-12-01T00:00:00Z"
```

## week_of

```omg
time.week_of(ms: Int, zone: String := ""): [Int]
```

The number of a week as calendars in Europe have it (ISO 8601), and the year that the week
belongs to: `[year, week]`. A week begins on Monday, and the first one of a year is the one
with its first Thursday.

```omg
time.week_of(time.date(2027, 1, 1))        # [2026, 53]
```

## format

```omg
time.format(ms: Int, pattern: String, zone: String := ""): String
```

A moment as text. In the pattern stand for something:

| | |
| --- | --- |
| `%Y`, `%y` | the year: 2026, 26 |
| `%m`, `%B`, `%b` | the month: 01 to 12, December, Dec |
| `%d`, `%e`, `%j` | the day: 01 to 31, with a blank for the zero, 001 to 366 |
| `%A`, `%a`, `%u`, `%w` | the day of the week: Saturday, Sat, 1 to 7 (Monday is 1), 0 to 6 (Sunday is 0) |
| `%V`, `%G` | the number of the week, and its year |
| `%H`, `%I`, `%p` | the hour: 00 to 23, 01 to 12, AM or PM |
| `%M`, `%S`, `%L` | minutes, seconds, milliseconds |
| `%z`, `%:z`, `%Z` | the zone: +0100, +01:00, CET |
| `%s` | seconds since 1970 |
| `%F`, `%T`, `%R`, `%D`, `%c` | the same as `%Y-%m-%d`, `%H:%M:%S`, `%H:%M`, `%m/%d/%y`, `%a %b %e %T %Y` |
| `%%` | a percent sign |

With `-` behind the `%` a number has no zeros in front. The names are English.

```omg
time.format(0, "%-d.%-m.%Y", "UTC")        # "1.1.1970"
time.format(0, "%a %H:%M", "UTC")          # "Thu 00:00"
time.format(0, "YYYY-MM-DD")               # ValueError
```

## iso

```omg
time.iso(ms: Int, zone: String := "UTC"): String
```

A moment as ISO 8601 and RFC 3339 have it, with `.123` behind the seconds where there are
milliseconds. In a zone it ends with the offset.

```omg
time.iso(1500)                             # "1970-01-01T00:00:01.500Z"
time.iso(0, "+01:00")                      # "1970-01-01T01:00:00+01:00"
```

## parse

```omg
time.parse(text: String, zone: String := ""): Int
```

The moment that a text means as ISO 8601 and RFC 3339 write it: "2026-12-26",
"2026-12-26 09:30", "2026-12-26T09:30:15.250+01:00". One that does not say how far its
clock is ahead of UTC is meant in `zone`.

```omg
time.parse("1970-01-02", "UTC")            # 86400000
time.parse("tomorrow")                     # ValueError
```

## parse_as

```omg
time.parse_as(text: String, pattern: String, zone: String := ""): Int
```

The moment that a text means that is written after a pattern of `format`. Numbers may have
fewer digits, a blank stands for any number of blanks, and a year of two digits is one from
1969 to 2068. `%L` stands for the digits behind a point, three or not: `.5` is half a
second. `%Z` is UTC, GMT or Z, as the letters of other zones mean several. The name of a day
is read and counts for nothing.

```omg
time.iso(time.parse_as("26.12.2026 09:30", "%d.%m.%Y %H:%M", "UTC"))   # "2026-12-26T09:30:00Z"
time.parse_as("26 Dec", "%d.%m.")                                      # ValueError
```
