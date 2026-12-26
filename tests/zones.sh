#!/bin/bash
# Where the machine is: std/time and time_zone() with what TZ and the files of
# the system say. What does not depend on them is in
# tests/conformance/stdlib_time.omg.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

ZONES_W="$TMPDIR_TEST/zones"
mkdir -p "$ZONES_W/files"

section "The time zone of the machine"

"$OMG_NATIVE" --build tests/zones/clock.omg "$ZONES_W/clock" >/dev/null
# zones_run <zone> <program> [arguments]: with that zone in TZ.
zones_run() {
    local zone="$1" program="$2"
    shift 2
    if [ -z "$OMG_WINDOWS" ]; then
        TZ="$zone" "$program" "$@"
    else
        [ -f "$program.exe" ] && program="$program.exe"
        MSYS2_ENV_CONV_EXCL=OMG_ZONE OMG_ZONE="$zone" "$ZONES_W/with" "$program" "$@"
    fi
}
[ -z "$OMG_WINDOWS" ] || "$OMG_NATIVE" --build tests/zones/with.omg "$ZONES_W/with" >/dev/null
# The 26th of December 2026 and the 1st of July 2027.
zones_at() { zones_run "$1" "$ZONES_W/clock" 1798281000 1814400000 2>&1 | tr -d '\r'; }

utc="2026-12-26 10:30:00 +0000 UTC
2027-07-01 00:00:00 +0000 UTC"
berlin="2026-12-26 11:30:00 +0100 CET
2027-07-01 02:00:00 +0200 CEST"

assert_eq "TZ names a place" "$berlin" "$(zones_at Europe/Berlin)"
assert_eq "or has a rule" "$berlin" "$(zones_at CET-1CEST,M3.5.0,M10.5.0/3)"
assert_eq "one without a summer" "2026-12-26 20:00:00 +0930 ACST
2027-07-01 09:30:00 +0930 ACST" "$(zones_at ACST-9:30)"
assert_eq "a name that nobody knows is UTC" "$utc" "$(zones_at Mars/Base)"
assert_eq "interpreted" "$berlin" \
    "$(zones_run Europe/Berlin "$OMG_NATIVE" --vm tests/zones/clock.omg 1798281000 1814400000 | tr -d '\r')"
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js tests/zones/clock.omg "$ZONES_W/clock.js" >/dev/null
    assert_eq "in JavaScript" "$berlin" "$(zones_run Europe/Berlin "$(command -v node)" "$ZONES_W/clock.js" 1798281000 1814400000 | tr -d '\r')"
fi

# Without TZ it is what the system says.
echo 'emit time_zone()' > "$ZONES_W/zone.omg"
zone=$(env -u TZ "$OMG_NATIVE" "$ZONES_W/zone.omg" | tr -d '\r')
if [ -n "$OMG_WINDOWS" ]; then
    assert_eq "Windows gives a rule: $zone" "ok" \
        "$(printf '%s\n' "$zone" | grep -Eq '^(UTC0|(<[+-][0-9]{2,4}>-?[0-9]+(:[0-9]{2})?){1,2}(,M[0-9.]+(/[0-9:]+)?){0,2})$' && echo ok)"
    assert_eq "and that is a zone" "$(zones_run "$zone" "$ZONES_W/clock" 1798281000 | tr -d '\r')" \
        "$(env -u TZ "$ZONES_W/clock" 1798281000 | tr -d '\r')"
else
    assert_eq "the system has a file" ":/etc/localtime" "$zone"
    # A colon, and the path of a file.
    assert_eq "TZ is empty" "$utc" "$(zones_at "")"
    assert_eq "a colon in front" "$berlin" "$(zones_at :Europe/Berlin)"
    count=$("$OMG_NATIVE" tests/zones/files.omg "$ZONES_W/files")
    assert_eq "a file with times in 32 bits" "1969-12-20 11:06:47 +0053 LMT
1969-12-20 11:13:20 +0100 ONE
1970-01-12 14:46:39 +0100 ONE
1970-01-12 11:46:40 -0200 TWO
2026-12-26 08:30:00 -0200 TWO" \
        "$(TZ=":$ZONES_W/files/one" "$ZONES_W/clock" -1000001 -1000000 999999 1000000 1798281000)"
    assert_eq "one with 64 bits, and a rule for the time behind it" "1811-07-23 16:00:07 +0053 LMT
1811-07-23 16:06:40 +0100 ONE
1970-01-01 00:59:59 +0100 ONE
1969-12-31 22:00:00 -0200 TWO
2026-12-26 11:30:00 +0100 ODD
2027-01-31 23:59:59 +0100 ODD
2027-02-01 01:00:00 +0200 EVEN
2027-02-28 23:59:59 +0200 EVEN
2027-02-28 23:00:00 +0100 ODD" \
        "$(TZ="$ZONES_W/files/two" "$ZONES_W/clock" -5000000001 -5000000000 -1 0 1798281000 1801436399 1801436400 1803851999 1803852000)"
    # Damaged ones: each has to give a time, right or wrong.
    bad=""
    for ((i = 0; i < count; i += 1)); do
        for what in piece changed; do
            said=$(TZ=":$ZONES_W/files/$what-$i" "$ZONES_W/clock" 0 1798281000 2>&1) && [ "$(printf '%s\n' "$said" | wc -l)" -eq 2 ] \
                || bad="$bad $what-$i"
        done
    done
    assert_eq "$count files that end too early, and $count with a wrong byte" "" "$bad"
    # And what this computer has, held against GNU's `date`. Ubuntu 26.04 calls that
    # `gnudate`; its `date` is another program (uutils).
    date=$(command -v gnudate || echo date)
    if "$date" --version 2>/dev/null | grep -q GNU && [ -f /usr/share/zoneinfo/Europe/Berlin ]; then
        assert_eq "date says the same here" "$(for t in 0 1798281000 1814400000; do env -u TZ "$date" -d "@$t" '+%F %T %z %Z'; done)" \
            "$(env -u TZ "$ZONES_W/clock" 0 1798281000 1814400000)"
        bad=""
        for z in Europe/London Europe/Moscow Europe/Dublin America/Sao_Paulo America/St_Johns America/Caracas Asia/Tehran \
            Asia/Kathmandu Asia/Pyongyang Africa/Casablanca Africa/Monrovia Australia/Lord_Howe Pacific/Apia Pacific/Chatham; do
            times="-3000000000 -1000000000 -300000000 0 200000000 800000000 1325239200 1400000000 1500000000 1700000000 1720000000 3000000000 3015000000"
            # shellcheck disable=SC2086
            [ "$(for t in $times; do TZ=$z "$date" -d "@$t" '+%F %T %z %Z'; done)" = "$(TZ=$z "$ZONES_W/clock" $times)" ] || bad="$bad $z"
        done
        assert_eq "and in 14 zones with a past" "" "$bad"
    fi
fi

