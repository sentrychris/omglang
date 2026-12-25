#!/bin/bash
# The time from the network (tools/timed): which servers it believes, how right
# the clock is then and how often it asks, in a network that is made up; then the
# program itself with time servers on this computer, some of which are wrong. It
# is told to leave this computer's clock alone. On OMG OS it sets the clock:
# tests/os-net.sh and tests/os-system.sh.
#
# Linux only, like OMG OS programs.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

TD="$TMPDIR_TEST/timed"
TD_PIDS=""

section "The time from the network (tools/timed)"

if [ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ]; then
    echo "  - skipped (Linux only)"
    end_suite
fi

mkdir -p "$TD"
assert_eq "omg --check finds nothing wrong" "" "$("$OMG_NATIVE" --check tools/timed/timed.omg 2>&1)"
for part in tools/timed/timed tests/timed/logic tests/timed/server; do
    assert_contains "$part.omg builds" "built" "$("$OMG_NATIVE" --build "$part.omg" "$TD/$(basename "$part")" 2>&1)"
done

# Each line is a check of its own.
while IFS= read -r line; do
    case "$line" in
        *FAILED*|*Error*|*Traceback*) fail "made up: ${line%%: FAILED*}" "$line" ;;
        *) pass "made up: $line" ;;
    esac
done < <("$TD/logic" 2>&1; echo "it got to the end, exit code $?")
assert_eq "which servers the settings lead to" "$(cat tests/timed/settings.expected)" \
    "$("$OMG_NATIVE" tests/timed/settings.omg "$TD/settings" 2>&1)"

# td_server <name> <args...>: start a time server, and set $name to its address.
td_server() {
    local name="$1" tries=0
    shift
    timeout 600 "$TD/server" "$@" > "$TD/$name.out" 2>&1 &
    TD_PIDS="$TD_PIDS $!"
    until grep -q '^port ' "$TD/$name.out" || [ $tries -ge 100 ]; do
        sleep 0.05
        tries=$((tries + 1))
    done
    printf -v "$name" '127.0.0.1:%s' "$(sed -n 's/^port //p' "$TD/$name.out")"
}
td_server right1 0
td_server right2 0 liar
td_server wrong 5000
td_server unsure 0 unsure
td_server silent 0 nothing

# Offsets are rounded to 50 ms, because this computer has other things to do.
td_table() {
    sed -E -e "s/$right1/RIGHT1/g;s/$right2/RIGHT2/g;s/$wrong/WRONG/g;s/$unsure/UNSURE/g;s/$silent/SILENT/g" \
        -e 's/[+-][0-9]\.[0-9]+ ms|[+-][1-4][0-9]\.[0-9]+ ms/~0/' -e 's/-(4\.9|5\.0) s/-5/' \
        -e 's/ [0-9.]+ ms/ WAY/;s/ +/ /g'
}
assert_eq "timed ask says how far off the clock is, by each server" "server address off by way
RIGHT1 RIGHT1 ~0 WAY
RIGHT2 RIGHT2 ~0 WAY
WRONG WRONG -5 WAY
UNSURE UNSURE - - it does not know the time itself
SILENT SILENT - - no answer" "$("$TD/timed" ask "$right1" "$right2" "$wrong" "$unsure" "$silent" 2>&1 | td_table)"

R="$TD/root"
mkdir -p "$R/etc"
"$TD/timed" --root "$R" use "$right1" "$right2" "$wrong"
"$TD/timed" --root "$R" --look > "$TD/serve.out" 2>&1 &
td_timed=$!
TD_PIDS="$TD_PIDS $td_timed"
tries=0
until "$TD/timed" --root "$R" status 2>/dev/null | grep -q "clock is right" || [ $tries -ge 300 ]; do
    sleep 0.1
    tries=$((tries + 1))
done
assert_eq "the service goes by the two that agree" "server address off by way
RIGHT1 RIGHT1 ~0 WAY
RIGHT2 RIGHT2 ~0 WAY
WRONG WRONG -5 WAY not used" "$("$TD/timed" --root "$R" status | sed 1,2d | td_table)"
assert_eq "and says so once" "the clock is right, says RIGHT1 (RIGHT1), RIGHT2 (RIGHT2)" "$(td_table < "$TD/serve.out")"

# Other settings, while it runs.
"$TD/timed" --root "$R" use "$right2"
tries=0
until ! "$TD/timed" --root "$R" status | grep -q "$right1" || [ $tries -ge 300 ]; do
    sleep 0.1
    tries=$((tries + 1))
done
assert_eq "other servers from now on" "0" "$("$TD/timed" --root "$R" status | grep -c "$right1")"
kill "$td_timed"
wait "$td_timed"
assert_eq "it ends when it is told to" "0" "$?"
assert_contains "and has kept the time for the next start" "time = 1" "$(cat "$R/var/lib/timed/state.toml" 2>&1)"
assert_eq "every question was one as RFC 5905 has them" "asked 48 35" \
    "$(cat "$TD"/{right1,right2,wrong,unsure,silent}.out | grep -v '^port' | sort -u)"
kill $TD_PIDS 2>/dev/null
