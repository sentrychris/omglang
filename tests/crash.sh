#!/bin/bash
# What is kept of a crash: tools/crash. A directory stands in for the computer. That the
# kernel leaves these files is tested in tests/os-boot.sh, part panic.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

CR_W="$TMPDIR_TEST/crash"
CR_LEFT="$CR_W/sys/fs/pstore"
CR_KEPT="$CR_W/var/log/crash"
mkdir -p "$CR_LEFT" "$CR_W/var/log" "$CR_W/proc/sys/kernel" "$CR_W/etc"
export TZ=UTC

section "Reports of crashes (tools/crash)"

if build_for_test tools/crash/crash.omg "$CR_W/omg-crash" > "$CR_W/build.log" 2>&1; then
    pass "omg-crash builds"
else
    fail "omg-crash builds" "$(tail -n 5 "$CR_W/build.log")"
fi
cr() { "$CR_W/omg-crash" --root "$CR_W" "$@" 2>&1 | tr -d '\r'; }

# cr_left NAME TIME: the kernel has left this file, with what is on standard input.
cr_left() {
    cat > "$CR_LEFT/$1"
    TZ=UTC touch -t "$2" "$CR_LEFT/$1"
}

echo 0 > "$CR_W/proc/sys/kernel/panic"
assert_eq "nothing has crashed yet" "nothing has crashed" "$(cr --service; cr)"
assert_eq "after a fault of the kernel the computer starts again in half a minute" "30" "$(tr -d '\r' < "$CR_W/proc/sys/kernel/panic")"

cr_left dmesg-ramoops-0 202612261103.12 <<'EOT'
Panic#1 Part1
<6>[    0.000000] [OMG-OS] Kernel starting
<4>[    7.250000] a line of a program: <3> is no level in here
<0>[    9.004000] [PANIC] page fault: read from 0x0 in task sys/netd (pid 7) at rip 0xFFFFFF8000012345
<0>[    9.005000] [PANIC]  called from 0xFFFFFF8000012300 daemon_net+0x20
EOT
assert_eq "the service makes a report of what the kernel has left" \
    "/var/log/crash/2026-12-26-110312-kernel.txt: the kernel stopped with a fault at 2026-12-26 11:03" "$(cr --service)"
assert_eq "and only then takes it away" "" "$(ls "$CR_LEFT")"
assert_eq "the report says why, and what came before" "The kernel stopped with a fault, and the computer with it.

When:   2026-12-26 11:03
Why:    page fault: read from 0x0 in task sys/netd (pid 7) at rip 0xFFFFFF8000012345

The last that the kernel said:

[    0.000000] [OMG-OS] Kernel starting
[    7.250000] a line of a program: <3> is no level in here
[    9.004000] [PANIC] page fault: read from 0x0 in task sys/netd (pid 7) at rip 0xFFFFFF8000012345
[    9.005000] [PANIC]  called from 0xFFFFFF8000012300 daemon_net+0x20" "$(cr show)"

echo "<6>[    3.000000] [NET] address 10.0.2.15" | cr_left console-ramoops-0 202612271200.00
assert_eq "one of a computer that hung" \
    "/var/log/crash/2026-12-27-120000-hang.txt: the computer came to no proper end at 2026-12-27 12:00" "$(cr --service)"
assert_eq "the latest is the first in the list" "1  2026-12-27 12:00  the computer came to no proper end
2  2026-12-26 11:03  the kernel stopped with a fault: page fault: read from 0x0 in task sys/netd (pid 7) at rip 0xFFFFFF8000012345" "$(cr)"
assert_eq "each can be shown" "The kernel stopped with a fault, and the computer with it." "$(cr show 2 | head -n 1)"
assert_eq "and one that is not there cannot" "omg-crash: there is no report 3 omg-crash: there is no report x" \
    "$(cr show 3) $(cr remove x)"
cr remove 1
assert_eq "one can be removed" "1  2026-12-26 11:03  the kernel stopped with a fault" "$(cr | cut -c1-52)"

# The power goes after the report was written, and before the kernel's file is gone.
cr_left dmesg-ramoops-0 202612261103.12 <<< "<0>[    9.004000] [PANIC] the same"
cr --service > /dev/null
assert_eq "one crash has one report, also when the service was interrupted" "1" "$(cr | wc -l | tr -d ' ')"

head -c 3000 /dev/urandom | cr_left console-ramoops-0 202612281200.00
assert_contains "whatever is in there, there is a report" "2026-12-28-120000-hang.txt: the computer" "$(cr --service)"

printf 'keep = 3\nrestart = 0\n' > "$CR_W/etc/crash.toml"
for cr_i in 1 2 3 4 5; do
    echo "<6>[    3.000000] number $cr_i" | cr_left console-ramoops-0 20270101120$cr_i.00
    cr --service > /dev/null
done
assert_eq "no more are kept than the settings say" "2027-01-01-120300-hang.txt 2027-01-01-120400-hang.txt 2027-01-01-120500-hang.txt" \
    "$(ls "$CR_KEPT" | tr '\n' ' ' | sed 's/ $//')"
assert_eq "which can also have the computer stand still after a fault" "0" "$(tr -d '\r' < "$CR_W/proc/sys/kernel/panic")"
printf 'keep = 0\nrestart = "soon"\n' > "$CR_W/etc/crash.toml"
assert_eq "wrong settings are named, and it goes on without them" \
    "/etc/crash.toml: keep has to be a number from 1 to 1000
/etc/crash.toml: restart has to be a number from 0 to 86400
30" "$(cr --service; tr -d '\r' < "$CR_W/proc/sys/kernel/panic")"
cr remove all
assert_eq "all of them can be removed" "nothing has crashed" "$(cr)"
unset TZ
