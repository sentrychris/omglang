# date

Says what time it is, or shows another moment, in any form.

    date [OPTIONS] [+FORMAT]
    date -s DATE

- `-d DATE`: another moment: `tomorrow`, `3 days ago`, `next friday 10:00`,
  `2027-01-31 12:00`, `@SECONDS` since 1970
- `-r FILE`: when this file was changed
- `-f FILE`: the moments that are in a file, one in each line
- `-u`: in UTC, and not in the time of this place
- `-I`: as 2026-12-25; `-Iseconds` has the time as well, `-Ihours` and
  `-Iminutes` a part of it
- `-R`: as in mails
- `--rfc-3339=seconds`: as 2026-12-25 14:03:07+01:00
- `-s DATE`: sets the clock of the machine, which only root may do

In a format `%Y` is the year, `%m` the month, `%d` the day, `%H` the hour,
`%M` the minute, `%S` the second, `%A` the name of the day, `%B` that of the
month, `%V` the number of the week, `%Z` the zone and `%s` the seconds since
1970.

## Examples

    date +%Y-%m-%d
    date -d 'last monday' +%d.%m.
    TZ=Asia/Tokyo date
    admin date -s '2026-12-25 14:00'

See also [cal](cal.md), [touch](touch.md).
