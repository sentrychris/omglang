#!/bin/bash
# The first program of OMG OS (tools/init), here with a directory of its
# own instead of a machine: which services it starts, in which order, what
# it does when they crash or do not stop, the `service` command, the logs,
# and requests that make no sense.
#
# Linux only, like OMG OS programs.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

IT="$TMPDIR_TEST/init"
IT_PID=""

# it_start <root>: start init, and wait until it answers.
it_start() {
    "$IT/init" --root "$1" > "$1.out" 2>&1 &
    IT_PID=$!
    it_until "$1" 'service' .
}

# it_service <root> <words...>
it_service() {
    "$IT/service" --root "$1" "${@:2}" 2>&1
}

# it_until <root> <what> <pattern>: wait until `service` says it.
it_until() {
    local tries=0
    until it_service "$1" | grep "^$2 " | grep -q "$3" || [ $tries -ge 200 ]; do
        sleep 0.05
        tries=$((tries + 1))
    done
}

# it_state <root> <service> [column]: how it is, its process (4), ...
it_state() {
    it_service "$1" | awk -v s="$2" -v c="${3:-2}" '$1 == s { print $c }'
}

# it_said <root>: what init said, without what differs every time.
it_said() {
    sed -E -e 's/^[-0-9]+ [:0-9]+ //' -e 's/, process [0-9]+$//' -e 's/ after [0-9]+ ms$//' \
        -e 's/^[^:]*\/([a-z]+)\.toml: .*/\1: broken/' -e 's/: it waits for .*/: broken/' "$1/var/log/init.log" |
        grep -v ' services$'
}

section "The first program (tools/init)"

if ! omg_linux; then
    echo "  - skipped (Linux only)"
    end_suite
fi

mkdir -p "$IT"
assert_eq "omg --check finds nothing wrong" "" "$("$OMG_NATIVE" --check tools/init/init.omg 2>&1; "$OMG_NATIVE" --check tools/init/service.omg 2>&1)"
for part in tools/init/init tools/init/service tests/init/garbage; do
    "$OMG_NATIVE" --build $part.omg "$IT/$(basename $part)" > "$IT/build.log" 2>&1 || fail "$part builds" "$(cat "$IT/build.log")"
done

# --- order, files of the system and of the machine

R="$IT/order"
mkdir -p "$R/usr/lib" "$R/etc" "$R/tmp/old/older" "$R/run" "$IT/mine"
cp -r tests/init/system "$R/usr/lib/services"
cp -r tests/init/machine "$R/etc/services"
sed -i "s|ROOT|$R|" "$R"/usr/lib/services/*.toml
echo keep > "$IT/mine/file"
echo old | tee "$R/tmp/old/older/file" > "$R/run/desktop"
ln -s "$IT/mine" "$R/tmp/link"
it_start "$R"
it_until "$R" shell running
assert_eq "what the last run left behind is gone, but not what a link leads to" "keep" \
    "$(cat "$IT/mine/file"; find "$R/tmp" -type f -o -type l)"
assert_eq "the machine's file wins over the system's, key by key" "a red desktop, large" \
    "$(it_service "$R" log desktop | cut -c21-)"
assert_eq "the directories of its own that a service names are there" "drwxr-x--- drwxr-x---" \
    "$(ls -ld "$R/run/clock" "$R/var/lib/clock/deep" | cut -c1-10 | tr '\n' ' ' | sed 's/ $//')"
assert_eq "a service waits until the one before it is ready" "there is a desktop" \
    "$(it_service "$R" log shell | cut -c21-)"
assert_contains "a mistake in a file is explained" "typo.toml: there is no 'afetr' in a service" "$(it_service "$R")"
it_service "$R" poweroff
wait "$IT_PID"
assert_eq "it ends without an error" 0 $?
assert_eq "started in order, stopped in the opposite one" "$(cat tests/init/order.expected)" "$(it_said "$R")"

# --- crashes, the command, reading files again

R="$IT/change"
mkdir -p "$R/etc/services"
echo 'run = ["/bin/sh", "-c", "echo oh no >&2; exit 7"]' > "$R/etc/services/crash.toml"
printf '%s\n' '# do not lose this' 'run = ["sleep", "60"]' > "$R/etc/services/calm.toml"
printf '%s\n' "run = [\"/bin/sh\", \"-c\", \"trap '' TERM; while :; do sleep 0.05; done\"]" 'stop_ms = 200' > "$R/etc/services/stubborn.toml"
printf '%s\n' 'run = ["/bin/true"]' 'keeps = "/etc"' > "$R/etc/services/greedy.toml"
printf '%s\n' 'run = ["/bin/nothing"]' 'restart = "never"' > "$R/etc/services/missing.toml"
it_start "$R"
tries=0
until [ "$(grep -c 'crash: started' "$R.out")" -ge 4 ] || [ $tries -ge 200 ]; do
    sleep 0.05
    tries=$((tries + 1))
done
assert_eq "after a crash it waits, longer each time" "200 400 800" \
    "$(sed -n 's/.*crash: ended with exit code 7, next try in \([0-9]*\) ms/\1/p' "$R.out" | head -3 | tr '\n' ' ' | sed 's/ $//')"
assert_eq "a program that is not there has failed" failed "$(it_state "$R" missing)"
assert_contains "a service gets no directory that is another one's" "greedy.toml: keeps is a directory below /var/lib" "$(it_service "$R")"
before="$(it_state "$R" calm 5)"
it_service "$R" restart calm > "$IT/said"
assert_eq "restart gives a service a new process" "calm: running yes" \
    "$(cat "$IT/said") $([ "$before" != "$(it_state "$R" calm 5)" ] && echo yes)"
assert_eq "one that does not want to stop is ended" "stubborn: stopped" "$(it_service "$R" stop stubborn)"
it_service "$R" off calm > /dev/null
it_service "$R" off crash > /dev/null
assert_eq "off lasts, and leaves the rest of the file alone" "off enabled = false|# do not lose this|run = [\"sleep\", \"60\"]|" \
    "$(it_state "$R" calm) $(tr '\n' '|' < "$R/etc/services/calm.toml")"
assert_eq "and on brings it back" "calm: running" "$(it_service "$R" on calm)"
echo 'run = ["sleep", "61"]' > "$R/etc/services/new.toml"
# Everybody can let a program go earlier than others.
printf '%s\n' 'run = ["/bin/sh", "-c", "sleep 0.2; cat /proc/self/oom_score_adj; exec sleep 60"]' 'memory_rank = 321' > "$R/etc/services/first.toml"
rm "$R/etc/services/stubborn.toml" "$R/etc/services/calm.toml"
assert_eq "new files are read" "changed: first, new, calm, stubborn" "$(it_service "$R" reload)"
it_until "$R" new running
tries=0
while [ -n "$(it_state "$R" calm)" ] && [ $tries -lt 100 ]; do
    sleep 0.05
    tries=$((tries + 1))
done
assert_eq "and what they say is done: one more runs, two are gone" "running,,." "$(it_state "$R" new),$(it_state "$R" stubborn),$(it_state "$R" calm)."
tries=0
until [ -s "$R/var/log/first.log" ] || [ $tries -ge 100 ]; do
    sleep 0.05
    tries=$((tries + 1))
done
assert_eq "a service says how late it has to end when memory is used up" "321" "$(cut -c21- "$R/var/log/first.log")"
assert_contains "a service that nobody knows" "there is no service 'nobody'" "$(it_service "$R" start nobody)"

# --- nonsense

assert_eq "one that sends without an end is cut off" "it does not read for ever" "$("$IT/garbage" "$R/run/init" 7)"
assert_eq "and all the others still run" "running" "$(it_state "$R" new)"
kill -TERM "$IT_PID"
wait "$IT_PID"
assert_eq "it stops everything when it is told to end" "0 0" "$? $(pgrep -fc "^sleep 61$")"

# --- too much to write down

R="$IT/flood"
mkdir -p "$R/etc/services"
printf '%s\n' 'run = ["/bin/sh", "-c", "yes some words that nobody needs | head -c 20000000; echo the end; exec sleep 60"]' > "$R/etc/services/loud.toml"
printf '%s\n' 'run = ["/bin/sh", "-c", "printf \"no end of line\"; exec sleep 60"]' > "$R/etc/services/quiet.toml"
it_start "$R"
sleep 1
kill -TERM "$IT_PID"
wait "$IT_PID"
size=$(cat "$R/var/log/loud.log" "$R/var/log/loud.log.1" | wc -c)
assert_eq "20 MB of output do not fill the disk" yes "$([ "$size" -gt 100000 ] && [ "$size" -lt 600000 ] && echo yes || echo "$size bytes")"
assert_eq "a last line without an end is kept" "no end of line" "$(cut -c21- "$R/var/log/quiet.log")"

# --- the kernel's log

R="$IT/kernel"
mkdir -p "$R/dev" "$R/proc"
echo "5000.25 4000.00" > "$R/proc/uptime"
printf '%s\n' '6,0,1000000,-;the first; with a semicolon' ' SUBSYSTEM=disk' '4,1,2000000,-;hot' '3,2,3000000,-;no disk' 'garbage' ';;' '30,5,x,-;odd' > "$R/dev/kmsg"
it_start "$R"
kill -TERM "$IT_PID"
wait "$IT_PID"
assert_eq "the kernel's log is kept" "the first; with a semicolon
warning: hot
error: no disk
;
odd" "$(cut -c21- "$R/var/log/kernel.log")"
assert_eq "its times are when things happened" "1 1 " "$(
    last=""
    while read -r day time _; do
        now=$(date -u -d "$day $time" +%s)
        [ -z "$last" ] || printf '%s ' $((now - last))
        last=$now
    done < <(head -n 3 "$R/var/log/kernel.log"))"
