#!/bin/bash
# Things that are done at set times (tools/cron, and the commands crontab,
# at, atq, atrm and batch).
#
#   times     when things begin: tests/cron/times.txt
#   theirs    how root reads a file of a user: tools/lib/theirs.omg
#   service   a service of our own, whose clock is moved: tests/cron/service.sh
#
# Everything runs as whoever runs the tests, below a directory of its own.
# That tasks run as their user is tested on OMG OS (tests/os-system.sh).
# Linux only.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

CR="$TMPDIR_TEST/cron"

section "Things at set times (tools/cron)"

if [ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ]; then
    echo "  - skipped (Linux only)"
    end_suite
fi

mkdir -p "$CR/bin"

for part in tools/cron/crond tools/unix/crontab tools/unix/at tools/unix/atq tools/unix/atrm tools/unix/batch; do
    assert_eq "omg --check finds nothing wrong in $part" "" "$("$OMG_NATIVE" --check "$part.omg" 2>&1)"
done

# cr_build <name> <source>
cr_build() {
    "$OMG_NATIVE" --build "$2" "$CR/bin/$1" > "$CR/$1.log" 2>&1 || cat "$CR/$1.log"
}
assert_eq "all programs build" "" "$(
    cr_build times tests/cron/times.omg &
    cr_build theirs tests/cron/theirs.omg &
    cr_build knock tests/cron/knock.omg &
    cr_build crond tools/cron/crond.omg &
    for one in crontab at atq atrm batch; do cr_build $one tools/unix/$one.omg; done
    wait)"

assert_eq "when things begin" "$(cat tests/cron/times.expected)" "$("$CR/bin/times" < tests/cron/times.txt 2>&1)"

mkdir "$CR/files"
mkfifo "$CR/files/fifo"
ln -s /dev/zero "$CR/files/zero"
assert_eq "files of users cannot hold up a service" 'plain: "zone = 1"
empty: ""
-n: "a name with a minus"
nothing: ""
long: ""
zero: ""
.: ""
fifo: "", after a second
a zone Europe/Berlin: "Europe/Berlin", 0 faults
a zone that is a pipe: "", 1 faults
a zone that is a pipe: "", 1 faults
a zone that is a pipe: "", 1 faults
a zone /dev/zero: "", 1 faults
0 left behind
[1000, 1000, 1001, 0, 1001, 0]' "$(timeout 60 "$CR/bin/theirs" "$CR/files" 2>&1)"

mkdir "$CR/service"
env -i PATH="$PATH" LC_ALL=C bash tests/cron/service.sh "$CR/bin" "$CR/service" > "$CR/service.out" 2>&1 < /dev/null
assert_eq "what the service does while the clock is moved" "" "$(diff tests/cron/service.expected "$CR/service.out")"
assert_eq "it had nothing to complain about" "" "$(grep -i -e error -e "omg\"" "$CR/service/crond.log")"

end_suite
