#!/bin/bash
# What is kept of a crash: tools/crash. A directory stands in for the computer. That the
# kernel leaves these files and hands over programs is tested in tests/os-boot.sh, part panic.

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

section "Reports of programs that a signal has ended"

# The program is one that goes wrong on purpose, and OMG OS has written the core file.
mkdir -p "$CR_W/bin"
cp tests/crash/stopped "$CR_W/bin/stopped"
gzip -dc tests/crash/stopped.core.gz > "$CR_W/stopped.core"
TZ=UTC touch -t 202612261148.00 "$CR_W/stopped.core"
printf 'root:x:0:0:root:/root:/bin/sh\nada:x:1000:1000:Ada:/home/ada:/bin/sh\n' > "$CR_W/etc/passwd"
assert_eq "a core file says where each thread was, and who had called that" "$(cat tests/crash/stopped.expected)" "$(cr read "$CR_W/stopped.core")"
mv "$CR_W/bin/stopped" "$CR_W/bin/gone"
assert_eq "without the program there are only addresses" "#0   0x40013d                             /bin/stopped, 0x13d
#0   0x40015d                             /bin/stopped, 0x15d" "$(cr read "$CR_W/stopped.core" | grep '^#')"
mv "$CR_W/bin/gone" "$CR_W/bin/stopped"
assert_contains "something else is no core file" "this is not a core file" "$(cr read tests/crash/stopped)"

if build_for_test tests/crash/damaged.omg "$CR_W/damaged" > "$CR_W/damaged.log" 2>&1; then
    assert_eq "damaged core files and programs give an answer or an error, and soon" "2000 none took long" \
        "$("$CR_W/damaged" "$CR_W/stopped.core" tests/crash/stopped "$CR_W" 2000 2>&1 | tr -d '\r' | awk '{ print $1 + $3, $5, $6, $7 }')"
else
    fail "the program that damages them builds" "$(tail -n 5 "$CR_W/damaged.log")"
fi

mkdir -p "$CR_W/proc/sys/fs"
rm "$CR_W/etc/crash.toml"
for cr_i in kernel/core_pattern kernel/core_pipe_limit fs/suid_dumpable; do echo 0 > "$CR_W/proc/sys/$cr_i"; done
cr --service > /dev/null
assert_contains "the service tells the kernel who wants to know of such programs" "omg-crash --program %P %u %g %d %t" "$(cat "$CR_W/proc/sys/kernel/core_pattern")"
assert_eq "and to let them stand until we have looked" "8 2" "$(tr -d '\r' < "$CR_W/proc/sys/kernel/core_pipe_limit") $(tr -d '\r' < "$CR_W/proc/sys/fs/suid_dumpable")"

if [ "$(uname -s)" = Linux ] && [ "$(uname -m)" = x86_64 ]; then
    # cr_ended PID TIME [NAME]: the kernel starts it for this program of ours.
    cr_me=$(id -u)
    cr_ended() {
        mkdir -p "$CR_W/proc/$1/task/24"
        printf 'stopped\0a b\0\0' > "$CR_W/proc/$1/cmdline"
        echo first > "$CR_W/proc/$1/task/24/comm"
        cr --program "$1" "$cr_me" "$(id -g)" 1 "$2" < "$CR_W/stopped.core"
    }
    # The part that reads the program's file has only the rights of its user.
    chmod a+rx "$TMPDIR_TEST" "$CR_W" "$CR_W/bin"
    cr_ended 24 1798286400
    assert_eq "a report has the time, the user and the name" "2026-12-26-120000-$cr_me-stopped.24.txt" "$(ls "$CR_KEPT")"
    assert_eq "which nobody else can read" "-rw-------" "$(ls -l "$CR_KEPT" | tail -n 1 | cut -c1-10)"
    assert_eq "it is in the list" "1  2026-12-26 12:00  /bin/stopped: SIGSEGV: it used address 0x18, where it has no memory. That is what happens with a pointer that was never set." "$(cr)"
    assert_eq "and says how it was started, and what its thread is called" "Started: stopped \"a b\" \"\"
The signal was for thread 24 (first). Where that was, and from where that was called:
#0   looks_at+0x9                         /bin/stopped, 0x13d" "$(cr show | grep '^Started\|^The signal\|^#0.*looks')"
    cr_ended 25 1798286410
    cr_ended 26 1798286420
    cr_ended 27 1798286430
    assert_eq "one that crashes again and again does not get a report each time" "3" "$(ls "$CR_KEPT" | wc -l | tr -d ' ')"
    cr_ended 28 1798290000
    assert_eq "later it does, and the oldest one goes" "2026-12-26-120010-$cr_me-stopped.25.txt 2026-12-26-120020-$cr_me-stopped.26.txt 2026-12-26-130000-$cr_me-stopped.28.txt" \
        "$(ls "$CR_KEPT" | tr '\n' ' ' | sed 's/ $//')"

    # Names that programs can give themselves lead nowhere and do nothing to a terminal.
    printf '../../etc/x\033[31m\0' > "$CR_W/proc/28/cmdline"
    cr --program 28 "$cr_me" "$(id -g)" 1 1798293600 < "$CR_W/stopped.core"
    assert_eq "what a program says of itself is made harmless" "Started: ../../etc/x?[31m" "$(cr show | grep '^Started')"

    # The power went after the first half of the work.
    cp "$CR_KEPT/2026-12-26-130000-$cr_me-stopped.28.txt" "$CR_W/report"
    echo nonsense > "$CR_KEPT/2026-12-26-150000-$cr_me-stopped.30.part"
    cr --service > /dev/null
    assert_eq "what is left of a report that could not be finished goes" "0" "$(ls "$CR_KEPT" | grep -c part)"

    for cr_i in 5 6 7 8 9; do cp "$CR_W/report" "$CR_KEPT/2026-12-2$cr_i-000000-77-other$cr_i.4.txt"; done
    echo 'programs = 4' > "$CR_W/etc/crash.toml"
    cr --service > /dev/null
    assert_eq "nobody has more than half of those that are kept" "2026-12-26-130000-$cr_me-stopped.28.txt 2026-12-26-140000-$cr_me-stopped.28.txt 2026-12-28-000000-77-other8.4.txt 2026-12-29-000000-77-other9.4.txt" \
        "$(ls "$CR_KEPT" | tr '\n' ' ' | sed 's/ $//')"
    echo 'programs = 0' > "$CR_W/etc/crash.toml"
    cr --service > /dev/null
    assert_eq "and no reports of programs at all, if somebody wants that" "core" "$(cat "$CR_W/proc/sys/kernel/core_pattern")"
fi
unset TZ
