#!/usr/bin/env python3
"""Compares tools/calendar with two libraries of Python, with rules and events that are made up.

    pip install python-dateutil icalendar recurring-ical-events      (in a venv)
    bin/omg --build tests/calendar/answer.omg answer
    python3 tests/calendar/compare.py ./answer rules  [HOW MANY [SEED]]
    python3 tests/calendar/compare.py ./answer events [HOW MANY [SEED]]

`rules`: repeat.omg and dateutil.rrule. `events`: whole calendars with time zones, times that are
left out, added or moved, event.omg and recurring_ical_events. What differs is printed, and the
exit code is 1 then. A few always do, see tools/calendar/README.md: read what the RFC says before
changing something here or there. Not part of the suite, which needs nothing from outside.
"""
import datetime as D, itertools, os, random, signal, subprocess, sys, tempfile
from zoneinfo import ZoneInfo
from dateutil.rrule import rrulestr

EPOCH = D.datetime(1970, 1, 1)
DAYS = ["SU", "MO", "TU", "WE", "TH", "FR", "SA"]
MOST = 3000


def wall(d):
    return int((d - EPOCH).total_seconds())


def shown(seconds):
    return str(EPOCH + D.timedelta(seconds=seconds))


# --- rules -------------------------------------------------------------------------------------

def numbers(r, low, high, most, negative=False):
    out = set()
    for _ in range(r.randint(1, most)):
        v = r.randint(low, high)
        out.add(-v if negative and r.random() < .3 else v)
    return ",".join(map(str, out))


def a_rule(r):
    """(start, rule, from, to, last): `last` is the end of the rule or None."""
    f = r.choice(["YEARLY"] * 3 + ["MONTHLY"] * 4 + ["WEEKLY"] * 3 + ["DAILY"] * 2 + ["HOURLY", "MINUTELY", "SECONDLY"])
    start = D.datetime(r.randint(1999, 2028), r.randint(1, 12), r.randint(1, 28), r.randint(0, 23), r.randint(0, 59), r.choice([0, 0, 0, r.randint(0, 59)]))
    if r.random() < .15:
        start = start.replace(day=31, month=r.choice([1, 3, 5, 7, 8, 10, 12]))
    if r.random() < .05:
        start = start.replace(year=2024, month=2, day=29)
    p = ["FREQ=" + f]
    if r.random() < .4:
        p.append("INTERVAL=%d" % r.randint(1, 5 if f in ("YEARLY", "MONTHLY") else 40))
    if r.random() < .35:
        p.append("BYMONTH=" + numbers(r, 1, 12, 4))
    if f != "WEEKLY" and r.random() < .3:
        p.append("BYMONTHDAY=" + numbers(r, 1, 31, 3, True))
    if f in ("YEARLY", "HOURLY", "MINUTELY", "SECONDLY") and r.random() < .15:
        p.append("BYYEARDAY=" + numbers(r, 1, 366, 4, True))
    weeks = f == "YEARLY" and r.random() < .15
    if weeks:
        p.append("BYWEEKNO=" + numbers(r, 1, 53, 3, True))
    if r.random() < .45:
        nth = r.random() < .5
        days = []
        for d in r.sample(DAYS, r.randint(1, 3)):
            if f == "MONTHLY" and nth:
                d = str(r.choice([1, 2, 3, 4, 5, -1, -2, -5])) + d
            elif f == "YEARLY" and not weeks and nth:
                d = str(r.choice([1, 2, 5, 20, 53, -1, -3, -53])) + d
            days.append(d)
        p.append("BYDAY=" + ",".join(days))
    elif weeks and not any(x.startswith(("BYMONTHDAY", "BYYEARDAY")) for x in p):
        p.append("BYDAY=" + DAYS[(start.weekday() + 1) % 7])
    if r.random() < .15:
        p.append("BYHOUR=" + numbers(r, 0, 23, 3))
    if r.random() < .15:
        p.append("BYMINUTE=" + numbers(r, 0, 59, 3))
    if r.random() < .1:
        p.append("BYSECOND=" + numbers(r, 0, 59, 2))
    if r.random() < .2 and any(x.startswith("BY") for x in p):
        p.append("BYSETPOS=" + numbers(r, 1, 6, 2, True))
    if r.random() < .3:
        p.append("WKST=" + r.choice(DAYS))
    last = None
    if r.random() < .3:
        p.append("COUNT=%d" % r.randint(1, 60))
    elif r.random() < .3:
        last = start + D.timedelta(days=r.randint(0, 3000), seconds=r.randint(0, 86400))
    span = {"YEARLY": 9000, "MONTHLY": 3000, "WEEKLY": 1500, "DAILY": 900, "HOURLY": 90, "MINUTELY": 6, "SECONDLY": 1}[f]
    begin = start + D.timedelta(days=r.choice([-3, 0, 0, r.randint(0, span)]), seconds=r.randint(0, 9999))
    return start, ";".join(p), begin, begin + D.timedelta(days=r.randint(1, span)), last


class TooLong(Exception):
    pass


def too_long(*_):
    raise TooLong()


def theirs(start, rule, begin, end, last):
    """What dateutil says. The start counts as the first time here, which it leaves out when the
    rule does not give it (RFC 5545, 3.8.5.3 calls that undefined)."""
    if last:
        rule += ";UNTIL=" + last.strftime("%Y%m%dT%H%M%S")
    all_ = rrulestr(rule, dtstart=start)
    between = lambda x: x.between(begin - D.timedelta(seconds=1), end, inc=False)
    if next(iter(all_), None) == start:
        return between(all_)
    out = []
    if "COUNT=" in rule:
        count = int(rule.split("COUNT=")[1].split(";")[0])
        if count > 1:
            out = between(rrulestr(rule.replace("COUNT=%d" % count, "COUNT=%d" % (count - 1)), dtstart=start))
    else:
        out = between(all_)
    return ([start] if begin <= start < end else []) + out


def rules(program, n, seed):
    r = random.Random(seed)
    cases = [a_rule(r) for _ in range(n)]
    lines = "".join("%d|%s|%d|%d|%s\n" % (wall(s), rule, wall(a), wall(b), wall(last) if last else "") for s, rule, a, b, last in cases)
    said = subprocess.run([program, "rules"], input=lines, capture_output=True, text=True, check=True).stdout.split("\n")
    signal.signal(signal.SIGALRM, too_long)
    same = other = left_out = times = 0
    for case, line in zip(cases, said):
        try:
            signal.setitimer(signal.ITIMER_REAL, 0.3)  # some rules never happen, and dateutil looks to the year 9999
            want = [wall(x) for x in theirs(*case)][:MOST]
        except (TooLong, ValueError, OverflowError, IndexError):  # it falls over some of them
            left_out += 1
            continue
        finally:
            signal.setitimer(signal.ITIMER_REAL, 0)
        times += len(want)
        got = None if line == "none" else [int(x) for x in line.split()]
        if got == want:
            same += 1
            continue
        other += 1
        print("start %s, %s, last %s, between %s and %s" % (case[0], case[1], case[4], case[2], case[3]))
        print("    here:   ", "no rule" if got is None else [shown(x) for x in got[:6]], len(got or []))
        print("    dateutil:", [shown(x) for x in want[:6]], len(want))
    print("%d rules with %d times are the same, %d differ, %d were left out" % (same, times, other, left_out))
    return other


# --- events ------------------------------------------------------------------------------------

ZONES = ["Europe/Berlin", "America/New_York", "Asia/Tokyo", "Australia/Sydney", "Africa/Cairo", "America/Sao_Paulo"]


def stamp(d, utc=False):
    return d.strftime("%Y%m%dT%H%M%S") + ("Z" if utc else "")


def usual_rule(r, start, whole):
    f = r.choice(["DAILY", "WEEKLY", "WEEKLY", "MONTHLY", "YEARLY"])
    p = ["FREQ=" + f]
    if r.random() < .4:
        p.append("INTERVAL=%d" % r.randint(1, 3))
    day = DAYS[(start.weekday() + 1) % 7]
    if f == "WEEKLY" and r.random() < .5:
        p.append("BYDAY=" + ",".join(sorted({day, r.choice(DAYS[1:6])})))
    if f == "MONTHLY" and r.random() < .5:
        p.append("BYDAY=%d%s" % ((start.day - 1) // 7 + 1, day))
    c = r.random()
    if c < .4:
        p.append("COUNT=%d" % r.randint(1, 30))
    elif c < .7:
        last = start + D.timedelta(days=r.randint(0, 500))
        p.append("UNTIL=" + (last.strftime("%Y%m%d") if whole else stamp(last, True)))
    return ";".join(p)


def a_calendar(r, i):
    kind, zone = r.choice(["zone", "zone", "zone", "utc", "day"]), r.choice(ZONES)
    start = D.datetime(2025, r.randint(1, 12), r.randint(1, 28), r.randint(0, 23), r.choice([0, 15, 30]))
    if kind == "day":
        start = start.replace(hour=0, minute=0)

    def at(name, d):
        if kind == "day":
            return f"{name};VALUE=DATE:{d:%Y%m%d}"
        return f"{name}:{stamp(d, True)}" if kind == "utc" else f"{name};TZID={zone}:{stamp(d)}"

    long = D.timedelta(days=r.randint(1, 4)) if kind == "day" else D.timedelta(minutes=r.choice([0, 15, 60, 90, 600, 1500]))
    rule = usual_rule(r, start, kind == "day") if r.random() < .8 else ""
    head = ["BEGIN:VEVENT", f"UID:u{i}", "DTSTAMP:20250101T000000Z"]
    event = head + [f"SUMMARY:main{i}", at("DTSTART", start)]
    if long:
        if r.random() < .7:
            event.append(at("DTEND", start + long))
        else:
            event.append("DURATION:P%dD" % long.days if kind == "day" else "DURATION:PT%dM" % (long.total_seconds() / 60))
    moved = []
    if rule:
        event.append("RRULE:" + rule)
        endless = ";".join(x for x in rule.split(";") if not x.startswith("UNTIL"))
        times = list(itertools.islice(rrulestr(endless, dtstart=start), 25))
        if len(times) > 2:
            r.shuffle(times)
            k = r.randint(0, 3)
            event += [at("EXDATE", d) for d in times[:k]]
            for j, d in enumerate(times[k:k + r.randint(0, 3)]):
                to = d + (D.timedelta(days=r.randint(-3, 3)) if kind == "day" else D.timedelta(hours=r.randint(-30, 30)))
                moved += head + [f"SUMMARY:one{i}.{j}", at("RECURRENCE-ID", d), at("DTSTART", to), at("DTEND", to + (long or D.timedelta(minutes=5))), "SEQUENCE:1", "END:VEVENT"]
            if r.random() < .2:
                event += [at("RDATE", start + D.timedelta(days=r.randint(1, 400))) for _ in range(2)]
    return "\r\n".join(["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:compare", *event, "END:VEVENT", *moved, "END:VCALENDAR", ""])


def seconds(d):
    if not isinstance(d, D.datetime):
        d = D.datetime(d.year, d.month, d.day)
    return int((d if d.tzinfo else d.replace(tzinfo=D.timezone.utc)).timestamp())


def events(program, n, seed):
    import icalendar, recurring_ical_events
    r = random.Random(seed)
    calendars = [a_calendar(r, i) for i in range(n)]
    begin = D.datetime(2025, 1, 1, tzinfo=D.timezone.utc) + D.timedelta(days=r.randint(0, 400))
    end = begin + D.timedelta(days=r.choice([31, 365, 365]))
    with tempfile.NamedTemporaryFile("w", suffix=".ics", newline="") as f:
        f.write("".join(calendars))
        f.flush()
        said = subprocess.run([program, "events", f.name, *(str(int(x.timestamp() * 1000)) for x in (begin, end))],
                              capture_output=True, text=True, check=True, env={**os.environ, "TZ": "UTC"}).stdout
    ours = []
    for line in said.splitlines():
        if line[0] == "#":
            ours.append([])
        else:
            ours[-1].append(line)
    assert len(ours) == n
    other = times = 0
    for text, got in zip(calendars, ours):
        want = []
        for e in recurring_ical_events.of(icalendar.Calendar.from_ical(text)).between(begin, end):
            s = e["DTSTART"].dt
            want.append(f"{seconds(s)} {seconds(e['DTEND'].dt if 'DTEND' in e else s)} {e['SUMMARY']}")
        times += len(want)
        if sorted(want) != sorted(got):
            other += 1
            print(text)
            for name, some in (("only here", set(got) - set(want)), ("only there", set(want) - set(got))):
                print("   ", name, sorted(f"{shown(int(x.split()[0]))} to {shown(int(x.split()[1]))} UTC {x.split()[2]}" for x in some)[:5])
    print("%d calendars with %d times are the same, %d differ" % (n - other, times, other))
    return other


if __name__ == "__main__":
    if len(sys.argv) < 3 or sys.argv[2] not in ("rules", "events"):
        sys.exit(__doc__)
    many = int(sys.argv[3]) if len(sys.argv) > 3 else 500
    seed = int(sys.argv[4]) if len(sys.argv) > 4 else 1
    sys.exit(1 if {"rules": rules, "events": events}[sys.argv[2]](sys.argv[1], many, seed) else 0)
