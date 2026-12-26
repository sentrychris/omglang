# date: how a moment is written, and how one is read. What depends on now is
# not here, except where the answer is the same every day.
t() { printf '%s\n' "\$ date $*"; date "$@"; echo "= $?"; }
w() { echo "$1 | $(date -d "$1" '+%a %F %T.%3N %z' || echo "no date")"; }
at='2024-02-29 03:04:05.678'
t -d "$at"
for form in '%a %A %b %B %h' '%c' '%C %y %Y %G %g' '%d %e %j' '%D' '%F' '%H %I %k %l' '%M %S %s' '%N %3N %6N %-N' '%n%t%%' \
    '%p %P %r' '%R %T %X %x' '%u %w %U %V %W' '%z %:z %::z %:::z %Z' '%q' '%-d|%_d|%0e|%-H|%_H|%-I|%-j|%-m|%_m' '%^a %^B %#Z %#p' \
    '%10Y|%-10d|%_5d|%05d|%3S' '%+4Y' '%Q %E %' '%Ey %Od' '%012s' 'no form' 'two  blanks'; do
    t -d "$at" "+$form"
done
t -u -d "$at" +%Z
t -d "$at" -R
for how in date hours minutes seconds ns; do t -d "$at" -I$how; done
t -d "$at" -I
for how in date seconds ns; do t -d "$at" --rfc-3339=$how; done
t -d "$at" --iso-8601=x
t -d "$at" -R -I
t +a +b
t x
t -d nothing
t -r /no/such
t --date='@0' '+%s %F'
touch -d "$at" file
t -r file '+%F %T'
printf '2001-02-03\nwhat\n@86400\n' > list
t -f list '+%F'
for zone in Europe/Berlin America/New_York Asia/Kolkata Australia/Lord_Howe 'EST5EDT,M3.2.0,M11.1.0' '<+03>-3'; do
    for one in 2024-01-15 2024-07-15 '2024-03-31 12:00' '2024-10-27 12:00'; do
        echo "$zone $(TZ=$zone date -d "$one" '+%s %c %z %Z')"
    done
done

echo "-- dates in words"
while IFS= read -r line; do w "$line"; done << 'END'
2001-02-03
2001-02-03 04:05
2001-02-03 4:5
2001-02-03T04:05:06
2001-02-03T04:05:06.789Z
2001-02-03T04:05+01
2001-02-03t04:05
2001-02-03 04:05:06 -0530
2001-02-03 04:05:06,5 +01:00
2001-02-03 04:05 UTC
2001-02-03 04:05 UTC+2
2001-02-03 04:05 EST
2001-02-03 04:05 EST DST
2001-02-03 04:05 JST
2001-02-03 4pm
2001-02-03 4:05 p.m.
2001-02-03 12am
2001-02-03 13pm
2001-02-03 17
2001-02-03 1730
01-2-3
70-2-3
2/3/2001
2/3/01
2001/2/3
3 Feb 2001
3 February 2001
Feb 3 2001
Feb 3, 2001
feb. 3, 2001 10:00
3-Feb-2001
Feb-3-2001
3feb2001
Sat, 03 Feb 2001 04:05:06 +0100
Sat Feb  3 04:05:06 2001
Sat Feb  3 04:05:06 CET 2001
20010203
20010203 0405
010203
(a remark) 2001-02-03 (and (another)) 04:05
2001-02-03 1 day
2001-02-03 +1 day
2001-02-03 1 day ago
2001-02-03 -1 day ago
2001-02-03 04:05 next day
2001-02-03 04:05 2 weeks ago
2001-02-03 fortnight
2001-02-03 3 hours 5 minutes 7 seconds
2001-02-03 1.5 seconds
2001-02-03 90 sec
2001-02-03 last month
2001-02-03 last year
2001-02-03 third week
2001-01-31 1 month
2004-02-29 1 year
2001-02-03 yesterday
2001-02-03 tomorrow
2001-02-03 04:05 tomorrow
2001-02-03 1 year 2 months 3 days ago
2001-02-03 04:05 + 1 day
2001-02-03 04:05 1 day
2001-02-03 04:05 UTC +1 day
2001-02-03 monday
@0
@1000000000
@-1.5
 @5 
TZ="Europe/Berlin" 2001-02-03 04:05
TZ="Asia/Tokyo" 2001-07-03 04:05
2001-02-30
2001-13-01
2001-02-03 24:00
2001-02-03 04:60
2001-02-03 2001-02-04
2001-02-03 04:05 05:06
2001-02
Feb 2001
Feb
nonsense
2001-02-03 nonsense
2001-02-03 +1
noon
next
12345
@
@5 1 day
END
echo "-- the hour that is left out, and those around it"
export TZ=Europe/Berlin
w '2026-03-29 01:59'
w '2026-03-29 02:30'
w '2026-03-29 03:00'
w '2026-03-28 02:30 1 day'
w '2026-03-28 12:00 1 day'
w '2026-03-28 12:00 24 hours'
w '2026-10-24 12:00 1 day'
w '2026-10-24 12:00 24 hours'
export TZ=UTC
echo "-- from today on"
[ "$(date -d today +%F)" = "$(date +%F)" ] && echo today
[ "$(date -d tomorrow +%F)" = "$(date -d '1 day' +%F)" ] && echo tomorrow
for day in monday tue Wednesday thurs fri sat sunday; do date -d "next $day" +%A; date -d "last $day 10:00" '+%a %T'; date -d "$day" +%T; done
[ "$(date -d "$(date +%A)" +%F)" = "$(date +%F)" ] && echo "this day is today"
a=$(date -d "next $(date +%A)" +%s) b=$(date -d "$(date +%A)" +%s) c=$(date -d "last $(date +%A)" +%s)
echo $(((a - b) / 86400)) $(((b - c) / 86400))
date -d 10:00 +%T
date -d 'tomorrow 10:00' +%T
t -ud @0 -Iseconds
t -uId -d "$at"
t -Iu
[ "$(date -uI)" = "$(date -u +%F)" ] && echo "-uI is today"
printf '1 Jan 2001\n99999999999999999999999\n@5\n2001-02-03 04:05:06.12000000000000000000\n' > list
t -u -f list '+%F %T.%3N'
