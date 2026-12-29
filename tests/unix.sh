#!/bin/bash
# The commands of OMG OS (tools/unix): ls, cp, grep and so on.
#
# Each file tests/unix/NAME.sh is a script that uses them, and NAME.expected
# is what it printed with the commands of a GNU system (coreutils 9.4, grep
# 3.11). It runs here with ours, in a directory of its own. What goes to
# stderr is not compared: the words are different on purpose. firewall and net
# are our own, and ip reads files; what they have to say was written by hand.
#
#   tests/unix.sh --system NAME...
#
# runs scripts with the commands of this machine instead and writes what
# they say to NAME.expected. Look at the difference before you keep it. For
# programs that this machine does not have, UNIX_SYSTEM=DIRECTORY names a
# place where they are (extras.sh says which ones it wants).
#
# A script removes and moves only what it made itself, by names inside its
# directory. That rm refuses / and the like is tested without rm: stay.omg
# asks the proc that decides it.
#
# The bytes that expected files hold for the text commands were also compared
# by hundreds of random calls: tests/unix/compare.py, by hand.
#
# Linux only, like OMG OS programs.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$REPO_ROOT"

# ux_run <name> <PATH>: run a script, print what it says
ux_run() {
    local at="$UX/at/$1"
    mkdir -p "$at"
    (cd "$at" && env -i PATH="$2" HOME="$at" TZ=UTC LC_ALL=C.UTF-8 /bin/bash --norc "$REPO_ROOT/tests/unix/$1.sh" 2>"$UX/$1.err")
}

# Dates for when.omg: ones that anybody types, the hours that the clocks of
# a zone skip or show twice, and what is none.
UX_DATES=(
    2001-02-03 "2001-02-03 04:05" 2001-02-03T04:05:06 "2001-02-03 04:05:06.789" "2001-02-03 04:05Z" "2001-02-03 04:05 +0100"
    "2001-02-03 04:05:06-05:30" 1970-01-01 1969-12-31T23:59:59 @0 @981173106 @981173106.5 @-86400 2000-02-29 2038-01-19T03:14:08
    "2026-07-01 12:00" "2026-03-29 01:59:59" "2026-03-29 03:00" "2026-10-25 01:30" "2026-10-25 03:00" "2026-11-01 00:30"
    "2026-11-01 03:00" "2026-04-05 03:00" "2026-10-04 03:00" 2001-02-29 2001-13-01 "2001-02-03 24:00" "2001-02-03 04:60" 2001-02 hello "2001-02-03 hello"
)

if [ "${1:-}" = "--system" ]; then
    shift
    UX=$(mktemp -d)
    if [ "$*" = when ]; then
        for zone in UTC Europe/Berlin America/New_York Asia/Kolkata Australia/Lord_Howe; do
            for text in "${UX_DATES[@]}"; do
                echo "$zone $text: $(TZ="$zone" date -d "$text" +%s%3N 2>/dev/null || echo no)" | sed 's/: 0*\([0-9]\)/: \1/'
            done
        done > tests/unix/when.expected
        exit 0
    fi
    mkdir -p "$UX/ours"
    for name in webserver nameserver; do
        "${OMG_NATIVE:-bin/omg}" --build "tests/unix/$name.omg" "$UX/ours/$name" > /dev/null
    done
    for name in "$@"; do
        ux_run "$name" "$UX/ours:${UNIX_SYSTEM:+$UNIX_SYSTEM:}/usr/bin:/bin" > "tests/unix/$name.expected"
    done
    exit 0
fi

require_native_toolchain
UX="$TMPDIR_TEST/unix"

section "The commands of OMG OS (tools/unix)"

if [ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ]; then
    echo "  - skipped (Linux only)"
    end_suite
fi

mkdir -p "$UX/bin" "$UX/at/stay"
# ux_build <source>: check a command and build it, print only what is wrong
ux_build() {
    local name said
    name=$(basename "$1" .omg)
    said=$("$OMG_NATIVE" --check "$1" 2>&1; "$OMG_NATIVE" --build "$1" "$UX/bin/$name" 2>&1 >/dev/null)
    [ -z "$said" ] || echo "$name: $said"
}
export -f ux_build
export OMG_NATIVE UX
# the last ones are the servers that curl, wget and host talk to
ux_wrong=$(printf '%s\n' tools/unix/*.omg tests/unix/webserver.omg tests/unix/nameserver.omg | xargs -P 4 -I{} bash -c 'ux_build {}')
# some commands start others through a shell
ux_wrong="$ux_wrong$("$OMG_NATIVE" --build tools/shell/shell.omg "$UX/bin/sh" 2>&1 >/dev/null)"
assert_eq "all of them compile, and omg --check finds nothing wrong" "" "$ux_wrong"

assert_eq "rm refuses to remove everything, or the place where you are" "asked" \
    "$(cd "$UX/at/stay" && "$OMG_NATIVE" "$REPO_ROOT/tests/unix/stay.omg" 2>&1)"

"$OMG_NATIVE" tests/unix/when.omg "${UX_DATES[@]}" > "$UX/when.out" 2>&1
assert_eq "dates, in five time zones, as date -d reads them" "" "$(diff tests/unix/when.expected "$UX/when.out" | head -n 20)"

assert_eq "firewall reads a line as the kernel does" "asked" "$("$OMG_NATIVE" tests/unix/rules.omg 2>&1)"
assert_eq "net reads /etc/network as the kernel does" "asked" "$("$OMG_NATIVE" tests/unix/settings.omg 2>&1)"

# Whether a program may ask with the messages of ping is up to the system.
read -r ux_first ux_last < /proc/sys/net/ipv4/ping_group_range
ux_group=$(id -g)
for script in tests/unix/*.sh; do
    name=$(basename "$script" .sh)
    if [ "$name" = ping ] && { [ "$ux_group" -lt "$ux_first" ] || [ "$ux_group" -gt "$ux_last" ]; }; then
        echo "  - ping: skipped, this Linux does not let group $ux_group use it (ping_group_range)"
        continue
    fi
    # only ours: a command that is missing must not be the system's
    ux_run "$name" "$UX/bin" > "$UX/$name.out"
    if cmp -s "$UX/$name.out" "tests/unix/$name.expected"; then
        pass "$name"
    else
        fail "$name" "$(diff "tests/unix/$name.expected" "$UX/$name.out" | head -n 20)"
    fi
done

# The words on stderr are not compared, but none of them may be about the
# program, as when `date -r nothing` said "value has no attribute 'mtime'".
ux_inside="has no (field|length)|Key .* not found|must be [A-Z][a-z]+[^:]*, not|cannot make an? |have no order|an? [A-Z][a-z]+ is not a (number|proc)|an? [A-Z][a-z]+ is indexed with|cannot be indexed|out of range for|takes [0-9]+ argument|unsupported|Undefined"
assert_eq "what they complain about is never a mistake of their own" "" "$(grep -aE "$ux_inside" "$UX"/*.err | head -n 20)"

# GNU's cp cannot do this one, so there is nothing to compare it with.
ux_deep() {
    local long=a_folder_with_quite_a_long_name_so_that_not_many_are_needed part path i
    for part in 1 2 3; do
        path=$part
        for i in {1..40}; do path=$path/$long$i; done
        mkdir -p "$path"
        echo "$part" > "$path/file"
    done
    (cd "2${path:1}" && mv "$PWD0/3" .)
    (cd "1${path:1}" && mv "$PWD0/2" .)
    "$UX/bin/cp" -r 1 copy && "$UX/bin/find" copy | wc -l && "$UX/bin/rm" -r 1 copy && ls
}
mkdir -p "$UX/at/deeper"
assert_eq "cp -r copies folders deeper than a path can be long" "126" \
    "$(cd "$UX/at/deeper" && PWD0=$PWD && ux_deep 2>&1)"

"$OMG_NATIVE" --build tests/unix/swap.omg "$UX/swap" > /dev/null 2>&1
assert_eq "somebody swaps a folder for a link while rm, find, chmod and cp work" "everything as wanted" \
    "$("$UX/swap" "$UX/bin" "$UX/at/swap" 2>&1)"

# less, more, top and watch take the whole screen: screens.omg types at them
# on a terminal of its own and reads what is on it.
"$OMG_NATIVE" --build tests/unix/screens.omg "$UX/screens" > /dev/null 2>&1
assert_eq "less, more, top, watch, cal and nohup on a terminal" "everything as wanted" "$("$UX/screens" "$UX" 2>&1)"
