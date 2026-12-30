#!/bin/bash
# OMG-OS booted for real, in QEMU with no window (tools/os/).
#
# tests/os.sh checks the bytes of the disk image. This suite runs them:
#
#   1. One machine, driven like a person would: it boots, the kernel's own
#      self-test passes (including writing to the disk), commands typed on
#      the emulated PS/2 keyboard reach the shell, a file written there is
#      still there after `reboot`, and `shutdown` powers the machine off.
#      The self-test also starts tasks that read address 0, write to the
#      kernel's code, run data, overflow their stack and so on: each must be
#      stopped, and nothing else.
#   2. The console of the kernel is on the screen: a screen dump has text on it.
#   3. A matrix of other machines boots to a passing self-test: little
#      memory, more memory than the kernel uses, a CPU with every feature,
#      one with no sound card and no disk that the kernel can use, and one
#      without the old timer chip. One with a very slow disk still saves a file.
#   4. Ordinary OMG programs, built with `omg --build` and put on the disk, run
#      with memory of their own: files, keyboard input, the clock, big
#      allocations, several at once. Ones that reach for the kernel's memory
#      are stopped, and nothing else is.
#   5. The terminal: a program that reads single keys and draws on the whole
#      screen, the editor of tools/nano.omg, a game, and what is left of the
#      terminal after a program that never put it back.
#   6. The filesystem: a program that works with directories, large files and a
#      full disk; `omg` itself, which compiles a program there that then runs;
#      and machines that are cut off in the middle of writing. After each cut
#      tools/os/image.omg looks at the disk from outside, and finds nothing
#      wrong with it.
#   7. SATA and NVMe disks: the same self-test and a file that survives a
#      reboot, the right disk among several with the others left untouched,
#      and a disk that reports errors.
#   8. A keyboard and a mouse on USB, behind a hub too, unplugged and plugged in.
#      The same for a stick that the system was started from.
#   9. UEFI: the same disk image starts from OVMF, QEMU's UEFI firmware, on a
#      board like those of today, passes the self-test, shows its console, and
#      keeps a file across a reboot. A machine that cannot be used is handed
#      back to the firmware.
#  10. HD Audio: QEMU records what the machine plays, and tests/os/tones.omg says
#      which notes are in the recording.
#  11. A program that the kernel starts as the first one, /bin/init.
#  12. Machines with other processors and firmware find their ACPI tables or do
#      without, restart, and go off when somebody presses the power button.
#  13. A fault in the kernel itself stops the machine and says why, on COM1
#      and on the screen.
#  14. An installed disk with two systems starts the right one, and an update that
#      does not work, or whose installation is cut off, ends with the old one running.
#      A disk that does not start any more is repaired. In the free space of a disk with
#      another system on it, OMG OS changes nothing else.
#  15. The test can fail: a kernel that is broken on purpose is reported.
#
# These parts run side by side (OMG_TEST_JOBS), and some of them start several
# machines at once. What looks at who gets a processor comes after them, alone (OSB_ALONE).
#
# Everything is read from COM1. The kernel prints one line per self-test
# check and a verdict, `[SELFTEST] RESULT PASS ok=11 fail=0 skip=0`, and with
# console=serial on its command line (QEMU's -fw_cfg) it also prints what
# console shows, as `[TERM] ...`.
#
# Skipped where qemu-system-x86_64 is not installed, unless
# OMG_OS_REQUIRE_QEMU=1 (which CI sets), when that is a failure. The same goes
# for OVMF, the package ovmf or edk2-ovmf; OMG_OS_OVMF names a firmware file.
# OMG_OS_BOOT_TIMEOUT is how long to wait for one boot, in seconds. KVM is
# not used, so that every machine runs the same emulated CPU.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"
# shellcheck source=tests/os/exfat.sh
source tests/os/exfat.sh

OSB_W="$TMPDIR_TEST/os-boot"
OSB_QEMU="${QEMU:-qemu-system-x86_64}"
OSB_TIMEOUT="${OMG_OS_BOOT_TIMEOUT:-120}"
mkdir -p "$OSB_W"

# osb_start <name> <image> [qemu options...]: start a machine. Its serial
# output goes to <name>.log, and fd 9 is its monitor. The image is the first
# disk of the board; with "-" for it, the options say what disks there are.
osb_start() {
    local name="$1" img="$2"
    shift 2
    [ "$img" = "-" ] || set -- -drive "format=raw,file=$img" "$@"
    OSB_LOG="$OSB_W/$name.log"
    OSB_OUT="$OSB_W/$name.out"
    rm -f "$OSB_LOG" "$OSB_W/$name.mon"
    : > "$OSB_LOG"
    : > "$OSB_OUT"
    mkfifo "$OSB_W/$name.mon"
    "$OSB_QEMU" -m 128M -display none -vga std -global VGA.xres=1024 -global VGA.yres=768 \
        -serial "file:$OSB_LOG" -monitor stdio "$@" \
        < "$OSB_W/$name.mon" > "$OSB_W/$name.out" 2>&1 &
    OSB_PID=$!
    exec 9> "$OSB_W/$name.mon"
}

# osb_monitor <command>: tell QEMU's monitor something. SIGPIPE is ignored
# for the length of this suite, so a machine that has died fails a check
# instead of taking the whole test run with it.
osb_monitor() {
    echo "$1" 2>/dev/null >&9
}

# osb_ask <command>: the same, and wait until QEMU has done it. It has when it
# answers the next one. Returns 1 if it said that it could not.
osb_asked=7000000
osb_ask() {
    local i from
    from=$(wc -l < "$OSB_OUT")
    osb_asked=$((osb_asked + 1))
    osb_monitor "$1"
    osb_monitor "print /d $osb_asked"
    for ((i = 0; i < OSB_TIMEOUT * 20; i++)); do
        grep -q "^$osb_asked" "$OSB_OUT" && break
        kill -0 "$OSB_PID" 2>/dev/null || return 1
        sleep 0.05
    done
    ! tail -n "+$((from + 1))" "$OSB_OUT" | grep -q '^Error'
}

# osb_plug <device>: plug something in. What was pulled out before can still have
# the disk image for a moment.
osb_plug() {
    local i
    for ((i = 0; i < OSB_TIMEOUT; i++)); do
        osb_ask "device_add $1" && return 0
        kill -0 "$OSB_PID" 2>/dev/null || return 1
        sleep 1
    done
    return 1
}

# osb_until_size <file> <bytes>: wait until QEMU has written all of it
osb_until_size() {
    local i
    for ((i = 0; i < OSB_TIMEOUT * 10; i++)); do
        [ -e "$1" ] && [ "$(wc -c < "$1")" -eq "$2" ] && return 0
        sleep 0.1
    done
    return 1
}

# osb_in_vain <pattern>: no such line has come. A test that waits for what the kernel does not
# say any more finds the same as before, only two minutes later. So that is a mistake as well.
osb_in_vain() {
    echo "${OSB_LOG##*/}: $1" >> "$OSB_W/in-vain"
    return 1
}

# osb_wait <pattern> [count]: wait until COM1 has shown <pattern> <count>
# times. Gives up when the machine is gone or the kernel reports a fault.
osb_wait() {
    local pattern="$1" want="${2:-1}" i seen
    for ((i = 0; i < OSB_TIMEOUT * 10; i++)); do
        seen=$(grep -c -- "$pattern" "$OSB_LOG")
        [ "$seen" -ge "$want" ] && return 0
        grep -q '^\[PANIC\]\|FATAL' "$OSB_LOG" && return 1
        kill -0 "$OSB_PID" 2>/dev/null || return 1
        sleep 0.1
    done
    osb_in_vain "$pattern"
}

# osb_says <text> <file>: wait until the file has it, up to three times as long as for a line
osb_says() {
    local i
    for ((i = 0; i < OSB_TIMEOUT * 30; i++)); do
        grep -q -- "$1" "$2" && return 0
        kill -0 "$OSB_PID" 2>/dev/null || return 1
        sleep 0.1
    done
    return 1
}

# osb_type <text>: type a line on the machine's keyboard, then Enter.
osb_type() {
    local text="$1" i ch key
    for ((i = 0; i < ${#text}; i++)); do
        ch="${text:$i:1}"
        case "$ch" in
            [a-z0-9]) key="$ch" ;;
            [A-Z]) key="shift-$(printf '%s' "$ch" | tr 'A-Z' 'a-z')" ;;
            ' ') key=spc ;;
            '.') key=dot ;;
            '-') key=minus ;;
            '_') key=shift-minus ;;
            '/') key=slash ;;
            '(') key=shift-9 ;;
            ')') key=shift-0 ;;
            '+') key=shift-equal ;;
            '*') key=shift-8 ;;
            '&') key=shift-7 ;;
            ':') key=shift-semicolon ;;
            '=') key=equal ;;
            '@') key=shift-2 ;;
            *) echo "osb_type: no key for '$ch'" >&2; return 1 ;;
        esac
        osb_monitor "sendkey $key 20"
        sleep 0.05
    done
    osb_monitor "sendkey ret 20"
}

# osb_stop: switch the machine off from outside.
osb_stop() {
    kill -0 "$OSB_PID" 2>/dev/null && osb_monitor quit
    exec 9>&-
    wait "$OSB_PID" 2>/dev/null
    kernel_mistakes "$OSB_LOG"
    return 0
}

# osb_off <label>: the machine has to switch itself off.
osb_off() {
    if osb_gone; then
        pass "$1"
    else
        fail "$1" "$(osb_tail "$OSB_LOG")"
        osb_stop
    fi
}

# osb_gone: wait until the machine has switched itself off.
osb_gone() {
    local i
    for ((i = 0; i < OSB_TIMEOUT * 10; i++)); do
        kill -0 "$OSB_PID" 2>/dev/null || break
        sleep 0.1
    done
    kill -0 "$OSB_PID" 2>/dev/null && return 1
    exec 9>&-
    kernel_mistakes "$OSB_LOG"
    wait "$OSB_PID"
}

osb_result() {
    grep '^\[SELFTEST\] RESULT' "$1" | tail -n 1 | tr -d '\r'
}

# What to show when a boot goes wrong: which checks of the self-test failed, with
# what the kernel said about them, and how it ended.
osb_tail() {
    grep -a -B 3 '^\[SELFTEST\] FAIL' "$1" | tr -d '\r'
    tail -n 15 "$1" | tr -d '\r'
}

if ! command -v "$OSB_QEMU" >/dev/null 2>&1; then
    section "OMG-OS: boot in QEMU"
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "qemu-system-x86_64 is installed" "OMG_OS_REQUIRE_QEMU is set and $OSB_QEMU was not found"
    else
        echo "  (skipped: qemu-system-x86_64 is not installed)"
    fi
else

section "OMG-OS: the images for QEMU"
trap '' PIPE

rm -rf "$OSB_W/kernel" "$OSB_W/efi"
cp -r tools/os/kernel "$OSB_W/kernel"
cp -r tools/os/efi "$OSB_W/efi"
osb_build=$("$OMG_NATIVE" --build tools/os/build_os.omg "$OSB_W/build_os" 2>&1 \
    && "$OSB_W/build_os" "$OSB_W/omgos" 2>&1)
assert_contains "the disk image builds" "OMG-OS Image Build Complete" "$osb_build"

# The same image with the test programs on it.
osb_add=()
for osb_p in utest ubad ufiles; do
    "$OMG_NATIVE" --build "tests/fixtures/os/$osb_p.omg" "$OSB_W/$osb_p" >/dev/null 2>&1
    osb_add+=(--add "$OSB_W/$osb_p")
done
osb_build=$("$OSB_W/build_os" "${osb_add[@]}" "$OSB_W/programs" 2>&1)
assert_contains "and with more programs on it" "13 files" "$osb_build"

# With a loader for UEFI that finds a firmware that knows the screen.
"$OMG_NATIVE" --build tests/fixtures/os/screen-size.omg "$OSB_W/screen-size" >/dev/null 2>&1
sed '/^    alloc handles := /a\    fake_edid(handles, outputs)' tools/os/efi/loader.omg > "$OSB_W/efi/loader.omg"
cat tests/fixtures/os/fake-edid.omg >> "$OSB_W/efi/loader.omg"
osb_build=$("$OSB_W/build_os" --add "$OSB_W/screen-size" "$OSB_W/edid" 2>&1)
assert_contains "and with a firmware that knows the screen" "11 files" "$osb_build"
cp tools/os/efi/loader.omg "$OSB_W/efi/loader.omg"

# With programs that use the whole terminal, for the machine of osb_terminal.
osb_add=()
for osb_p in tests/fixtures/os/uterm.omg tools/nano.omg examples/games/tetris.omg; do
    osb_name=$(basename "$osb_p" .omg)
    "$OMG_NATIVE" --build "$osb_p" "$OSB_W/$osb_name" >/dev/null 2>&1
    osb_add+=(--add "$OSB_W/$osb_name")
done
osb_build=$("$OSB_W/build_os" "${osb_add[@]}" "$OSB_W/terminal" 2>&1)
assert_contains "and with full-screen programs on it" "13 files" "$osb_build"

# With programs that start programs, for the machine of osb_spawn. Two are in
# raw mode and can make any system call. That mode has no import, so what they
# share is put in front of each.
osb_add=()
for osb_p in uproc ulocal ulinux ulinks usignals uavx ujobs uusers ufuzz udents uscreen ukmsg usound uhear ucores; do
    { cat tests/fixtures/os/rawlib.omg
      [ $osb_p = uhear ] && sed '1d; /^# === Playing/,$d' tests/fixtures/os/usound.omg
      tail -n +2 "tests/fixtures/os/$osb_p.omg"; } > "$OSB_W/$osb_p.omg"
    osb_raw=$("$OMG_NATIVE" --build --raw "$OSB_W/$osb_p.omg" "$OSB_W/$osb_p" 2>&1)
    assert_contains "$osb_p, a program in raw mode, builds" "built: " "$osb_raw"
    osb_add+=(--add "$OSB_W/$osb_p=bin/$osb_p")
done
for osb_p in uspawn uinfo; do
    "$OMG_NATIVE" --build "tests/fixtures/os/$osb_p.omg" "$OSB_W/$osb_p" >/dev/null 2>&1
    osb_add+=(--add "$OSB_W/$osb_p=bin/$osb_p")
done
# A C program with the C library in it, where that can be built.
osb_c=0
if "${CC:-cc}" -O1 -static -o "$OSB_W/uclib" tests/fixtures/os/uclib.c -lm >/dev/null 2>&1; then
    osb_c=1
    osb_add+=(--add "$OSB_W/uclib=bin/uclib")
elif [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
    fail "a C program builds" "${CC:-cc} -static does not work here"
fi
osb_build=$("$OSB_W/build_os" "${osb_add[@]}" "$OSB_W/spawn" 2>&1)
assert_contains "and with programs that start programs on it" "$((27 + osb_c)) files" "$osb_build"

# With one that makes random system calls, for the machine of osb_storm.
{ cat tests/fixtures/os/rawlib.omg; tail -n +2 tests/fixtures/os/ustorm.omg; } > "$OSB_W/ustorm.omg"
"$OMG_NATIVE" --build --raw "$OSB_W/ustorm.omg" "$OSB_W/ustorm" >/dev/null 2>&1
osb_build=$("$OSB_W/build_os" --add "$OSB_W/ustorm=bin/ustorm" "$OSB_W/storm" 2>&1)
assert_contains "and with random system calls on it" "11 files" "$osb_build"

# With one that has files in its memory, for those of osb_maps. The disk has room for the
# largest once, not twice.
{ cat tests/fixtures/os/rawlib.omg; tail -n +2 tests/fixtures/os/umap.omg; } > "$OSB_W/umap.omg"
"$OMG_NATIVE" --build --raw "$OSB_W/umap.omg" "$OSB_W/umap" >/dev/null 2>&1
osb_build=$("$OSB_W/build_os" --size 28 --add "$OSB_W/umap=bin/umap" "$OSB_W/maps" 2>&1)
assert_contains "and with files in memory on it" "11 files" "$osb_build"

# With those that have to print the same several times: see osb_same.
osb_add=()
for osb_p in uthreads uepoll ufine ucpu ushares ulocks urest unames ufds ufifo uholes unotify ulimits userve uasync uclock ucopy uareas utrace useccomp uhunger uvdso uipc uatonce upinned uowntime udumps uused upids ufull useals usplice umore ulog utty ulend uattrs uatimes uhandles upath uopen2 urseq utmpfs ulandlock; do
    { cat tests/fixtures/os/rawlib.omg; tail -n +2 "tests/fixtures/os/$osb_p.omg"; } > "$OSB_W/$osb_p.omg"
    "$OMG_NATIVE" --build --raw "$OSB_W/$osb_p.omg" "$OSB_W/$osb_p" >/dev/null 2>&1
    osb_add+=(--add "$OSB_W/$osb_p=bin/$osb_p")
done
osb_build=$("$OSB_W/build_os" "${osb_add[@]}" "$OSB_W/same" 2>&1)
assert_contains "and with threads, and calls that programs seldom make" "54 files" "$osb_build"

# With one that looks after hardware, for that of osb_part_acpi, and one that leaves
# something behind for the firmware, for osb_part_uefi.
for osb_p in ufirmware uleft; do
    { cat tests/fixtures/os/rawlib.omg; tail -n +2 "tests/fixtures/os/$osb_p.omg"; } > "$OSB_W/$osb_p.omg"
    "$OMG_NATIVE" --build --raw "$OSB_W/$osb_p.omg" "$OSB_W/$osb_p" >/dev/null 2>&1
done
osb_build=$("$OSB_W/build_os" --add "$OSB_W/ufirmware=bin/ufirmware" --add "$OSB_W/uleft=bin/uleft" "$OSB_W/firmware" 2>&1)
assert_contains "and with programs for hardware on it" "12 files" "$osb_build"
"$OMG_NATIVE" --build tools/power/power.omg "$OSB_W/omg-power" >/dev/null 2>&1
"$OMG_NATIVE" --build tests/power/onboard.omg "$OSB_W/onboard" >/dev/null 2>&1
osb_build=$("$OSB_W/build_os" --add "$OSB_W/omg-power=bin/omg-power" --add "$OSB_W/onboard=bin/init" "$OSB_W/notebook" 2>&1)
assert_contains "and with the service for batteries and lids" "12 files" "$osb_build"

{ cat tests/fixtures/os/rawlib.omg; tail -n +2 tests/fixtures/os/ustill.omg; } > "$OSB_W/ustill.omg"
"$OMG_NATIVE" --build --raw "$OSB_W/ustill.omg" "$OSB_W/ustill" >/dev/null 2>&1
osb_build=$("$OSB_W/build_os" --add "$OSB_W/ustill=bin/init" "$OSB_W/still" 2>&1)
assert_contains "and with one that has the computer rest" "11 files" "$osb_build"
{ cat tests/fixtures/os/rawlib.omg; tail -n +2 tests/fixtures/os/urests.omg; } > "$OSB_W/urests.omg"
"$OMG_NATIVE" --build --raw "$OSB_W/urests.omg" "$OSB_W/urests" >/dev/null 2>&1
osb_build=$("$OSB_W/build_os" --add "$OSB_W/urests=bin/urests" --add "$OSB_W/ustorm=bin/ustorm" "$OSB_W/rests" 2>&1)
assert_contains "and with one that does that in the middle of a storm" "12 files" "$osb_build"

# And with a program that takes the place of /bin/init, for the one of osb_first.
{ cat tests/fixtures/os/rawlib.omg; tail -n +2 tests/fixtures/os/uinit.omg; } > "$OSB_W/uinit.omg"
"$OMG_NATIVE" --build --raw "$OSB_W/uinit.omg" "$OSB_W/uinit" >/dev/null 2>&1
osb_build=$("$OSB_W/build_os" --add "$OSB_W/uinit=bin/init" "$OSB_W/first" 2>&1)
assert_contains "and with a first program on it" "11 files" "$osb_build"

# And with the OMG toolchain, for the machine of osb_files.
osb_build=$("$OSB_W/build_os" --add bin/omg=bin/omg --add bin/x64=bin/x64 --add "$OSB_W/ufiles=bin/ufiles" \
    --add tests/fixtures/os/made-here.omg --size 32 "$OSB_W/files" 2>&1)
assert_contains "and with omg on it" "OMG-OS Image Build Complete" "$osb_build"
"$OMG_NATIVE" --build tools/os/image.omg "$OSB_W/image" >/dev/null 2>&1
"$OSB_W/image" link "$OSB_W/spawn.img" ../fib.omg bin/by-link

# === What several parts use ==================================================

osb_audio=(-audiodev none,id=snd0 -device sb16,audiodev=snd0)
osb_full=(-fw_cfg "name=opt/omgos/cmdline,string=console=serial selftest=full")
osb_img="$OSB_W/omgos.img"

# UEFI for QEMU, or nothing.
osb_ovmf="${OMG_OS_OVMF:-}"
for osb_f in /usr/share/ovmf/OVMF.fd /usr/share/qemu/OVMF.fd \
    /usr/share/edk2/ovmf/OVMF.fd /usr/share/edk2/x64/OVMF.fd; do
    [ -z "$osb_ovmf" ] && [ -f "$osb_f" ] && osb_ovmf="$osb_f"
done

# An empty disk, and one with another version of the system: one byte of its
# kernel differs.
head -c 16777216 /dev/zero > "$OSB_W/zero.img"
cp "$osb_img" "$OSB_W/other.img"
printf '\000' | dd of="$OSB_W/other.img" bs=1 seek=100000 conv=notrunc 2>/dev/null
cmp -s "$osb_img" "$OSB_W/other.img" && printf '\001' | dd of="$OSB_W/other.img" bs=1 seek=100000 conv=notrunc 2>/dev/null

# osb_try <name> <what> <image> [qemu options...]: boot, wait for the console,
# and leave the verdict in <name>.res. Runs in the background, a few at once.
osb_try() {
    local name="$1" what="$2" img="$3"
    shift 3
    osb_start "$name" "$img" -snapshot "$@"
    osb_wait '^\[OMG-OS\] Console ready'
    local up=$?
    osb_stop
    printf '%s\n%s\n%s\n' "$up" "$what" "$(osb_result "$OSB_LOG")" > "$OSB_W/$name.res"
}

osb_check() {
    local name="$1" up what verdict
    { read -r up; read -r what; read -r verdict; } < "$OSB_W/$name.res"
    case "$up $verdict" in
        "0 "*"RESULT PASS "*) pass "$what: ${verdict#*RESULT }" ;;
        *) fail "$what" "$(osb_tail "$OSB_W/$name.log")" ;;
    esac
}

# The screen dump is a binary PPM. The console is text on one dark colour, so
# most of it has that colour and a part has not. A panic draws a big box in one
# dark red (PANIC_RED in fault.omg).
cat > "$OSB_W/screen.omg" <<'EOS'
;;;omg
proc main() {
    alloc h := file_open(args[1], "rb")
    alloc b := file_read(h, file_size(args[1]))
    file_close(h)
    alloc head := f"P6\n{args[2]}\n255"
    if bytes_to_string(b[:length(head)]) != head {
        emit "bad header"
        return none
    }
    alloc empty := 0
    alloc text := 0
    alloc red := 0
    alloc i := length(head) + 1
    loop i + 2 < length(b) {
        alloc rgb := (b[i] << 16) | (b[i + 1] << 8) | b[i + 2]
        if rgb == 0x5A1020 {
            red += 1
        } elif rgb == 0x0F121A {
            empty += 1
        } else {
            text += 1
        }
        i += 3 * 7
    }
    if red > 5000 {
        emit "panic box"
        return none
    }
    if text >= 100 and empty > 8 * text {
        emit "text"
    } else {
        emit f"{text} of {text + empty} points are not empty"
    }
    return none
}
main()
EOS
# osb_screen <picture> [<its size>]
osb_screen() {
    "$OMG_NATIVE" "$OSB_W/screen.omg" "$1" "${2:-1024 768}" 2>&1 | tr -d '\r'
}
# A disk that fails, by QEMU's blkdebug: one read and one write that go wrong
# once (sector 4112 has the header of the second copy of the file table), then
# every write, then one flush of the cache.
cat > "$OSB_W/once.cfg" <<'EOS'
[inject-error]
event = "read_aio"
errno = "5"
once = "on"
sector = "4112"
[inject-error]
event = "write_aio"
errno = "5"
once = "on"
sector = "4112"
EOS
cat > "$OSB_W/bad.cfg" <<'EOS'
[inject-error]
event = "pwritev"
iotype = "write"
errno = "5"
once = "off"
EOS
cat > "$OSB_W/flush.cfg" <<'EOS'
[inject-error]
event = "flush_to_disk"
errno = "5"
once = "on"
EOS

# osb_failing <name> <what the kernel calls the disk> <qemu device> [options...]:
# the same checks for any driver, on three machines at once.
osb_failing() {
    local name="$1" called="$2" device="$3" k drive
    shift 3
    for k in once bad flush; do
        cp "$osb_img" "$OSB_W/$name-$k.img"
    done
    drive="if=none,id=os,format=raw,rerror=report,werror=report,snapshot=off,file.driver=blkdebug"

    (osb_try "$name-once" "a read and a write that fail once are tried again" - -M q35 "$@" "${osb_full[@]}" \
        -drive "$drive,file.config=$OSB_W/once.cfg,file.image.filename=$OSB_W/$name-once.img" -device "$device") &
    (
        osb_start "$name-bad" - -M q35 "$@" -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
            -drive "$drive,file.config=$OSB_W/bad.cfg,file.image.filename=$OSB_W/$name-bad.img" -device "$device"
        osb_wait '^\[OMG-OS\] Console ready'
        osb_type "write lost.txt gone"
        osb_wait '^\[TERM\] Error writing'
        echo "$?" > "$OSB_W/$name-bad.res"
        osb_stop
    ) &
    (
        osb_start "$name-flush" - -M q35 "$@" -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
            -drive "$drive,file.config=$OSB_W/flush.cfg,file.image.filename=$OSB_W/$name-flush.img" -device "$device"
        osb_wait '^\[OMG-OS\] Console ready'
        osb_type "write once.txt x"
        osb_wait '^\[TERM\] Error writing'
        echo "$?" > "$OSB_W/$name-flush.res"
        osb_type "write once.txt x"
        osb_wait '^\[TERM\] Saved'
        echo "$?" > "$OSB_W/$name-again.res"
        osb_stop
    ) &
    wait
    osb_check "$name-once"
    assert_eq "and both are reported" "2" \
        "$(grep -c "WARN: $called: command .* at sector 4112 failed" "$OSB_W/$name-once.log")"
    assert_eq "a disk that refuses to write is not reported as saved" "0" "$(cat "$OSB_W/$name-bad.res")"
    assert_eq "nor is a write whose flush fails" "0" "$(cat "$OSB_W/$name-flush.res")"
    assert_eq "and the next one works again" "0" "$(cat "$OSB_W/$name-again.res")"
}
# The machines of the next few procs leave their results in <name>.res, one line each: "ok" or "no", a tab, and what was checked.

# osb_expect <what> <command> <pattern> [count]: type a command, wait for a line.
osb_expect() {
    osb_type "$2"
    osb_seen "$1" "$3" "${4:-1}"
}

# With & at its end a program says when it has ended. What is typed before that is lost.
osb_updated='^\[TERM\] omg-update (pid [0-9]*) ended, exit code 0'

osb_seen() {
    if osb_wait "$2" "${3:-1}"; then
        printf 'ok\t%s\n' "$1"
    else
        printf 'no\t%s\n' "$1"
    fi
}

osb_programs() {
    osb_start programs "$OSB_W/programs.img" -snapshot "${osb_audio[@]}" \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
    osb_wait '^\[OMG-OS\] Console ready'
    osb_expect "a program gets its arguments" "about one two" '^\[TERM\] Argument 2: two$'
    osb_expect "it uses megabytes of memory and a deep stack" "utest memory" '^\[TERM\] memory ok$'
    osb_expect "it sleeps as long as it asks to" "utest clock" '^\[TERM\] clock ok$'
    osb_type "utest slow"
    osb_expect "what is typed while a program runs that does not read it is the next command" "echo 25" '^\[TERM\] 25$'
    osb_seen "and it has a prompt of its own" '^\[TERM\] omg@bare:/$ echo 25$'

    local word
    for word in help ls cd pwd clear ps mem lscpu lspci lsusb acpi lsdisk mount e820 uptime cpu info audio date; do
        osb_type "$word"
    done
    osb_expect "each command of the shell answers" "echo 54" '^\[TERM\] 54$'
    osb_expect "df knows the memory that programs share" "df" '^\[TERM\] /dev/shm: in memory, [0-9]* MiB of [0-9]* MiB free$'

    osb_type "utest echo"
    osb_wait '^\[TERM\] omg@bare:/$ utest echo$'
    osb_type "first line"
    osb_expect "it reads what is typed" "second" '^\[TERM\] \[second\]$'
    osb_monitor "sendkey ctrl-d 20"
    osb_seen "Ctrl+D is the end of its input" '^\[TERM\] ? 2 lines$'

    # Kernel code, physical memory, a kernel stack, its own code.
    osb_expect "it cannot read the kernel's code" "ubad read 400000100000" 'read of 0x400000100000 (not allowed) in task ubad'
    osb_expect "or write to it" "ubad write 400000100000" 'write to 0x400000100000 (not allowed) in task ubad'
    osb_expect "or read physical memory" "ubad read 400000400000" 'read of 0x400000400000 (not allowed) in task ubad'
    osb_expect "or change physical memory" "ubad write 400000500000" 'write to 0x400000500000 (not allowed) in task ubad'
    osb_expect "or read a kernel stack" "ubad read 40800001f000" 'read of 0x40800001F000 (not allowed) in task ubad'
    osb_expect "or change its own code" "ubad write code" 'write to 0x8[0-9A-F]*000 (not allowed) in task ubad'
    osb_seen "each time it is stopped with exit code 139" '^\[TERM\] ubad (pid [0-9]*) ended, exit code 139$' 6

    osb_expect "its exit code is shown" "ubad exit 7" 'ended, exit code 7$'
    osb_type "ubad spin"
    osb_wait '^\[TERM\] spinning$'
    osb_monitor "sendkey ctrl-c 20"
    osb_seen "Ctrl+C stops one that never ends" 'ended, exit code 130$'
    osb_expect "output longer than the console's buffer arrives whole" "ubad flood 3000" '^\[TERM\] flood over$'

    osb_type "ubad floats 300&"
    osb_type "ubad floats 300&"
    osb_expect "three at once all get their sums right" "ubad floats 300" '^\[TERM\] floats ok' 3

    osb_type "ubad spin&"
    osb_wait '^\[TERM\] spinning$' 2
    osb_expect "the shell answers while a program hogs the CPU" "echo 42" '^\[TERM\] 42$'
    osb_type "ps"
    osb_wait '^\[TERM\] [0-9]* *R[DU][YN][/0-9]* .* ubad$'
    osb_expect "kill ends it" \
        "kill $(sed -n 's/^\[TERM\] \([0-9]*\) *R[DU][YN][/0-9]* .* ubad\r*$/\1/p' "$OSB_LOG" | tail -n 1)" \
        'ended, exit code 137$'
    osb_stop
}

# Random system calls, from a user and then from root. The first two rounds are for
# what the kernel sets up once. The machine keeps its disk.
osb_storm() {
    osb_start storm "$OSB_W/storm.img" -cpu max "${osb_audio[@]}" \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
    osb_wait '^\[OMG-OS\] Console ready'
    osb_type "ustorm 1 2"
    osb_wait '^\[TERM\] storm over$'
    # The queue for packets to the machine itself is made for the first of them and stays.
    osb_type "ping 127.0.0.1 1"
    osb_wait '^\[TERM\] 1 sent, 1 answered'
    sleep 1
    osb_type "mem"
    osb_wait '^\[TERM\] Kernel Heap'
    osb_expect "a user makes 80,000 random system calls" "ustorm 100 40" '^\[TERM\] storm over$' 2
    osb_expect "and root as many" "ustorm 5000 40 root" '^\[TERM\] storm over$' 3
    sleep 1
    osb_type "mem"
    osb_wait '^\[TERM\] Kernel Heap' 2
    osb_type "ps"
    osb_expect "the machine still works" "echo 42" '^\[TERM\] 42$'
    osb_type "shutdown"
    if osb_gone; then
        printf 'ok\tand switches itself off\n'
    else
        printf 'no\tand switches itself off\n'
        osb_stop
    fi
}

# QEMU puts 3 of 4 GiB below the 4 GiB line and one above. The program uses 1.25
# GiB: all that is above, and then some from below.
osb_memory() {
    osb_start memory "$OSB_W/programs.img" -snapshot -m 4G \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
    osb_wait '^\[OMG-OS\] Console ready'
    # The first program leaves its kernel stack to the next one.
    osb_type "utest clock"
    osb_wait '^\[TERM\] clock ok$'
    sleep 1
    osb_type "mem"
    osb_wait '^\[TERM\] Physical RAM: 4095 MiB'
    osb_expect "a program uses 1.25 GiB, from both sides of the 4 GiB line" "utest big" '^\[TERM\] big ok$'
    # It needs a moment to end, and gets what is typed until then.
    local i
    for ((i = 0; i < OSB_TIMEOUT; i++)); do
        osb_type "mem"
        sleep 1
        [ "$(grep -c '^\[TERM\] Physical RAM' "$OSB_LOG")" -ge 2 ] && break
    done
    osb_seen "and all of it comes back" \
        "$(grep '^\[TERM\] Physical RAM' "$OSB_LOG" | head -n 1 | tr -d '\r' | sed 's/\[TERM\]/^.TERM./')" 2
    osb_stop
}

# osb_keys <key>...: press keys by QEMU's names for them.
osb_keys() {
    local key
    for key in "$@"; do
        osb_monitor "sendkey $key 20"
        sleep 0.05
    done
}

# osb_look <what> <pattern>: wait until a line of the terminal's screen is
# <pattern>. F12 prints the screen on COM1, so only dumps from now on count.
osb_look() {
    local from i
    from=$(wc -l < "$OSB_LOG")
    for ((i = 0; i < OSB_TIMEOUT * 2; i++)); do
        osb_monitor "sendkey f12 20"
        sleep 0.5
        if tail -n "+$((from + 1))" "$OSB_LOG" | tr -d '\r' | grep -q -- "^\[SCREEN\] $2"; then
            printf 'ok\t%s\n' "$1"
            return 0
        fi
    done
    printf 'no\t%s\n' "$1"
    return 1
}

# This one is about the terminal. Its results go to terminal.res.
osb_terminal() {
    osb_start terminal "$OSB_W/terminal.img" -snapshot "${osb_audio[@]}" \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
    osb_wait '^\[OMG-OS\] Console ready'
    osb_type "uterm"
    osb_look "a program draws on the whole terminal, and learns its size" 'size 50;127R$'
    osb_keys a shift-a up ctrl-c f5 delete backspace tab esc ret
    osb_look "it reads single keys, the special ones as xterm sends them" \
        '97 65 27 91 65 3 27 91 49 53 126 27 91 51 126 127 9 27 10$'
    osb_keys q
    osb_seen "it ends by itself, on q" '^\[TERM\] it read 97 65 '
    osb_look "and what was on the screen before is back" 'omg@bare:/$ uterm$'

    osb_expect "a program ends without putting the terminal back" "uterm leave" '^\[TERM\] omg@bare:/$ uterm leave$'
    osb_expect "the next command is typed as always" "echo 42" '^\[TERM\] 42$'
    osb_expect "a program hangs while it reads single keys" "uterm hang" '^\[TERM\] hanging$'
    osb_keys ctrl-c ctrl-shift-c
    osb_seen "Ctrl+Shift+C ends it" '^\[TERM\] uterm (pid [0-9]*) ended, exit code 137$'

    osb_type "nano new.txt"
    osb_look "the nano editor starts" ' OMG edit .*new.txt'
    osb_keys h e l l o ret w o r l d up end x
    osb_look "it shows what is typed" 'hellox$'
    osb_keys ctrl-o
    osb_look "saves the file" '.*Wrote 2 lines'
    osb_keys ctrl-x
    # Until then the keys are the editor's.
    osb_look "it ends, and what was on the screen before is back" 'omg@bare:/$ nano new.txt$'
    osb_expect "the file has what was typed" "cat new.txt" '^\[TERM\] hellox$'

    osb_type "tetris"
    osb_look "a game starts" ' score: 0 '
    osb_keys left spc
    osb_look "and is played with the keyboard" ' score: [1-9]'
    osb_keys q
    osb_wait '^\[TERM\] Game over'
    sleep 0.5                               # until then the keys are the game's
    osb_expect "and ends" "echo 48" '^\[TERM\] 48$'
    osb_stop
}

# This one is about programs that start programs. Its results go to spawn.res.
osb_spawn() {
    osb_start spawn "$OSB_W/spawn.img" -snapshot -cpu max "${osb_audio[@]}" \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
    osb_wait '^\[OMG-OS\] Console ready'
    osb_expect "hundreds of programs run at once, until there is no room for one more" "uspawn crowd" \
        '^\[TERM\] crowd of [0-9]\{3,4\}, no room for another: true$'
    osb_seen "when they have ended there is room again" '^\[TERM\] \[there is room again\]$'
    osb_expect "subprocess, fork and pty_spawn work" "uspawn" '^\[TERM\] spawn done$'
    osb_type "uspawn forget"
    osb_wait '^\[TERM\] forgotten$'
    osb_type "mem"
    osb_wait '^\[TERM\] Kernel Heap'
    osb_expect "a program makes every system call for programs, pipes, signals and terminals" \
        "uproc" '^\[TERM\] sys done$'
    osb_expect "and those for sockets between programs" "ulocal" '^\[TERM\] local done$'
    osb_expect "and those that programs of other compilers make" "ulinux" '^\[TERM\] linux done$'
    osb_expect "and those for symbolic links" "ulinks" '^\[TERM\] links done$'
    osb_expect "and those for signals and their handlers" "usignals" '^\[TERM\] signals done$'
    osb_expect "a program has the AVX registers for itself" "uavx" '^\[TERM\] avx done$'
    osb_expect "and those for programs that are stopped and go on" "ujobs" '^\[TERM\] jobs done$'
    osb_type "ujobs keys"
    osb_wait '^\[TERM\] press Ctrl+Z$'
    osb_keys ctrl-z
    osb_wait '^\[TERM\] type a line$'
    osb_type "for the shell"
    osb_wait '^\[TERM\] type another line$'
    osb_type "for the job"
    osb_seen "Ctrl+Z stops a job, and it goes on later" '^\[TERM\] jobs done$' 2
    osb_expect "and those for users and permissions" "uusers" '^\[TERM\] users done$'
    osb_expect "an ordinary program cannot break out by fuzzing the system calls with hostile arguments" \
        "ufuzz" '^\[TERM\] ufuzz done rounds 12$'
    osb_expect "getdents leaves no stale bytes behind a directory entry's name" \
        "udents" '^\[TERM\] dents ok$'
    osb_expect "a link that image.omg made leads to its file" "cat bin/by-link" '^\[TERM\] ;;;omg$'
    if [ "$osb_c" -eq 1 ]; then
        osb_expect "a C program with its C library runs" "uclib" '^\[TERM\] the end$'
    fi
    osb_expect "/proc tells about the machine and its programs" "uinfo" '^\[TERM\] info done$'
    osb_expect "a machine that waits is idle" "uinfo idle" '^\[TERM\] a machine that sleeps is idle: yes$'
    osb_expect "the kernel's log starts with its first line" "uinfo log" \
        '^\[TERM\] 6,0,0,-;\[OMG-OS\] Booting '
    osb_expect "a program reads the log and writes to it" "ukmsg" '^\[TERM\] log done$'
    osb_expect "memory runs out for a child that changes what it shares" "uspawn share 60" \
        '^\[TERM\] Stopped: it needs more memory than there is$'
    osb_seen "and its parent keeps its own" "^\\[TERM\\] the parent's memory: 0 pages wrong\$"
    osb_expect "a program takes over Ctrl+C" "uspawn stop" '^\[TERM\] press Ctrl+C$'
    osb_keys ctrl-c ctrl-c
    osb_seen "and stops when it wants to" '^\[TERM\] stopped after two$'
    osb_type "uspawn lines"
    osb_wait '^\[TERM\] omg@bare:/$ uspawn lines$'
    osb_keys ctrl-c
    osb_seen "Ctrl+C ends one that waits for a line" '^\[TERM\] uspawn (pid [0-9]*) ended, exit code 130$'
    osb_type "uspawn forget"
    osb_wait '^\[TERM\] forgotten$' 2
    osb_type "mem"
    osb_wait '^\[TERM\] Kernel Heap' 2
    osb_stop
}

# osb_picture <name>: what the screen shows now, in $OSB_W/<name>.ppm.
osb_picture() {
    sleep 0.8
    osb_ask "screendump $OSB_W/$1.ppm"
}

# This one starts /bin/init, first with nothing on the kernel's command line that
# makes the terminal write to COM1, then with that, then not at all. Its results go
# to first.res.
osb_first() {
    osb_start first "$OSB_W/first.img" -snapshot "${osb_audio[@]}"
    osb_seen "the kernel starts /bin/init" '^\[OMG-OS\] Starting /bin/init$'
    osb_seen "and says when it has ended" '^\[OMG-OS\] /bin/init has ended, exit code 7$'
    osb_stop
    osb_start first-term "$OSB_W/first.img" -snapshot "${osb_audio[@]}" \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
    osb_seen "the terminal says so too" '^\[TERM\] init (pid 1) ended, exit code 7$'
    osb_wait '^\[TERM\] have been ended too'
    osb_expect "and is there to go on with" "echo 42" '^\[TERM\] 42$'
    osb_type ps
    osb_expect "started by hand it is a program like others" "init" '^\[TERM\] init (pid [0-9]*) ended, exit code 5$'
    osb_stop
    osb_start first-none "$OSB_W/first.img" -snapshot "${osb_audio[@]}" \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial init=none"
    osb_wait '^\[OMG-OS\] Console ready'
    osb_expect "init=none leaves it out" "echo 42" '^\[TERM\] 42$'
    osb_stop
}

# This one is about the screen, the keyboard and the mouse as files. Its results
# go to screen.res.
osb_takeover() {
    local i
    osb_start screen "$OSB_W/spawn.img" -snapshot "${osb_audio[@]}" \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
    osb_wait '^\[OMG-OS\] Console ready'
    osb_expect "a program draws on the whole screen" "uscreen" '^\[TERM\] press$'
    osb_picture drawn
    # The two take different ways, and one could overtake the other.
    osb_keys a shift-b up pause f12
    osb_wait '^\[TERM\] key 1 88 0$'
    osb_monitor "mouse_move 5 -3"
    osb_monitor "mouse_button 1"
    osb_monitor "mouse_button 0"
    osb_monitor "mouse_move 0 0 1"
    osb_wait '^\[TERM\] mouse 2 8 1$'
    osb_keys q
    osb_seen "it gets the keys and the mouse" '^\[TERM\] sleep$'
    for ((i = 0; i < 40; i++)); do
        osb_monitor "sendkey x 5"
        sleep 0.02
    done
    osb_seen "and ends" '^\[TERM\] screen done$'
    osb_expect "then the shell has the keyboard again" "echo 42" '^\[TERM\] 42$'
    osb_picture ended
    osb_expect "one that has the screen crashes" "uscreen crash" \
        '^\[TERM\] uscreen (pid [0-9]*) ended, exit code 139$'
    osb_picture crashed
    osb_expect "one that has it does not end" "uscreen hold" '^\[TERM\] drawn$' 2
    osb_keys ctrl-c ctrl-shift-c
    osb_picture held
    osb_picture later
    osb_keys ctrl-alt-backspace
    osb_seen "Ctrl+Alt+Backspace ends it" '^\[TERM\] uscreen (pid [0-9]*) ended, exit code 137$'
    osb_picture freed
    osb_expect "one that has sent it to somebody goes on" "uscreen sends it" '^\[TERM\] sent = 1$'
    osb_keys ctrl-alt-backspace
    osb_picture unsent
    osb_type ""
    osb_seen "but what it has sent is worth nothing" '^\[TERM\] nothing can be drawn with it = -22$'
    osb_type "uscreen off"
    if osb_gone; then
        printf 'ok\t%s\n' "a program switches the machine off"
    else
        printf 'no\t%s\n' "a program switches the machine off"
        osb_stop
    fi
}

# This one is about files. Its results go to files.res.
osb_files() {
    osb_start files "$OSB_W/files.img" "${osb_audio[@]}" \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
    osb_wait '^\[OMG-OS\] Console ready'
    osb_expect "a program works with files, directories, and a full disk" "ufiles" '^\[TERM\] files ok$'
    osb_expect "the shell makes a directory" "mkdir work" '^\[TERM\] Created'
    osb_type "cp made-here.omg work"
    osb_expect "copies a file into it" "ls work" '^\[TERM\]   made-here.omg  *[0-9]* B$'
    osb_expect "and goes there" "cd work" '^\[TERM\] omg@bare:/$ cd work$'
    osb_expect "omg compiles a program on OMG-OS" "omg --build made-here.omg made" '^\[TERM\] built: made$'
    osb_expect "and the program runs" "./made" '^\[TERM\] made here, fib(20) = 6765$'
    osb_expect "omg runs one from its source too" "omg made-here.omg" '^\[TERM\] made here, fib(20) = 6765$' 2
    osb_expect "and so does the shell of the kernel" "run /fib.omg" '^\[TERM\] fib(20) = 6765$'
    osb_expect "it writes a file into many small gaps" "/bin/ufiles scatter" '^\[TERM\] scattered$'
    osb_expect "a directory with files in it is not removed" "rmdir /work" 'The directory is not empty$'
    osb_expect "a program keeps a file open" "/bin/ufiles hold &" '^\[TERM\] holding$'
    osb_type "shutdown"
    osb_gone || osb_stop
}

# Three machines in a row that write to the same disk image without a pause
# until they are killed, and one that looks at what they left. Results go to
# power.res.
osb_power() {
    local round bad=""
    cp "$OSB_W/programs.img" "$OSB_W/power.img"
    for round in 1 2 3; do
        osb_start power "$OSB_W/power.img" -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
        osb_wait '^\[OMG-OS\] Console ready'
        osb_type "ufiles churn"
        osb_wait '^\[TERM\] churning' || bad="$bad round $round did not start."
        sleep "2.$((RANDOM % 10))"
        kill -9 "$OSB_PID"
        exec 9>&-
        wait "$OSB_PID" 2>/dev/null
        "$OSB_W/image" check "$OSB_W/power.img" > "$OSB_W/power.check" 2>&1 \
            || bad="$bad after round $round: $(head -n 3 "$OSB_W/power.check")"
    done
    if [ -z "$bad" ]; then
        printf 'ok\t%s\n' "three machines cut off while writing leave a sound filesystem"
    else
        printf 'no\t%s\n' "three machines cut off while writing leave a sound filesystem:$bad"
    fi
    osb_start power "$OSB_W/power.img" -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
    osb_wait '^\[OMG-OS\] Console ready'
    osb_expect "and every file in it is whole, the old one or the new one" "ufiles churned" '^\[TERM\] churned ok, '
    osb_stop
}

# Machines that show files in the memory of programs. One, or with several cores so
# that one core writes to a page while another takes it away.
osb_maps() {
    local name="$1" times="$2" i
    shift 2
    osb_start "$name" "$OSB_W/maps.img" -snapshot "$@" -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
    osb_wait '^\[OMG-OS\] Console ready'
    for ((i = 1; i <= times; i++)); do
        osb_type "umap"
        osb_wait '^\[TERM\] maps done$' "$i"
    done
    osb_stop
}

# The file has 9 MiB and the program keeps 14 more. Of 48 MiB about 20 are free, and
# the disk has room for the file once, not twice.
osb_maps_large() {
    osb_start maps_large "$OSB_W/maps.img" -snapshot -m 48M -smp 2 \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
    osb_wait '^\[OMG-OS\] Console ready'
    osb_type "umap big 2 9 14"
    osb_wait '^\[TERM\] maps done$'
    osb_stop
}

# A machine that is cut off while a program makes such a file permanent again and
# again. It says each time that it has.
osb_maps_power() {
    local round last bad=""
    cp "$OSB_W/maps.img" "$OSB_W/maps_power.img"
    for round in 1 2 3; do
        osb_start maps_power "$OSB_W/maps_power.img" -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
        osb_wait '^\[OMG-OS\] Console ready'
        if [ "$round" -gt 1 ]; then
            osb_type "umap kept $last"
            osb_wait '^\[TERM\] the file is what it was = 1$' || bad="$bad after round $((round - 1)), $last times."
        fi
        osb_type "umap keep"
        osb_wait '^\[TERM\] safe = 3$' || bad="$bad round $round did not start."
        sleep "1.$((RANDOM % 10))"
        kill -9 "$OSB_PID"
        exec 9>&-
        wait "$OSB_PID" 2>/dev/null
        last=$(tr -d '\r' < "$OSB_LOG" | sed -n 's/^\[TERM\] safe = \([0-9]*\)$/\1/p' | tail -n 1)
        "$OSB_W/image" check "$OSB_W/maps_power.img" > "$OSB_W/maps_power.check" 2>&1 \
            || bad="$bad after round $round: $(head -n 3 "$OSB_W/maps_power.check")"
    done
    printf '%s\n' "$bad" > "$OSB_W/maps_power.res"
}

# osb_report <name> <count>: pass or fail for what is in <name>.res.
osb_report() {
    local r what
    while IFS=$'\t' read -r r what; do
        if [ "$r" = ok ]; then
            pass "$what"
        else
            fail "$what" "$(osb_tail "$OSB_W/$1.log")"
        fi
    done < "$OSB_W/$1.res"
    assert_eq "all $2 of those checks ran" "$2" "$(grep -c . "$OSB_W/$1.res")"
}

# osb_lost <KiB>: what `mem` said in $osb_log, if between two times more than that was
# lost. What the heap has taken for itself and not given back yet is not in use. The
# disk's tree is in memory too: a few pages come and go with every write.
osb_lost() {
    tr -d '\r' < "$osb_log" | awk -v most="$1" '
        /^\[TERM\] Physical RAM: / { sub(/^\(/, "", $(NF - 1)); free = $(NF - 1) * 4 }
        /^\[TERM\] Kernel Heap: / {
            all = free + $6; used = $4; n += 1
            if (n > 1 && (all < all0 - most || used > used0 + most)) {
                print "free or of the heap: " all0 " and then " all " KiB, in use: " used0 " and then " used " KiB"
            }
            all0 = all; used0 = used
        }
        END { if (n < 2) print "there are not two times" }'
}

# osb_shown <command>: what the terminal showed after that command, without the
# kernel's word on the program that was to be stopped.
osb_shown() {
    tr -d '\r' < "$osb_log" | awk -v name="$1" -v start="[TERM] omg@bare:/\$ $1" '
        $0 == start { on = 1; next }
        /^\[TERM\] omg@bare:/ { on = 0 }
        $0 == "[TERM] " name { next }           # typed before the last one had ended
        on && /^\[TERM\] / && !/^\[TERM\] Stopped: / { print substr($0, 8) }'
}

# === One machine, like a person would use it ================================
osb_part_main() {
section "OMG-OS: boot in QEMU, self-test, shell, reboot, shutdown"

cp "$OSB_W/omgos.img" "$OSB_W/main.img"
osb_start main "$OSB_W/main.img" "${osb_audio[@]}" \
    -fw_cfg "name=opt/omgos/cmdline,string=console=serial selftest=full"

if osb_wait '^\[OMG-OS\] Console ready'; then
    pass "boots from the BIOS to the console"
else
    fail "boots from the BIOS to the console" "$(osb_tail "$OSB_LOG")"
fi

osb_verdict=$(osb_result "$OSB_LOG")
case "$osb_verdict" in
    *"RESULT PASS "*" fail=0 skip=0") pass "kernel self-test: ${osb_verdict#*RESULT }" ;;
    *) fail "kernel self-test passes with nothing skipped" \
        "$osb_verdict $(grep '^\[SELFTEST\] \(FAIL\|skip\)' "$OSB_LOG" | tr -d '\r')" ;;
esac

osb_ask "screendump $OSB_W/main.ppm"

osb_type "echo 42"
osb_wait '^\[TERM\] 42$'
assert_eq "a command typed on the keyboard runs in the shell" "0" "$?"

osb_type "write keep.txt still here"
osb_wait '^\[TERM\] Saved' && osb_type "cat keep.txt" && osb_wait '^\[TERM\] still here$'
assert_eq "the shell writes a file and reads it back" "0" "$?"

osb_type "run hello.omg"
osb_wait '^\[TERM\] This is not a program. OMG source needs /bin/omg, which is not here.$'
assert_eq "a program in OMG needs omg, and the shell says so" "0" "$?"

osb_type "reboot"
osb_wait '^\[OMG-OS\] Console ready' 2
assert_eq "reboot starts the machine again" "0" "$?"

osb_type "cat keep.txt"
osb_wait '^\[TERM\] still here$' 2
assert_eq "the file is still there after the reboot" "0" "$?"

osb_type "shutdown"
osb_off "shutdown powers the machine off"

# A triple fault restarts the machine without a word on COM1, so the count of
# boots is what shows one.
assert_eq "it started twice, and never by accident" "2" \
    "$(grep -c '^\[OMG-OS\] Booting' "$OSB_LOG")"
assert_eq "only the self-test's own tasks were stopped, seven in each boot" "14 0" \
    "$(grep -c '^\[FAULT\] .* in task selftest-bad ' "$OSB_LOG") $(grep '^\[FAULT\] .* in task ' "$OSB_LOG" | grep -vc 'in task selftest-bad ')"
assert_eq "the kernel did not panic" "" "$(grep '^\[PANIC\]' "$OSB_LOG")"

assert_eq "the console is drawn at 1024x768" "text" "$(osb_screen "$OSB_W/main.ppm")"
"$OSB_W/image" get "$OSB_W/main.img" keep.txt "$OSB_W/keep.txt" 2>&1
assert_eq "image.omg reads a file that was written on OMG-OS" "still here" "$(cat "$OSB_W/keep.txt" 2>&1)"
assert_contains "and finds nothing wrong with that disk" ", 0 problems" "$("$OSB_W/image" check "$OSB_W/main.img" 2>&1)"
}

# === Programs ===============================================================
osb_part_programs() {
section "OMG-OS: programs"
osb_programs > "$OSB_W/programs.res"
osb_log="$OSB_W/programs.log"
osb_report programs 22

osb_time=$(sed -n 's/^\[TERM\] Time (UTC): \(.*[0-9]\)\r*$/\1/p' "$osb_log" | head -n 1)
osb_late=$(($(date -u +%s) - $(date -u -d "$osb_time" +%s 2>/dev/null || echo 0)))
if [ "$osb_late" -ge -2 ] && [ "$osb_late" -lt 300 ]; then
    pass "a program knows the time"
else
    fail "a program knows the time" "it said '$osb_time', $osb_late seconds from now"
fi
assert_eq "no line of a long output was lost or out of order" "3000 0" \
    "$(sed -n 's/^\[TERM\] line \([0-9]*\) of the flood\r*$/\1/p' "$osb_log" \
        | awk '$1 != NR - 1 { bad++ } END { print NR, bad + 0 }')"
assert_eq "nothing got through" "" "$(grep '^\[TERM\] FAIL' "$osb_log")"
assert_eq "and no fault was the kernel's" "" "$(grep '^\[FAULT\]\|^\[PANIC\]' "$osb_log")"
}

# === Programs that start programs ===========================================
#
# Linux is the reference: the same two files run there.
osb_part_spawn() {
section "OMG-OS: programs that start programs"
osb_spawn > "$OSB_W/spawn.res"
osb_log="$OSB_W/spawn.log"
osb_report spawn $((24 + osb_c))

osb_ran=(uproc ulocal ulinux ulinks usignals uavx ujobs)
if [ "$osb_c" -eq 1 ]; then osb_ran+=(uclib); fi
for osb_p in "${osb_ran[@]}"; do
    (cd "$OSB_W" && timeout 20 "./$osb_p" > "$osb_p.linux" 2>&1)
    assert_eq "every one of the calls of $osb_p gives what it gives on Linux" \
        "$(cat "$OSB_W/$osb_p.linux")" "$(osb_shown "$osb_p")"
done
assert_eq "with Ctrl+Z the keyboard goes from the job to its shell and back" "stopped by 20|[T]|[for the shell<10>]|[for the job<10>]|ended with 1" \
    "$(tr -d '\r' < "$osb_log" | sed -n '/^\[TERM\] .*\$ ujobs keys$/,/^\[TERM\] jobs done$/p' |
        sed -n 's/^\[TERM\] \(with that\|its state\|this one gets it\|it reads\|then it ends\) = //p' | paste -sd '|')"
for osb_p in uspawn uinfo; do
    (cd "$OSB_W" && PATH="$OSB_W:$PATH" timeout 60 "./$osb_p" > "$osb_p.linux" 2>&1)
    assert_eq "and so does each of the builtins in $osb_p" \
        "$(cat "$OSB_W/$osb_p.linux")" "$(osb_shown "$osb_p")"
done
assert_eq "users and permissions are what they are on Linux" "$(cat tests/fixtures/os/uusers.expected)" "$(osb_shown uusers)"
if [ "$(id -u)" = 0 ]; then
    # Which ports are for root only is a setting there.
    (cd "$OSB_W" && timeout 20 ./uusers > uusers.linux 2>&1)
    assert_eq "where that was written down" "$(grep -v '^port 80' tests/fixtures/os/uusers.expected)" \
        "$(grep -v '^port 80' "$OSB_W/uusers.linux")"
fi
# The fuzzer (fixed seed) sweeps every call that copies to or from a program for
# a way to read or change the kernel's memory or another program's, proves two
# programs cannot see each other's pages and that the login service's per-user
# socket turns another user away, then fires twelve rounds of random, hostile
# system calls as an ordinary user. Nothing may leak, no user may reach another
# user's socket, and no round may let the user become anyone else; a panic or
# kernel fault is caught below.
assert_eq "an ordinary program finds no way through the system calls" \
    "$(cat tests/fixtures/os/ufuzz.expected)" "$(osb_shown ufuzz)"
assert_eq "what /proc says is true" "" "$(osb_shown uinfo | grep ': NO: ')"
assert_eq "the kernel's log works as on Linux" "$(cat tests/fixtures/os/ukmsg.expected)" "$(osb_shown ukmsg)"
# The kernel keeps what it knows about a few directories, which is 1 or 2 KiB more after
# the first of these programs and does not grow when they run again.
assert_eq "all of their memory comes back" "" "$(osb_lost 4)"
assert_eq "and no fault was the kernel's" "" "$(grep '^\[FAULT\]\|^\[PANIC\]' "$osb_log")"
}

# === Random system calls ====================================================
osb_part_storm() {
section "OMG-OS: random system calls"
osb_storm > "$OSB_W/storm.res"
osb_log="$OSB_W/storm.log"
osb_report storm 4
assert_eq "all of their memory comes back" "" "$(osb_lost 16)"
assert_eq "none of them is left" "" "$(osb_shown ps | grep ustorm | grep -v DEAD)"
assert_eq "no fault was the kernel's" "" "$(grep '^\[FAULT\]\|^\[PANIC\]' "$osb_log")"
assert_contains "and nothing is wrong on the disk" ", 0 problems" "$("$OSB_W/image" check "$OSB_W/storm.img" 2>&1)"
}

# === Screen, keyboard and mouse as files ====================================
osb_part_screen() {
section "OMG-OS: the screen, the keyboard and the mouse as files"
osb_takeover > "$OSB_W/screen.res"
osb_log="$OSB_W/screen.log"
osb_report screen 10
assert_eq "its calls give what they should, and the keys and the mouse too" "$(cat tests/fixtures/os/uscreen.expected)" \
    "$(osb_shown uscreen | sed '/^uscreen (pid/d')"

# osb_pixel <picture> <x> <y>: red, green and blue. The pictures are 1024 wide.
osb_pixel() {
    od -An -tu1 -j $((16 + 3 * ($3 * 1024 + $2))) -N 3 "$OSB_W/$1.ppm" | tr -s ' '
}
assert_eq "the picture is on the screen" " 0 0 0| 192 0 200| 192 1 64| 192 188 232" \
    "$(osb_pixel drawn 0 0)|$(osb_pixel drawn 200 0)|$(osb_pixel drawn 64 1)|$(osb_pixel drawn 1000 700)"
assert_eq "and the console does not draw on it, though its cursor blinks" " 192 188 232" \
    "$(osb_pixel held 1000 700)$(cmp "$OSB_W/held.ppm" "$OSB_W/later.ppm" 2>&1)"
assert_eq "the console is back when it ends, crashes or is stopped" "text text text" \
    "$(osb_screen "$OSB_W/ended.ppm") $(osb_screen "$OSB_W/crashed.ppm") $(osb_screen "$OSB_W/freed.ppm")"
assert_eq "no fault was the kernel's" "" "$(grep '^\[FAULT\]\|^\[PANIC\]' "$osb_log")"

section "OMG-OS: the size of the screen, started from a BIOS"
for osb_p in refuses garbles; do "$OMG_NATIVE" tests/fixtures/os/bad-vbe.omg "$osb_p" "$OSB_W/$osb_p.rom"; done
# osb_sized <name> <screen> [qemu options...]: start with this screen
osb_sized() {
    local name="size-$1" device="$2"
    shift 2
    osb_start "$name" "$OSB_W/edid.img" -snapshot -vga none -device "$device" "$@" \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
    osb_wait '^\[OMG-OS\] Console ready'
    if [ "$name" = size-hd ]; then
        osb_ask "screendump $OSB_W/size-hd.ppm"
        osb_type "screen-size" && osb_wait '^\[TERM\] screen '
    fi
    osb_stop
}
# osb_size <name>: the size that stage 2 has set, one or several, and that the console has
osb_size() { tr -d '\r' < "$OSB_W/size-$1.log" | sed -n 's/^\[BOOT\] VBE \([0-9x]*\)x32 .*/\1/p; s/^\[OMG-OS\] Console ready (\([0-9x]*\),.*/\1/p' | tr '\n' ' '; }
osb_sized hd VGA,xres=1920,yres=1080 &
osb_sized small VGA,xres=800,yres=600 &
wait
osb_sized odd VGA,xres=1366,yres=768 &
osb_sized fine VGA,vgamem_mb=16,xres=3840,yres=2160,refresh_rate=50000 &
wait
osb_sized silent VGA,edid=off &
osb_sized garbles VGA,xres=1920,yres=1080 -option-rom "$OSB_W/garbles.rom" &
osb_sized refuses VGA,xres=1920,yres=1080 -option-rom "$OSB_W/refuses.rom" &
wait
assert_eq "it is the one that the screen says it has" "1920x1080 1920x1080 text" \
    "$(osb_size hd)$(osb_screen "$OSB_W/size-hd.ppm" "1920 1080")"
assert_contains "and programs know how large it is" "screen [1920, 1080] [" "$(cat "$OSB_W/size-hd.log")"
assert_eq "also a small one" "800x600 800x600 " "$(osb_size small)"
assert_eq "without a mode of 1366x768 it is one of nearly the same shape" "1280x720 1280x720 " "$(osb_size odd)"
assert_eq "and the largest of its shape when the card has too little memory" "2560x1440 2560x1440 " "$(osb_size fine)"
assert_eq "a screen that says nothing gets 1024x768" "1024x768 1024x768 " "$(osb_size silent)"
assert_eq "and one whose words come damaged" "1024x768 1024x768 " "$(osb_size garbles)"
assert_eq "and one whose size the BIOS has in its list and cannot set" "1920x1080 1024x768 1024x768 " "$(osb_size refuses)"
}

# === The first program ======================================================
osb_part_first() {
section "OMG-OS: /bin/init"
osb_first > "$OSB_W/first.res"
osb_log="$OSB_W/first.log"
osb_report first 6
assert_eq "it is process 1, and only exit ends it" "$(cat tests/fixtures/os/uinit.expected)" \
    "$(tr -d '\r' < "$osb_log" | sed -n '/^\[OMG-OS\] Starting/,/^\[OMG-OS\] .bin.init has ended/{/^\[/!p}')"
osb_log="$OSB_W/first-term.log"
assert_eq "no program is left after it" "" "$(osb_shown ps | grep init | grep -v DEAD)"
assert_eq "with init=none it was not started" "" "$(grep 'Starting\|init (pid' "$OSB_W/first-none.log")"
assert_eq "no fault was the kernel's" "" \
    "$(grep -h '^\[FAULT\]\|^\[PANIC\]' "$OSB_W/first.log" "$osb_log" "$OSB_W/first-none.log")"
}

# === The terminal ===========================================================
osb_part_terminal() {
section "OMG-OS: the terminal"
osb_terminal > "$OSB_W/terminal.res"
osb_report terminal 16
assert_eq "no fault there" "" "$(grep '^\[FAULT\]\|^\[PANIC\]' "$OSB_W/terminal.log")"
}

# === Files ==================================================================
osb_part_files() {
section "OMG-OS: files"
osb_files > "$OSB_W/files.res"
osb_report files 11
mkdir -p "$OSB_W/scatter"
(cd "$OSB_W/scatter" && ../ufiles scatter > /dev/null)
assert_contains "it is in ten pieces or more" " " \
    "$("$OSB_W/image" where "$OSB_W/files.img" work/scatter 2>&1 | grep 'from block' | sed -n 10p)"
"$OSB_W/image" get "$OSB_W/files.img" work/scatter "$OSB_W/scatter/from-os"
if cmp "$OSB_W/scatter/scatter" "$OSB_W/scatter/from-os"; then
    pass "and the same as when Linux writes it"
else
    fail "and the same as when Linux writes it" "$("$OSB_W/image" ls "$OSB_W/files.img" work)"
fi
"$OSB_W/image" get "$OSB_W/files.img" work/held "$OSB_W/held"
assert_eq "shutdown saves what is in open files" "written, and never closed" "$(cat "$OSB_W/held" 2>&1)"
assert_contains "and leaves nothing wrong on the disk" ", 0 problems" "$("$OSB_W/image" check "$OSB_W/files.img" 2>&1)"
}

# === Other machines =========================================================
osb_part_machines() {
section "OMG-OS: boot on other machines"

(osb_try mem32 "32 MiB of memory" "$osb_img" -m 32M "${osb_audio[@]}") &
(osb_try mem5g "5 GiB of memory" "$osb_img" -m 5G "${osb_audio[@]}") &
(osb_memory > "$OSB_W/memory.res") &
(osb_try cpumax "a CPU with every feature QEMU has" "$osb_img" -cpu max "${osb_audio[@]}") &
(osb_try nodisk "a Q35 board, no sound card, a disk the kernel has no driver for" - -M q35 \
    -drive "if=none,id=os,format=raw,file=$osb_img" -device lsi53c895a -device scsi-hd,drive=os) &
(osb_try no8254 "a PC whose old timer chip is switched off" "$osb_img" -M pc,pit=off "${osb_audio[@]}") &
wait
for osb_m in mem32 mem5g cpumax nodisk no8254; do
    osb_check "$osb_m"
done
assert_contains "the processor's own timer is the clock there" \
    "Clock: 100 Hz from the processor's own timer" "$(cat "$OSB_W/no8254.log")"
osb_report memory 2
assert_contains "without a disk it says so" "KiB free, disk_ok=0)" "$(cat "$OSB_W/nodisk.log")"

# Four writes a second, so that each takes longer than a driver would wait that
# counts turns instead of looking at the clock.
osb_start slow "$osb_img" -snapshot -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
osb_monitor "block_set_io_throttle ide0-hd0 0 0 0 0 0 4"
osb_wait '^\[OMG-OS\] Console ready'
osb_type "write slow.txt patience"
osb_wait '^\[TERM\] Saved' && osb_type "cat slow.txt" && osb_wait '^\[TERM\] patience$'
assert_eq "a disk that takes its time is waited for" "0" "$?"
osb_stop

# A CD drive where the first disk would be, and the system on the second channel.
head -c 1048576 /dev/zero > "$OSB_W/cd.iso"
osb_start cd - -snapshot -drive if=none,id=cd,format=raw,media=cdrom,file="$OSB_W/cd.iso" \
    -device ide-cd,drive=cd,bus=ide.0,unit=0 \
    -drive if=none,id=hd,format=raw,file="$osb_img" -device ide-hd,drive=hd,bus=ide.1,unit=0,bootindex=1
osb_wait '^\[OMG-OS\] Console ready'
assert_eq "a CD drive is not taken for a disk" "0 0" \
    "$? $(grep -c '^\[OMG-OS\] Disk 0' "$OSB_LOG")"
osb_stop
}

# === SATA ===================================================================
osb_part_sata() {
section "OMG-OS: SATA disks (AHCI)"

cp "$osb_img" "$OSB_W/sata.img"
osb_start sata "$OSB_W/sata.img" -M q35 "${osb_audio[@]}" "${osb_full[@]}"
osb_wait '^\[OMG-OS\] Console ready'
osb_verdict=$(osb_result "$OSB_LOG")
case "$osb_verdict" in
    *"RESULT PASS "*" fail=0 skip=0") pass "Q35 board, self-test with nothing skipped: ${osb_verdict#*RESULT }" ;;
    *) fail "Q35 board, self-test with nothing skipped" "$osb_verdict $(osb_tail "$OSB_LOG")" ;;
esac
assert_contains "the kernel names the disk" \
    "Disk 0: SATA port 0, QEMU HARDDISK, 20 MiB, has the files" "$(cat "$OSB_LOG")"
osb_type "lsdisk"
osb_wait '^\[TERM\] SATA port 0, QEMU HARDDISK, 20 MiB, has the files$'
assert_eq "and lsdisk shows it" "0" "$?"
osb_type "write sata.txt on a sata disk"
osb_wait '^\[TERM\] Saved' && osb_type "reboot" && osb_wait '^\[OMG-OS\] Console ready' 2
assert_eq "a file is saved and the machine starts again" "0" "$?"
osb_type "cat sata.txt"
osb_wait '^\[TERM\] on a sata disk$'
assert_eq "the file is still there after the reboot" "0" "$?"
osb_stop
assert_eq "no command failed" "" "$(grep 'WARN: SATA' "$OSB_LOG")"

# The disk with the files is found behind others, and those are left alone: the
# empty disk must be as empty afterwards.
cp "$OSB_W/zero.img" "$OSB_W/empty1.img"
cp "$OSB_W/zero.img" "$OSB_W/empty2.img"
(osb_try sata-ports "a CD drive, an empty disk, then ours on port 3" - -M q35 "${osb_full[@]}" \
    -drive "if=none,id=cd,media=cdrom,format=raw,file=$OSB_W/zero.img" -device ide-cd,drive=cd,bus=ide.0 \
    -drive "if=none,id=e,format=raw,snapshot=off,file=$OSB_W/empty1.img" -device ide-hd,drive=e,bus=ide.1 \
    -drive "if=none,id=os,format=raw,file=$osb_img" -device ide-hd,drive=os,bus=ide.3,bootindex=0) &
(osb_try sata-card "an empty IDE disk, ours on a SATA card" - "${osb_full[@]}" -device ahci,id=card \
    -drive "if=ide,format=raw,snapshot=off,file=$OSB_W/empty2.img" \
    -drive "if=none,id=os,format=raw,file=$osb_img" -device ide-hd,drive=os,bus=card.2,bootindex=0) &
(osb_try sata-far "a SATA card behind a bridge on a high PCI bus" - -M q35 "${osb_full[@]}" \
    -device pxb-pcie,bus_nr=128,id=pxb,bus=pcie.0 -device pcie-root-port,bus=pxb,id=rp1,chassis=1 \
    -device ahci,bus=rp1,id=card \
    -drive "if=none,id=os,format=raw,file=$osb_img" -device ide-hd,drive=os,bus=card.0,bootindex=0) &
wait
osb_check sata-ports
assert_contains "and it is the one that is used" "SATA port 3, QEMU HARDDISK, 20 MiB, has the files" \
    "$(cat "$OSB_W/sata-ports.log")"
osb_check sata-card
assert_contains "and it is the one that is used" "SATA port 2, QEMU HARDDISK, 20 MiB, has the files" \
    "$(cat "$OSB_W/sata-card.log")"
osb_check sata-far
cmp -s "$OSB_W/zero.img" "$OSB_W/empty1.img" && cmp -s "$OSB_W/zero.img" "$OSB_W/empty2.img"
assert_eq "nothing was written to the empty disks" "0" "$?"

# Another version of the system on the first disk.
cp "$OSB_W/other.img" "$OSB_W/other1.img"
osb_try sata-two "two disks with the system on them, started from the second" - -M q35 "${osb_full[@]}" \
    -drive "if=none,id=old,format=raw,snapshot=off,file=$OSB_W/other1.img" -device ide-hd,drive=old,bus=ide.0 \
    -drive "if=none,id=os,format=raw,file=$osb_img" -device ide-hd,drive=os,bus=ide.1,bootindex=0
osb_check sata-two
assert_contains "the one it started from is used" "SATA port 1, QEMU HARDDISK, 20 MiB, has the files" \
    "$(cat "$OSB_W/sata-two.log")"
cmp -s "$OSB_W/other.img" "$OSB_W/other1.img"
assert_eq "and the other one is not written to" "0" "$?"

osb_failing sata "SATA port 0" ide-hd,drive=os,bus=ide.0

# A board on which the interrupts of the controller get lost: here because the
# kernel is changed to ask for them at a vector that nobody listens to.
mkdir -p "$OSB_W/deaf"
cp "$OSB_W/build_os" "$OSB_W/deaf/build_os"
cp -r tools/os/kernel tools/os/efi "$OSB_W/deaf/"
# It only misses one when a command takes a while, which on a fast disk is too seldom to
# count on. So here it never looks before it waits.
sed -e 's/MSI_FIRST + msi_count)$/MSI_FIRST + 14)/' -e 's/^alloc MSI_LOOK_US .*/alloc MSI_LOOK_US := 0/' \
    tools/os/kernel/msi.omg > "$OSB_W/deaf/kernel/msi.omg"
assert_eq "the kernel is changed in two places" "2" "$(diff tools/os/kernel/msi.omg "$OSB_W/deaf/kernel/msi.omg" | grep -c '^>')"
osb_build=$("$OSB_W/deaf/build_os" "$OSB_W/deaf" 2>&1)
osb_start deaf - -M q35 -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
    -drive "if=none,id=os,format=raw,file=$OSB_W/deaf.img" -device ide-hd,drive=os,bus=ide.0
osb_wait '^\[OMG-OS\] Console ready'
assert_contains "when interrupts get lost the self-test says so" "FAIL disk-irq" "$(cat "$OSB_LOG")"
assert_contains "and the driver goes on without them" "get lost, going on without" "$(cat "$OSB_LOG")"
osb_type "write deaf.txt can you hear me"
osb_wait '^\[TERM\] Saved' && osb_type "cat deaf.txt" && osb_wait '^\[TERM\] can you hear me$'
assert_eq "files are saved and read all the same" "0" "$?"
osb_stop
}

# === NVMe ===================================================================
osb_part_nvme() {
section "OMG-OS: NVMe disks"

# QEMU can tell when a disk is told that the power is about to go. Not every
# build of it can.
osb_goodbye=()
if "$OSB_QEMU" -trace help 2>/dev/null | grep -q '^pci_nvme_mmio_shutdown_set$'; then
    osb_goodbye=(-trace pci_nvme_mmio_shutdown_set)
fi
cp "$osb_img" "$OSB_W/nvme.img"
osb_start nvme - -M q35 "${osb_audio[@]}" "${osb_full[@]}" "${osb_goodbye[@]}" \
    -drive "if=none,id=os,format=raw,file=$OSB_W/nvme.img" -device nvme,serial=1,drive=os
osb_wait '^\[OMG-OS\] Console ready'
osb_verdict=$(osb_result "$OSB_LOG")
case "$osb_verdict" in
    *"RESULT PASS "*" fail=0 skip=0") pass "self-test with nothing skipped: ${osb_verdict#*RESULT }" ;;
    *) fail "self-test with nothing skipped" "$osb_verdict $(osb_tail "$OSB_LOG")" ;;
esac
assert_contains "the kernel names the disk" \
    "Disk 0: NVMe 0, QEMU NVMe Ctrl, 20 MiB, has the files" "$(cat "$OSB_LOG")"
osb_type "write nvme.txt on an nvme disk"
osb_wait '^\[TERM\] Saved' && osb_type "reboot" && osb_wait '^\[OMG-OS\] Console ready' 2
assert_eq "a file is saved and the machine starts again" "0" "$?"
if [ "${#osb_goodbye[@]}" -gt 0 ]; then
    assert_eq "the disk was told before the restart" "1" "$(grep -c 'shutdown bit set' "$OSB_W/nvme.out")"
else
    echo "  (skipped: this QEMU does not say whether the disk was told before the restart)"
fi
osb_type "cat nvme.txt"
osb_wait '^\[TERM\] on an nvme disk$'
assert_eq "the file is still there after the reboot" "0" "$?"
osb_stop
assert_eq "no command failed but the one of disk-restart, in each boot" "2 0" \
    "$(grep -c 'WARN: NVMe 0: command 0x2 at sector 0 was not answered' "$OSB_LOG") $(grep 'WARN: NVMe' "$OSB_LOG" | grep -vc 'at sector 0 was not answered')"

# Three controllers: an empty disk, ours on one that takes 8 KiB at a time, and one with
# an empty disk of 4096-byte sectors, one with bytes for checksums, which we cannot use,
# and another empty one.
cp "$OSB_W/zero.img" "$OSB_W/empty3.img"
cp "$OSB_W/zero.img" "$OSB_W/empty4.img"
cp "$OSB_W/zero.img" "$OSB_W/empty5.img"
cp "$OSB_W/zero.img" "$OSB_W/empty9.img"
(osb_try nvme-many "ours on the second of three controllers" - "${osb_full[@]}" \
    -drive "if=none,id=e3,format=raw,snapshot=off,file=$OSB_W/empty3.img" -device nvme,serial=1,drive=e3 \
    -drive "if=none,id=os,format=raw,file=$osb_img" -device nvme,serial=2,drive=os,mdts=1,bootindex=0 \
    -device nvme,serial=3,id=third \
    -drive "if=none,id=e4,format=raw,snapshot=off,file=$OSB_W/empty4.img" \
    -device nvme-ns,bus=third,nsid=3,drive=e4,logical_block_size=4096,physical_block_size=4096 \
    -drive "if=none,id=e6,format=raw,snapshot=off,file=$OSB_W/empty9.img" -device nvme-ns,bus=third,nsid=5,drive=e6,ms=8 \
    -drive "if=none,id=e5,format=raw,snapshot=off,file=$OSB_W/empty5.img" -device nvme-ns,bus=third,nsid=7,drive=e5) &
# With this much memory the BIOS puts the registers of an NVMe controller above
# 4 GiB, and cannot start from it itself. So start from a SATA disk, one without
# a file system.
cp "$osb_img" "$OSB_W/startonly.img"
dd if=/dev/zero of="$OSB_W/startonly.img" bs=512 seek=4096 count=1 conv=notrunc 2>/dev/null
(osb_try nvme-high "registers above 4 GiB" - -M q35 -m 5G "${osb_full[@]}" \
    -drive "if=none,id=start,format=raw,file=$OSB_W/startonly.img" -device ide-hd,drive=start,bus=ide.0,bootindex=0 \
    -drive "if=none,id=os,format=raw,file=$osb_img" -device nvme,serial=1,drive=os) &
wait
osb_check nvme-high
assert_contains "and the files are on that disk" "NVMe 0, QEMU NVMe Ctrl, 20 MiB, has the files" \
    "$(cat "$OSB_W/nvme-high.log")"
osb_check nvme-many
osb_seen="$(grep '\] Disk [0-9]\|WARN: NVMe' "$OSB_W/nvme-many.log" | tr -d '\r')"
assert_contains "and it is the one that is used" "NVMe 1, QEMU NVMe Ctrl, 20 MiB, has the files" "$osb_seen"
assert_contains "every disk of a controller is found" "NVMe 2 namespace 7, QEMU NVMe Ctrl, 16 MiB" "$osb_seen"
assert_contains "also one with 4096-byte sectors" "NVMe 2 namespace 3, QEMU NVMe Ctrl, 16 MiB" "$osb_seen"
assert_contains "one with sectors of another kind is refused" "NVMe 2: disk ignored, its sectors are neither 512 nor 4096 bytes" "$osb_seen"
cmp -s "$OSB_W/zero.img" "$OSB_W/empty3.img" && cmp -s "$OSB_W/zero.img" "$OSB_W/empty4.img" \
    && cmp -s "$OSB_W/zero.img" "$OSB_W/empty5.img" && cmp -s "$OSB_W/zero.img" "$OSB_W/empty9.img"
assert_eq "nothing was written to the others" "0" "$?"

osb_failing nvme "NVMe 0" nvme,serial=1,drive=os
}

# === Virtio =================================================================
osb_part_virtio() {
section "OMG-OS: the disks of virtual machines (virtio)"

cp "$osb_img" "$OSB_W/virtio.img"
osb_start virtio - "${osb_audio[@]}" "${osb_full[@]}" \
    -drive "if=none,id=os,format=raw,file=$OSB_W/virtio.img" -device virtio-blk-pci,serial=SYSTEM,drive=os -device virtio-rng-pci
osb_wait '^\[OMG-OS\] Console ready'
osb_verdict=$(osb_result "$OSB_LOG")
case "$osb_verdict" in
    *"RESULT PASS "*" fail=0 skip=0") pass "self-test with nothing skipped: ${osb_verdict#*RESULT }" ;;
    *) fail "self-test with nothing skipped" "$osb_verdict $(osb_tail "$OSB_LOG")" ;;
esac
assert_contains "the kernel names the disk" "Disk 0: Virtio 0, SYSTEM, 20 MiB, has the files" "$(cat "$OSB_LOG")"
assert_contains "and takes random numbers from the host" "Random numbers: 64 bytes from the host" "$(cat "$OSB_LOG")"
osb_type "write virtio.txt on a virtio disk"
osb_wait '^\[TERM\] Saved' && osb_type "reboot" && osb_wait '^\[OMG-OS\] Console ready' 2
assert_eq "a file is saved and the machine starts again" "0" "$?"
osb_type "cat virtio.txt"
osb_wait '^\[TERM\] on a virtio disk$'
assert_eq "the file is still there after the reboot" "0" "$?"
osb_type "lsdisk"
osb_wait '^\[TERM\]     vda1, 14 MiB, OMGFS, at /$'
assert_eq "it is called as on Linux" "0" "$?"
osb_stop
assert_eq "no command failed but the one of disk-restart, in each boot" "2 0" \
    "$(grep -c 'WARN: Virtio 0: command 0x0 at sector 0 was not answered' "$OSB_LOG") $(grep 'WARN: Virtio' "$OSB_LOG" | grep -vc 'at sector 0 was not answered')"

# An empty disk that speaks the dialect of the standard only, ours, which speaks only the
# older one, and one with 4096-byte sectors.
cp "$OSB_W/zero.img" "$OSB_W/empty6.img"
cp "$OSB_W/zero.img" "$OSB_W/empty7.img"
(osb_try virtio-many "ours is the second of three, and an old one" - -smp 2 "${osb_full[@]}" \
    -drive "if=none,id=e6,format=raw,snapshot=off,file=$OSB_W/empty6.img" -device virtio-blk-pci,disable-legacy=on,drive=e6 \
    -drive "if=none,id=os,format=raw,file=$osb_img" -device virtio-blk-pci,disable-modern=on,drive=os,bootindex=0 \
    -drive "if=none,id=e7,format=raw,snapshot=off,file=$OSB_W/empty7.img" \
    -device virtio-blk-pci,drive=e7,logical_block_size=4096,physical_block_size=4096) &
(osb_try virtio-quiet "one that cannot interrupt by message" - "${osb_full[@]}" \
    -drive "if=none,id=os,format=raw,file=$osb_img" -device virtio-blk-pci,vectors=0,drive=os) &
wait
osb_check virtio-many
osb_seen="$(grep '\] Disk [0-9]\|WARN: Virtio' "$OSB_W/virtio-many.log" | tr -d '\r')"
assert_contains "and it is the one that is used" "Disk 1: Virtio 1, 20 MiB, has the files" "$osb_seen"
assert_contains "one with 4096-byte sectors is found too" "Disk 2: Virtio 2, 16 MiB" "$osb_seen"
osb_check virtio-quiet
cmp -s "$OSB_W/zero.img" "$OSB_W/empty6.img" && cmp -s "$OSB_W/zero.img" "$OSB_W/empty7.img"
assert_eq "nothing was written to the others" "0" "$?"

osb_failing virtio "Virtio 0" virtio-blk-pci,drive=os
}

# === Virtio SCSI ============================================================
osb_part_vscsi() {
section "OMG-OS: disks at a virtio SCSI controller"

# As Proxmox builds a machine: the controller is behind a PCI bridge.
cp "$osb_img" "$OSB_W/vscsi.img"
cp "$OSB_W/zero.img" "$OSB_W/empty8.img"
osb_start vscsi - "${osb_audio[@]}" "${osb_full[@]}" \
    -device pci-bridge,id=pci.3,chassis_nr=3,addr=0x15 -device virtio-scsi-pci,id=scsi,bus=pci.3,addr=0x1 \
    -drive "if=none,id=os,format=raw,file=$OSB_W/vscsi.img" -device scsi-hd,bus=scsi.0,scsi-id=2,lun=1,drive=os,bootindex=1 \
    -drive "if=none,id=e8,format=raw,snapshot=off,file=$OSB_W/empty8.img" -device scsi-hd,bus=scsi.0,scsi-id=2,lun=300,drive=e8 \
    -drive "if=none,id=cd,format=raw,media=cdrom,file=$OSB_W/zero.img" -device scsi-cd,bus=scsi.0,scsi-id=7,drive=cd
osb_wait '^\[OMG-OS\] Console ready'
osb_verdict=$(osb_result "$OSB_LOG")
case "$osb_verdict" in
    *"RESULT PASS "*" fail=0 skip=0") pass "self-test with nothing skipped: ${osb_verdict#*RESULT }" ;;
    *) fail "self-test with nothing skipped" "$osb_verdict $(osb_tail "$OSB_LOG")" ;;
esac
osb_seen="$(grep '\] Disk [0-9]' "$OSB_LOG" | tr -d '\r')"
assert_contains "the disk with the files is found" "Virtio 0 SCSI 2:1, QEMU QEMU HARDDISK, 20 MiB, has the files" "$osb_seen"
assert_contains "and one with a high number" "Virtio 0 SCSI 2:300, QEMU QEMU HARDDISK, " "$osb_seen"
assert_eq "a CD drive is not a disk" "2" "$(printf '%s\n' "$osb_seen" | wc -l)"
osb_monitor "block_resize os 40M"
osb_type "write scsi.txt on a scsi disk"
osb_wait '^\[TERM\] Saved'
assert_eq "a file is saved after the disk was made larger" "0" "$?"
osb_wait 'WARN: Virtio 0: command .* came after a change to the disk'
assert_eq "which the disk says once" "0" "$?"
osb_type "reboot"
osb_wait '^\[OMG-OS\] Console ready' 2
assert_eq "the machine starts again" "0" "$?"
osb_type "cat scsi.txt"
osb_wait '^\[TERM\] on a scsi disk$'
assert_eq "the file is still there after the reboot" "0" "$?"
osb_stop
cmp -s "$OSB_W/zero.img" "$OSB_W/empty8.img"
assert_eq "nothing was written to the other disk" "0" "$?"

osb_try vscsi-old "the older dialect, and four processor cores" - -smp 4 "${osb_full[@]}" \
    -device virtio-scsi-pci,disable-modern=on \
    -drive "if=none,id=os,format=raw,file=$osb_img" -device scsi-hd,drive=os
osb_check vscsi-old

osb_failing vscsi "Virtio 0" scsi-hd,drive=os -device virtio-scsi-pci
}

# === USB ====================================================================
osb_part_usb() {
section "OMG-OS: USB keyboards and mice"

# Without the old keyboard controller, everything typed comes in through USB.
osb_start usb - -M q35,i8042=off -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
    -device qemu-xhci,id=usb -device usb-hub,bus=usb.0,port=1 \
    -device usb-kbd,id=kbd,bus=usb.0,port=1.2 -device usb-mouse,bus=usb.0,port=2 \
    -drive "if=none,id=os,format=raw,snapshot=on,file=$osb_img" -device ide-hd,drive=os
osb_wait '^\[OMG-OS\] USB 0 port .*: QEMU USB Mouse (0627:0001), mouse$' \
    && osb_wait '^\[OMG-OS\] USB 0 port .*\.2: QEMU USB Keyboard (0627:0001), keyboard$'
assert_eq "a mouse and a keyboard behind a hub are found" "0" "$?"
osb_wait '^\[OMG-OS\] Console ready'
osb_type "echo 42"
osb_wait '^\[TERM\] 42$'
assert_eq "a command typed on the USB keyboard runs" "0" "$?"
osb_monitor "sendkey a 1000"
sleep 1.2
osb_type ""
osb_wait '^\[TERM\] omg@bare:/\$ aaaaa*$'
assert_eq "a key that is held down repeats" "0" "$?"
osb_monitor "mouse_move 100 -84"
sleep 0.3
osb_type "lsusb"
osb_wait '^\[TERM\] The pointer is at 612, 300$'
assert_eq "the pointer goes where the mouse does" "0" "$?"
osb_wait '^\[TERM\] USB 0 port .*, hub$' && osb_wait '^\[TERM\] USB 0 port .*, mouse$' \
    && osb_wait '^\[TERM\] USB 0 port .*, keyboard$'
assert_eq "and lsusb shows all three" "0" "$?"
osb_monitor "device_del kbd"
osb_wait 'keyboard unplugged$'
osb_plug "usb-kbd,bus=usb.0,port=3"
osb_wait '^\[OMG-OS\] USB 0 port .*, keyboard$' 2
osb_type "echo 54"
osb_wait '^\[TERM\] 54$'
assert_eq "another keyboard can be plugged in instead" "0" "$?"
osb_stop

# A tablet, which virtual machines have for a mouse, says where the pointer is. So
# must the device file: whoever opens it does not know where the pointer was. Only
# the other language of QEMU's monitor (QMP) can move one.
mkfifo "$OSB_W/qmp.in" "$OSB_W/qmp.out"
cat "$OSB_W/qmp.out" > "$OSB_W/qmp.log" &
osb_start tablet "$OSB_W/spawn.img" -snapshot -device qemu-xhci,id=usb -device usb-tablet,bus=usb.0 \
    -chardev "pipe,id=qmp,path=$OSB_W/qmp" -mon chardev=qmp,mode=control \
    -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
exec 8> "$OSB_W/qmp.in"
osb_tablet() {
    local event events=""
    for event in "$@"; do
        case "$event" in
            x* | y*) event="{\"type\": \"abs\", \"data\": {\"axis\": \"${event%%[0-9]*}\", \"value\": ${event#?}}}" ;;
            *) event="{\"type\": \"btn\", \"data\": {\"button\": \"left\", \"down\": $event}}" ;;
        esac
        events="$events${events:+, }$event"
    done
    echo "{\"execute\": \"input-send-event\", \"arguments\": {\"events\": [$events]}}" >&8
}
echo '{"execute": "qmp_capabilities"}' >&8
osb_wait '^\[OMG-OS\] USB 0 port .*, mouse$' && osb_wait '^\[OMG-OS\] Console ready'
osb_tablet x8192 y24576
sleep 0.3
osb_type "lsusb"
osb_wait '^\[TERM\] The pointer is at 256, 575$'
assert_eq "a tablet's pointer is where it says" "0" "$?"
osb_type "uscreen place"
osb_wait '^\[TERM\] ready for the mouse$'
osb_tablet true
osb_wait '^\[TERM\] mouse 1 272 1$'
osb_tablet x100 y32767
osb_wait '^\[TERM\] mouse 3 0 100$'
osb_tablet false
osb_wait '^\[TERM\] mouse 1 272 0$'
assert_eq "it is told the place, also when that has not changed" \
    "3 0 8192,3 1 24576,1 272 1,3 0 100,3 1 32767,3 0 100,3 1 32767,1 272 0," \
    "$(sed -n 's/^\[TERM\] mouse //p' "$OSB_LOG" | tr '\n' ',')"
exec 8>&-
osb_stop
}

# === Older USB controllers ==================================================
#
# EHCI for fast devices, with UHCI (Intel) or OHCI (AMD) beside it for slow ones. What
# QEMU does not have, a hub that translates for slow devices, is in tests/os/usb_old.omg.
osb_part_oldusb() {
section "OMG-OS: USB controllers from before xHCI"
local intel="-device ich9-usb-ehci1,id=usb,addr=1d.7,multifunction=on"
intel="$intel -device ich9-usb-uhci1,masterbus=usb.0,firstport=0,addr=1d.0,multifunction=on"
intel="$intel -device ich9-usb-uhci2,masterbus=usb.0,firstport=2,addr=1d.1"
local stick="if=none,id=os,format=raw,snapshot=on,file=$osb_img"

(
    osb_start old-full - -M q35 "${osb_audio[@]}" "${osb_full[@]}" -device usb-ehci,id=usb \
        -drive "$stick" -device usb-storage,drive=os,bus=usb.0
    osb_wait '^\[OMG-OS\] Console ready'
    osb_stop
) &
if [ -n "$osb_ovmf" ]; then
    (
        # shellcheck disable=SC2086
        osb_start old-uefi - -M q35,i8042=off -smp 4 -bios "$osb_ovmf" $intel -device usb-ehci,id=more \
            -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
            -drive "$stick" -device usb-storage,drive=os,bus=usb.0,port=1 \
            -device usb-kbd,usb_version=1,bus=usb.0,port=2 -device usb-mouse,usb_version=1,bus=usb.0,port=3
        osb_wait '^\[OMG-OS\] Console ready' && osb_wait '^\[OMG-OS\] USB .* keyboard$' \
            && osb_wait '^\[OMG-OS\] USB .* mouse$' && osb_type "echo 42" && osb_wait '^\[TERM\] 42$'
        echo "$?" > "$OSB_W/old-uefi.res"
        osb_stop
    ) &
fi

cp "$osb_img" "$OSB_W/old-usb.img"
osb_start old-usb - -M q35,i8042=off -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
    -device usb-ehci,id=usb -device pci-ohci,id=slow \
    -blockdev "driver=raw,node-name=stick,file.driver=file,file.locking=off,file.filename=$OSB_W/old-usb.img" \
    -blockdev "driver=raw,node-name=again,file.driver=file,file.locking=off,file.filename=$OSB_W/old-usb.img" \
    -device usb-storage,id=st1,drive=stick,bus=usb.0 -device usb-hub,bus=slow.0,port=1 \
    -device usb-kbd,id=kbd,bus=slow.0,port=1.2 -device usb-mouse,bus=slow.0,port=2
osb_wait '^\[OMG-OS\] Console ready' && osb_wait '^\[OMG-OS\] USB .* keyboard$' \
    && osb_type "write old.txt on a stick" && osb_wait '^\[TERM\] Saved' \
    && osb_type "reboot" && osb_wait '^\[OMG-OS\] Console ready' 2 && osb_wait '^\[OMG-OS\] USB .* keyboard$' 2 \
    && osb_type "cat old.txt" && osb_wait '^\[TERM\] on a stick$'
assert_eq "started from a stick, with a keyboard behind a hub: a file outlasts a restart" "0" "$?"
osb_monitor "device_del kbd"
osb_wait 'keyboard unplugged$'
osb_plug "usb-kbd,bus=slow.0,port=1.3"
osb_wait '^\[OMG-OS\] USB .*, keyboard$' 3 && osb_type "echo 54" && osb_wait '^\[TERM\] 54$'
assert_eq "another keyboard can be plugged in instead" "0" "$?"
osb_monitor "device_del st1"
osb_wait 'disk unplugged$'
osb_type "write lost.txt gone"
osb_wait '^\[TERM\] Error writing'
assert_eq "without the stick nothing is reported as saved" "0" "$?"
osb_plug "usb-storage,id=st2,drive=again,bus=usb.0"
osb_wait '^\[TERM\] The files on the USB disk can be used now' && osb_type "write back.txt again" \
    && osb_wait '^\[TERM\] Saved' 2
assert_eq "and plugged in again it can be written to" "0" "$?"
osb_stop

wait
osb_verdict=$(osb_result "$OSB_W/old-full.log")
case "$osb_verdict" in
    # These controllers have no interrupt here, so nobody can see one of the disk.
    *"RESULT PASS "*" fail=0 skip=1") pass "a stick on EHCI, self-test with all but the disk's interrupt: ${osb_verdict#*RESULT }" ;;
    *) fail "a stick on EHCI, self-test with all but the disk's interrupt" "$osb_verdict $(osb_tail "$OSB_W/old-full.log")" ;;
esac
if [ -n "$osb_ovmf" ]; then
    assert_eq "started by UEFI from there, with a slow keyboard that EHCI hands on to UHCI" "0" "$(cat "$OSB_W/old-uefi.res")"
fi
assert_eq "nothing else went wrong" "" "$(grep -h 'PANIC\|BUG' "$OSB_W"/old-u*.log)"
}

# === USB sticks =============================================================
osb_part_sticks() {
section "OMG-OS: USB sticks"

# The same file is there twice, to be plugged in again: the self-test cuts off
# commands, and after that QEMU can keep a stick that was unplugged, and its node.
cp "$osb_img" "$OSB_W/stick.img"
cp "$OSB_W/other.img" "$OSB_W/other2.img"
cp "$OSB_W/zero.img" "$OSB_W/empty-stick.img"
osb_start stick - -M q35 "${osb_audio[@]}" "${osb_full[@]}" -device qemu-xhci,id=usb \
    -blockdev "driver=raw,node-name=stick,file.driver=file,file.locking=off,file.filename=$OSB_W/stick.img" \
    -blockdev "driver=raw,node-name=again,file.driver=file,file.locking=off,file.filename=$OSB_W/stick.img" \
    -blockdev "driver=raw,node-name=empty,file.driver=file,file.filename=$OSB_W/empty-stick.img" \
    -device usb-storage,id=st1,drive=stick,bus=usb.0,bootindex=0 \
    -drive "if=none,id=old,format=raw,snapshot=off,file=$OSB_W/other2.img" -device ide-hd,drive=old,bus=ide.0
osb_wait '^\[OMG-OS\] Console ready'
osb_verdict=$(osb_result "$OSB_LOG")
case "$osb_verdict" in
    *"RESULT PASS "*" fail=0 skip=0") pass "started from a stick, self-test with nothing skipped: ${osb_verdict#*RESULT }" ;;
    *) fail "started from a stick, self-test with nothing skipped" "$osb_verdict $(osb_tail "$OSB_LOG")" ;;
esac
osb_type "write stick.txt on a stick"
osb_wait '^\[TERM\] Saved' && osb_type "reboot" && osb_wait '^\[OMG-OS\] Console ready' 2
assert_eq "a file is saved and the machine starts again" "0" "$?"
osb_monitor "device_del st1"
osb_wait 'disk unplugged$'
osb_plug "usb-storage,id=other,drive=empty,bus=usb.0"
osb_wait '^\[OMG-OS\] USB .*, disk$' 3
osb_type "write lost.txt gone"
osb_wait '^\[TERM\] Error writing'
assert_eq "without the stick nothing is reported as saved" "0" "$?"
osb_plug "usb-storage,id=st2,drive=again,bus=usb.0"
osb_wait '^\[TERM\] The files on the USB disk can be used now' && osb_type "cat stick.txt" \
    && osb_wait '^\[TERM\] on a stick$'
assert_eq "plugged in again, its files are there" "0" "$?"
osb_type "write back.txt and it can be written to"
osb_wait '^\[TERM\] Saved' 2
assert_eq "and new ones are saved" "0" "$?"
osb_stop
cmp -s "$OSB_W/other.img" "$OSB_W/other2.img" && cmp -s "$OSB_W/zero.img" "$OSB_W/empty-stick.img"
assert_eq "nothing was written to an empty stick or to an older system on a SATA disk" "0" "$?"

# A card reader. What is saved must not end up on whatever card is in it now.
cp "$osb_img" "$OSB_W/card.img"
cp "$OSB_W/zero.img" "$OSB_W/empty-card.img"
osb_start card - -M q35 "${osb_full[@]}" -device qemu-xhci,id=usb -device usb-bot,id=reader,bus=usb.0 \
    -drive "if=none,id=card,format=raw,file=$OSB_W/card.img" \
    -device scsi-hd,removable=on,drive=card,bus=reader.0,scsi-id=0,lun=0
osb_wait '^\[OMG-OS\] Console ready'
osb_monitor "change card $OSB_W/empty-card.img raw"
osb_type "write lost.txt gone"
osb_wait '^\[TERM\] Error writing'
assert_eq "with another card in the reader nothing is reported as saved" "0" "$?"
sleep 4             # by then that card is known, and nobody reads from it
osb_monitor "eject card"
osb_type "write lost.txt gone"
osb_wait '^\[TERM\] Error writing' 2
osb_monitor "change card $OSB_W/card.img raw"
osb_wait '^\[TERM\] The files on the USB disk can be used now' && osb_type "write card.txt back again" \
    && osb_wait '^\[TERM\] Saved'
assert_eq "with the old card files are saved again" "0" "$?"
osb_stop
cmp -s "$OSB_W/zero.img" "$OSB_W/empty-card.img"
assert_eq "and nothing was written to the other one" "0" "$?"

osb_failing stick "USB port 1" usb-storage,drive=os,bus=usb.0,port=1 -device qemu-xhci,id=usb
}

# === Disks that take several commands at a time =============================
#
# QEMU has such a disk (UASP). Its BIOS cannot start from there, so the kernel comes from
# another one, which has no files. What such a disk can do wrong is in tests/os/usb_uas.omg.
osb_part_uasp() {
section "OMG-OS: USB disks that take several commands at a time"
cp "$osb_img" "$OSB_W/uasp.img"
cp "$osb_img" "$OSB_W/kernel.img"
dd if=/dev/zero of="$OSB_W/kernel.img" bs=512 seek=4096 count=28672 conv=notrunc status=none
local uas=(-device qemu-xhci,id=usb -device usb-uas,id=uas,bus=usb.0,port=1
    -drive "if=none,id=kernel,format=raw,snapshot=on,file=$OSB_W/kernel.img" -device ide-hd,drive=kernel,bus=ide.0,bootindex=0)
osb_start uasp - -M q35 -smp 2 "${osb_audio[@]}" "${osb_full[@]}" "${uas[@]}" \
    -blockdev "driver=raw,node-name=disk,file.driver=file,file.locking=off,file.filename=$OSB_W/uasp.img" \
    -blockdev "driver=raw,node-name=again,file.driver=file,file.locking=off,file.filename=$OSB_W/uasp.img" \
    -device scsi-hd,id=hd1,bus=uas.0,drive=disk
osb_wait '^\[OMG-OS\] Console ready'
osb_verdict=$(osb_result "$OSB_LOG")
case "$osb_verdict" in
    *"RESULT PASS "*" fail=0 skip=0") pass "its files are there, self-test with nothing skipped: ${osb_verdict#*RESULT }" ;;
    *) fail "its files are there, self-test with nothing skipped" "$osb_verdict $(osb_tail "$OSB_LOG")" ;;
esac
osb_type "write disk.txt on a disk"
osb_wait '^\[TERM\] Saved' && osb_type "reboot" && osb_wait '^\[OMG-OS\] Console ready' 2 \
    && osb_type "cat disk.txt" && osb_wait '^\[TERM\] on a disk$'
assert_eq "a file outlasts a restart" "0" "$?"
osb_monitor "device_del uas"
osb_wait 'disk unplugged$'
osb_type "write lost.txt gone"
osb_wait '^\[TERM\] Error writing'
assert_eq "without the disk nothing is reported as saved" "0" "$?"
osb_plug "usb-uas,id=uas2,bus=usb.0,port=2" && osb_plug "scsi-hd,id=hd2,bus=uas2.0,drive=again" \
    && osb_ask "qom-set /machine/peripheral/uas2 attached true"
osb_wait '^\[TERM\] The files on the USB disk can be used now' && osb_type "write back.txt again" \
    && osb_wait '^\[TERM\] Saved' 2
assert_eq "and plugged in again it can be written to" "0" "$?"
osb_stop
assert_eq "it was not needed to do without UASP" "" "$(grep 'without UASP\|PANIC\|BUG' "$OSB_LOG")"
assert_contains "nothing is wrong with its files" ", 0 problems" "$("$OSB_W/image" check "$OSB_W/uasp.img")"

osb_failing uasp "USB port 1" scsi-hd,bus=uas.0,drive=os "${uas[@]}"

# The disk of tests/fixtures/os/liar.omg knows the older way too, as real ones do. The first
# does everything right, the second one falls silent while a file is copied, and the last one
# never says anything, so that it is the older way from the second try on.
if ! "$OSB_QEMU" -device help 2>/dev/null | grep -q '"usb-redir"'; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "QEMU has usb-redir" "OMG_OS_REQUIRE_QEMU is set and this QEMU cannot do that"
    else
        echo "  (skipped: this QEMU has no usb-redir)"
    fi
    return
fi
local liar="$OSB_W/uasp-liar" files="$OSB_W/uasp-files.img" how pid
assert_contains "a disk with both ways builds" "built" "$("$OMG_NATIVE" --build tests/fixtures/os/liar.omg "$liar" 2>&1)"
"$OMG_NATIVE" tests/fixtures/os/omgfs-disk.omg "$files" 1024 "$OSB_W/uasp-large" >/dev/null
for how in uasp uaspdead uaspnever; do
    (
        cp "$osb_img" "$OSB_W/both-$how.img"
        osb_start "both-$how" "$OSB_W/both-$how.img" -M q35 -device qemu-xhci,id=usb \
            -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
            -chardev "socket,id=liar,path=$OSB_W/$how.sock,server=on,wait=off" -device usb-redir,chardev=liar,bus=usb.0
        osb_wait '^\[OMG-OS\] Console ready'
        timeout $((OSB_TIMEOUT * 4)) "$liar" "$OSB_W/$how.sock" "$files" 1500 "$how" > "$OSB_W/$how.txt" 2>&1 &
        pid=$!
        osb_wait '^\[TERM\] sdb, .* is at /media/sdb$' && osb_type "cp /media/sdb/docs/large copy" \
            && osb_wait '^\[TERM\] Copied' && osb_type "shutdown" && osb_gone
        osb_stop
        kill "$pid" 2>/dev/null
        wait "$pid" 2>/dev/null
    ) &
done
wait
for how in uasp uaspdead uaspnever; do
    "$OSB_W/image" get "$OSB_W/both-$how.img" copy "$OSB_W/$how.copy" >/dev/null
    cmp "$OSB_W/uasp-large" "$OSB_W/$how.copy"
    assert_eq "$how: a file is copied from there" "0" "$?"
    assert_contains "$how: and the disk was asked to use UASP" "setting 1" "$(cat "$OSB_W/$how.txt")"
done
assert_eq "only the one that falls silent goes on without UASP" "$OSB_W/both-uaspdead.log" \
    "$(grep -l 'the disk goes on without UASP' "$OSB_W"/both-*.log)"
assert_eq "nothing else went wrong" "" "$(grep -h 'PANIC\|BUG' "$OSB_W"/both-*.log)"
}

# === A stick that lies ======================================================
#
# tests/fixtures/os/liar.omg is the stick, which QEMU only passes on. One after the
# other is plugged in, each with its own way of being wrong. After that a stick that
# does everything right has to work, and the machine must be well.
osb_part_liar() {
section "OMG-OS: USB sticks that lie"
if ! "$OSB_QEMU" -device help 2>/dev/null | grep -q '"usb-redir"'; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "QEMU has usb-redir" "OMG_OS_REQUIRE_QEMU is set and this QEMU cannot do that"
    else
        echo "  (skipped: this QEMU has no usb-redir)"
    fi
    return
fi
local liar="$OSB_W/liar" img="$OSB_W/liar.img" pid
assert_contains "the stick builds" "built" "$("$OMG_NATIVE" --build tests/fixtures/os/liar.omg "$liar" 2>&1)"
"$OMG_NATIVE" tests/fixtures/os/omgfs-disk.omg "$img" 1024 >/dev/null
osb_start liar "$osb_img" -snapshot -M q35 -device qemu-xhci,id=usb \
    -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
    -chardev "socket,id=liar,path=$OSB_W/liar.sock,server=on,wait=off" -device usb-redir,chardev=liar,bus=usb.0
osb_wait '^\[OMG-OS\] Console ready'
timeout $((OSB_TIMEOUT * 10)) "$liar" "$OSB_W/liar.sock" "$img" 1500 descriptors endpoints answers short long \
    stall errors silent size attention gone mixed:3 mixed:8 mixed:21 honest > "$OSB_W/liar.txt" 2>&1 &
pid=$!
# Only the last one stays, and it can take a while until it is its turn.
osb_says "honest: plugged in" "$OSB_W/liar.txt"
assert_eq "one after the other is plugged in" "0" "$?"
# Plugged in is not mounted yet: until then nobody finds the file.
local tries
for ((tries = 0; tries < OSB_TIMEOUT / 4; tries++)); do
    osb_type "cat /media/sdb/hello.txt"
    sleep 4
    grep -q '^\[TERM\] hello from a stick$' "$OSB_LOG" && break
done
osb_wait '^\[TERM\] hello from a stick$'
assert_eq "after them, one that does not lie can be read" "0" "$?"
kill "$pid" 2>/dev/null
wait "$pid" 2>/dev/null

# It is right at first and then does not react any more. While the kernel waits for it
# nobody gets a file, so it may not wait for long.
osb_wait '^\[OMG-OS\] /media/sdb was pulled out'
timeout $((OSB_TIMEOUT * 10)) "$liar" "$OSB_W/liar.sock" "$img" 1500 dead > "$OSB_W/dead.txt" 2>&1 &
pid=$!
osb_says "dead: plugged in" "$OSB_W/dead.txt"
sleep 3
osb_type "cp /media/sdb/docs/large copy"
osb_type "write alive.txt still here"
osb_wait 'the disk does not answer any more$' && osb_wait '^\[TERM\] Saved'
assert_eq "a stick that does not react any more is given up, and the rest goes on" "0" "$?"
kill "$pid" 2>/dev/null
wait "$pid" 2>/dev/null
osb_stop
assert_eq "nothing else went wrong" "" "$(grep 'PANIC\|BUG' "$OSB_LOG")"
}

# === Disks from other systems ===============================================
osb_part_fat() {
section "OMG-OS: disks made on Linux"
export PATH="$PATH:/usr/sbin:/sbin" LC_ALL=C.UTF-8 MTOOLS_SKIP_CHECK=1
if ! command -v mkfs.fat >/dev/null || ! command -v mcopy >/dev/null || ! command -v sfdisk >/dev/null; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "dosfstools, mtools and fdisk are installed" "OMG_OS_REQUIRE_QEMU is set and one of them is not there"
    else
        echo "  (skipped: dosfstools, mtools or fdisk is not installed)"
    fi
    return
fi

# A stick with one FAT32 partition, and a disk with GPT, whose second partition
# is FAT16. Both have files from here.
osb_d="$OSB_W/fat"
mkdir -p "$osb_d/linux/Some Folder" "$osb_d/stick" "$osb_d/disk"
echo "hello from Linux" > "$osb_d/linux/hello.txt"
echo "a line from Linux" > "$osb_d/from-linux.txt"
cp "$osb_d/linux/hello.txt" "$osb_d/linux/Some Folder/A long name for a text.txt"
head -c 3000000 "$osb_img" > "$osb_d/linux/big.bin"
truncate -s 64M "$osb_d/stick.img"
truncate -s 40M "$osb_d/disk.img"
printf 'label: dos\nstart=2048,type=c\n' | sfdisk -q "$osb_d/stick.img"
printf 'label: gpt\nstart=2048,size=4096,type=U\nstart=6144,size=40960\nstart=47104,type=L\n' | sfdisk -q "$osb_d/disk.img"
mkfs.fat -F 32 -s 1 -n "MY STICK" --offset 2048 "$osb_d/stick.img" 64512 >/dev/null 2>&1
mkfs.fat -F 16 -n DATA --offset 6144 "$osb_d/disk.img" 20480 >/dev/null 2>&1
mcopy -s -i "$osb_d/stick.img@@1M" "$osb_d/linux/"* ::/
mcopy -i "$osb_d/disk.img@@3M" "$osb_d/from-linux.txt" ::/

# A program that changes a lot, and two in raw mode that make the system calls.
"$OMG_NATIVE" --build tests/fixtures/os/ufat.omg "$osb_d/ufat" >/dev/null 2>&1
osb_add=(--add "$osb_d/ufat=bin/ufat")
for osb_p in umounts ublock ugone; do
    { cat tests/fixtures/os/rawlib.omg; tail -n +2 "tests/fixtures/os/$osb_p.omg"; } > "$osb_d/$osb_p.omg"
    "$OMG_NATIVE" --build --raw "$osb_d/$osb_p.omg" "$osb_d/$osb_p" >/dev/null 2>&1
    osb_add+=(--add "$osb_d/$osb_p=bin/$osb_p")
done
osb_build=$("$OSB_W/build_os" "${osb_add[@]}" "$osb_d/os" 2>&1)
assert_contains "an image with programs for that" "14 files" "$osb_build"

# osb_fsck <image> <MiB where it starts> <MiB>: what fsck.fat says about a
# partition, without its version and the line that counts the files.
osb_fsck() {
    dd if="$1" of="$1.part" bs=1M skip="$2" count="$3" status=none
    fsck.fat -n "$1.part" 2>&1 | grep -v '^fsck\.fat \|: .* files, .* clusters$'
}

# "slow" is the same stick, but takes only 1 MB in a second.
osb_start fat "$osb_d/os.img" -M q35 "${osb_audio[@]}" -device qemu-xhci,id=usb \
    -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
    -blockdev "driver=raw,node-name=stick,file.driver=file,file.filename=$osb_d/stick.img" \
    -object throttle-group,id=group,x-bps-write=1000000 \
    -blockdev driver=throttle,node-name=slow,throttle-group=group,file=stick \
    -device usb-storage,id=st1,drive=stick,bus=usb.0 \
    -drive "if=none,id=gpt,format=raw,file=$osb_d/disk.img" -device ide-hd,drive=gpt,bus=ide.1
osb_wait '^\[TERM\] sdc1, 63 MiB, FAT32, MY_STICK is at /media/MY_STICK$'
assert_eq "what is on a stick turns up in /media" "0" "$?"
osb_type "lsdisk"
osb_wait '^\[TERM\]     sdb2, 20 MiB, FAT16, DATA$'
assert_eq "partitions of other disks are listed" "0" "$?"
osb_type "ufat change /media/MY_STICK"
osb_wait '^\[TERM\] change ok$'
assert_eq "a program makes, changes and removes files there" "0" "$?"
osb_type "ufat list /media/MY_STICK"
osb_wait '^\[TERM\] list ok$'
assert_eq "and reads them all" "0" "$?"
"$osb_d/ufat" change "$osb_d/linux" > "$osb_d/change.txt"
"$osb_d/ufat" list "$osb_d/linux" | sed 's/[^ -~]/?/g' > "$osb_d/list.txt"
assert_eq "they are what the same program makes on Linux" "$(cat "$osb_d/list.txt")" \
    "$(tr -d '\r' < "$OSB_LOG" | sed -n '/^\[TERM\] .*ufat list /,/^\[TERM\] list ok$/p' | sed '1d; s/^\[TERM\] //')"
osb_type "ufat mounts /media/MY_STICK"
osb_wait '^\[TERM\] /dev/sdc1 /media/MY_STICK vfat rw 0 0$'
assert_eq "/proc/mounts has it as on Linux" "0" "$?"
osb_type "umounts"
osb_wait '^\[TERM\] mounts done$'
assert_eq "mount and the calls around it do as on Linux" "$(cat tests/fixtures/os/umounts.out)" \
    "$(tr -d '\r' < "$OSB_LOG" | sed -n '/^\[TERM\] .*\$ umounts$/,/^\[TERM\] mounts done$/p' | sed '1d; s/^\[TERM\] //')"
osb_type "ublock"
osb_wait '^\[TERM\] blocks done$'
assert_eq "disks are files, and what is in use cannot be written to" "$(cat tests/fixtures/os/ublock.out)" \
    "$(tr -d '\r' < "$OSB_LOG" | sed -n '/^\[TERM\] .*\$ ublock$/,/^\[TERM\] blocks done$/p' | sed '1d; s/^\[TERM\] //')"

# A program goes to the stick and comes back, and is still one.
osb_type "cp /bin/umounts /media/MY_STICK/tool"
osb_type "mv /media/MY_STICK/tool /tool"
osb_wait '^\[TERM\] Renamed' && osb_type "cd /" && osb_type "./tool" && osb_wait '^\[TERM\] mounts done$' 2
assert_eq "a program that is moved to another disk can be run there" "0" "$?"

# Pulled out with nothing going on, a moment after the last change: then the disk
# no longer says that it is in use. It does not say so either before the change is there.
osb_type "cd /media/MY_STICK"
osb_type "mv /readme.txt readme.txt"
osb_wait '^\[TERM\] Renamed' 2
for ((osb_i = 0; osb_i < 40; osb_i++)); do
    mdir -i "$osb_d/stick.img@@1M" ::readme.txt >/dev/null 2>&1 && [ -z "$(osb_fsck "$osb_d/stick.img" 1 63)" ] && break
    sleep 0.5
done
osb_monitor "device_del st1"
osb_wait '^\[TERM\] /media/MY_STICK was pulled out$'
assert_eq "the stick is pulled out" "0" "$?"
assert_eq "fsck.fat finds nothing wrong on it" "" "$(osb_fsck "$osb_d/stick.img" 1 63)"
"$OSB_W/image" get "$osb_d/os.img" hello.omg "$osb_d/hello.omg" >/dev/null
mcopy -s -n -i "$osb_d/stick.img@@1M" '::*' "$osb_d/stick/"
assert_eq "a file from the other disk is there" "Welcome to OMG OS." "$(head -n 1 "$osb_d/stick/readme.txt")"
rm -f "$osb_d/stick/readme.txt"
mv "$osb_d/linux/Straße nach Köln/smile 😀" "$osb_d/linux/Straße nach Köln/smile __"    # as mtools says it
assert_eq "and Linux finds everything else as it should be" "" "$(diff -r "$osb_d/linux" "$osb_d/stick" 2>&1 | head -n 5)"

# The same with a memory card, which has exFAT.
if exfat_tools; then
    rm -rf "$osb_d/linux" "$osb_d/stick"
    mkdir -p "$osb_d/linux" "$osb_d/stick"
    cp "$osb_d/hello.omg" "$osb_d/linux/hello.txt"
    truncate -s 99M "$osb_d/part.img"
    truncate -s 100M "$osb_d/card.img"
    printf 'label: dos\nstart=2048,type=7\n' | sfdisk -q "$osb_d/card.img"
    mkfs.exfat -L "Karte 1" "$osb_d/part.img" >/dev/null 2>&1
    dd if="$osb_d/part.img" of="$osb_d/card.img" bs=1M seek=1 conv=notrunc,sparse status=none
    osb_monitor "drive_add 0 if=none,id=card,format=raw,file=$osb_d/card.img"
    osb_monitor "device_add usb-storage,id=st4,drive=card,bus=usb.0"
    osb_wait '^\[TERM\] sdc1, 99 MiB, exFAT, Karte_1 is at /media/Karte_1$'
    assert_eq "a card with exFAT turns up as well" "0" "$?"
    osb_type "cp /hello.omg /media/Karte_1/hello.txt"
    osb_type "ufat change /media/Karte_1"
    osb_wait '^\[TERM\] change ok$' 2
    assert_eq "the program does the same there" "0" "$?"
    osb_type "ufat list /media/Karte_1"
    osb_wait '^\[TERM\] list ok$' 2
    assert_eq "and reads it" "0" "$?"
    osb_type "ufat mounts /media/Karte_1"
    osb_wait '^\[TERM\] /dev/sdc1 /media/Karte_1 exfat rw 0 0$'
    assert_eq "/proc/mounts calls it as Linux does" "0" "$?"
    for ((osb_i = 0; osb_i < 40; osb_i++)); do      # until bit 1 of its flags is not set
        sleep 0.5
        [ "$(($(od -An -tu1 -j $((1048576 + 106)) -N 1 "$osb_d/card.img") & 2))" -eq 0 ] && break
    done
    osb_monitor "device_del st4"
    osb_wait '^\[TERM\] /media/Karte_1 was pulled out$'
    "$osb_d/ufat" change "$osb_d/linux" >/dev/null
    dd if="$osb_d/card.img" of="$osb_d/part.img" bs=1M skip=1 status=none
    osb_out=$(fsck.exfat -n "$osb_d/part.img" 2>&1)
    assert_eq "fsck.exfat finds nothing wrong on it" "0" "$?"
    assert_contains "and says so" "clean" "$osb_out"
    assert_eq "nor does the map of its clusters have anything wrong" "" "$(exfat_look_at_map "$osb_d/part.img")"
    exfat_take_out "$osb_d/part.img" "$osb_d/stick"
    assert_eq "and another reader finds what Linux makes" "" "$(diff -r "$osb_d/linux" "$osb_d/stick" 2>&1 | head -n 5)"
elif [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
    fail "exfatprogs and sleuthkit are installed" "OMG_OS_REQUIRE_QEMU is set and one of them is not there"
else
    echo "  (exFAT skipped: exfatprogs or sleuthkit is not installed)"
fi

# Linux changes something, and then it is pulled out while it is being written to.
echo "changed on Linux" > "$osb_d/hello.txt"
mcopy -o -i "$osb_d/stick.img@@1M" "$osb_d/hello.txt" ::/hello.txt
osb_plug "usb-storage,id=st2,drive=slow,bus=usb.0"
osb_wait '^\[TERM\] sdc1, .* is at /media/MY_STICK$' 2 && osb_type "cat /media/MY_STICK/hello.txt" \
    && osb_wait '^\[TERM\] changed on Linux$'
assert_eq "plugged in again, it has what Linux changed" "0" "$?"
osb_type "cp /media/MY_STICK/big.bin /media/MY_STICK/copy.bin"
osb_wait '^\[TERM\] .*copy.bin$'
sleep 1
osb_monitor "device_del st2"
osb_wait '^\[TERM\] /media/MY_STICK was pulled out before everything was on it$'
assert_eq "pulled out while a file is copied, whoever is there hears of it" "0" "$?"
osb_wait '^\[TERM\] /media/MY_STICK was pulled out' 2
osb_wrong=$(osb_fsck "$osb_d/stick.img" 1 63 | grep -v '^ *$\|^Dirty bit is set\|^ Automatically removing dirty bit\|^Reclaimed .* unused cluster\|^Leaving filesystem unchanged\|^Free cluster summary\|^  Auto-correcting\|^There are differences between boot\|^This is mostly harmless\|^  65:01/00$\|^  Not automatically fixing this\|^FATs differ but appear to be intact\|^  Using first FAT')
assert_eq "and at most room is lost by it" "" "$osb_wrong"
osb_plug "usb-storage,id=st3,drive=stick,bus=usb.0"
osb_wait '^\[TERM\] It was pulled out while in use and should be checked\.$'
assert_eq "the next time it says so" "0" "$?"
osb_type "cat /media/MY_STICK/hello.txt"
osb_wait '^\[TERM\] changed on Linux$' 2
assert_eq "and the files are there" "0" "$?"
# Pulled out while a program is there, that must not go on in another directory.
osb_type "ugone"
osb_wait '^\[TERM\] waiting$' && osb_monitor "device_del st3"
osb_wait '^\[TERM\] gone done$'
assert_eq "a program in a directory that is gone is nowhere" "$(cat tests/fixtures/os/ugone.out)" \
    "$(tr -d '\r' < "$OSB_LOG" | sed -n '/^\[TERM\] .*\$ ugone$/,/^\[TERM\] gone done$/p' | sed '1d; /was pulled out\|^\[OMG-OS\]/d; s/^\[TERM\] //')"
osb_type "mount sdb2 /data"
osb_wait '^\[TERM\] /data: FAT16 on sdb2, ' && osb_type "write /data/last.txt before the end" \
    && osb_wait '^\[TERM\] Saved' && osb_type "shutdown" && osb_gone
assert_eq "the machine is switched off with a disk in use" "0" "$?"
osb_stop
assert_eq "fsck.fat finds nothing wrong on that either" "" "$(osb_fsck "$osb_d/disk.img" 3 20)"
mcopy -s -n -i "$osb_d/disk.img@@3M" '::*' "$osb_d/disk/"
assert_eq "and it has all files" "a line from Linux|twelve bytes|before the end" \
    "$(cat "$osb_d/disk/from-linux.txt")|$(cat "$osb_d/disk/b")|$(cat "$osb_d/disk/last.txt")"
}

# === Installing =============================================================

osb_part_install() {
section "OMG-OS: installing on a disk"

# sda is the disk that is started from, sdb an empty one, sdc has files on it and is
# in use, the first sector of sdd cannot be read, and the sticks have something at the
# start that must stay.
osb_d="$OSB_W/install"
mkdir -p "$osb_d"
truncate -s 200M "$osb_d/new.img" "$osb_d/empty.img" "$osb_d/one.img" "$osb_d/two.img"
printf 'precious one' | dd of="$osb_d/one.img" conv=notrunc 2>/dev/null
printf 'precious two' | dd of="$osb_d/two.img" conv=notrunc 2>/dev/null
cp "$OSB_W/other.img" "$osb_d/used.img"
truncate -s 200M "$osb_d/bad.img"
cat > "$osb_d/bad.cfg" <<'EOS'
[inject-error]
event = "read_aio"
errno = "5"
sector = "0"
EOS
osb_sums=$(cksum "$osb_d"/{one,two,used}.img)
osb_start install - -M q35 -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
    -drive "if=none,id=os,format=raw,snapshot=on,file=$osb_img" -device ide-hd,drive=os,bus=ide.0,bootindex=0 \
    -drive "if=none,id=new,format=raw,file=$osb_d/new.img" -device ide-hd,drive=new,bus=ide.1 \
    -drive "if=none,id=used,format=raw,file=$osb_d/used.img" -device ide-hd,drive=used,bus=ide.2 \
    -drive "if=none,id=bad,format=raw,rerror=report,file.driver=blkdebug,file.config=$osb_d/bad.cfg,file.image.filename=$osb_d/bad.img" \
    -device ide-hd,drive=bad,bus=ide.3 \
    -drive "if=none,id=one,format=raw,file=$osb_d/one.img" -drive "if=none,id=two,format=raw,file=$osb_d/two.img" \
    -device qemu-xhci,id=usb -device usb-storage,id=st1,drive=one,bus=usb.0
osb_wait '^\[OMG-OS\] Console ready' && osb_wait '^\[OMG-OS\] USB .*, disk$'
osb_type "mount sdc1 /used"
osb_wait '^\[TERM\] /used: '
osb_type "omg-install --name attic --zone berlin"
osb_wait '^\[TERM\] Which one is for OMG OS'
assert_eq "the installer shows the disks and asks" "0" "$?"
osb_shows=$(tr -d '\r' < "$OSB_LOG" | sed -n 's/^\[TERM\] //; /omg-install --name/,$p')
assert_contains "it says what is on them" "partition 2, 4 MB: FAT16 (OMG-OS), for UEFI" "$osb_shows"
osb_type "1"
osb_wait '^\[TERM\] sda cannot be chosen: this system is running from it'
assert_eq "the disk with the running system is refused" "0" "$?"
osb_type "sdd"
osb_wait '^\[TERM\] sdd cannot be chosen: it cannot be read'
assert_eq "and one that cannot be read, which does not look empty" "0" "$?"
osb_type "sdc"
osb_wait '^\[TERM\] sdc cannot be chosen: in use as /used'
assert_eq "and one with something mounted" "0" "$?"
osb_type "sdb"
osb_wait '^\[TERM\] To go on, type: erase sdb'
osb_type "yes"
osb_wait '^\[TERM\] Nothing was changed'
assert_eq "yes is not enough to go on" "0" "$?"
cmp -s "$osb_d/new.img" "$osb_d/empty.img"
assert_eq "and nothing was written" "0" "$?"

# At the last question the stick is taken out and another one put in, which then
# has the same name.
osb_type "omg-install --name attic --zone berlin"
osb_wait '^\[TERM\] Which one is for OMG OS' 5
osb_type "sde"
osb_wait '^\[TERM\] To go on, type: erase sde'
osb_monitor "device_del st1"
osb_wait 'disk unplugged$'
osb_monitor "device_add usb-storage,id=st2,drive=two,bus=usb.0"
osb_wait '^\[OMG-OS\] USB .*, disk$' 2
osb_type "erase sde"
osb_wait '^\[TERM\] OMG OS is not installed on sde, and what was there may be gone'
assert_eq "a disk that takes the place of the chosen one is not written to" "0" "$?"

osb_type "omg-install --name attic --zone berlin"
osb_wait '^\[TERM\] Which one is for OMG OS' 6
osb_type "2"
osb_wait '^\[TERM\] To go on, type: erase sdb' 2
osb_type "erase sdb"
osb_wait '^\[TERM\] OMG OS is installed'
assert_eq "an empty disk is installed on" "0" "$?"
osb_stop
assert_eq "the other disks are as they were" "$osb_sums" "$(cksum "$osb_d"/{one,two,used}.img)"
assert_contains "nothing is wrong with its files" ", 0 problems" "$("$OSB_W/image" check "$osb_d/new.img")"

# That disk alone, first from a BIOS and then from UEFI.
osb_start installed "$osb_d/new.img" -M q35 "${osb_full[@]}" "${osb_audio[@]}"
osb_wait '^\[OMG-OS\] Console ready'
osb_verdict=$(osb_result "$OSB_LOG")
case "$osb_verdict" in
    *"RESULT PASS "*" fail=0 skip=0") pass "it starts alone, with a whole self-test: ${osb_verdict#*RESULT }" ;;
    *) fail "it starts alone, with a whole self-test" "$osb_verdict $(osb_tail "$OSB_LOG")" ;;
esac
osb_type "write kept.txt written on the new disk"
osb_wait '^\[TERM\] omg@attic:/\$ write kept.txt' && osb_wait '^\[TERM\] Saved'
assert_eq "the computer has its name, and saves a file" "0" "$?"
osb_type "cat /etc/timezone"
osb_wait '^\[TERM\] Europe/Berlin$'
assert_eq "and knows where it is" "0" "$?"
osb_type "shutdown"
osb_gone
if [ -n "$osb_ovmf" ]; then
    osb_start installed-uefi - -M q35,pit=off,i8042=off -bios "$osb_ovmf" "${osb_audio[@]}" \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial" -device qemu-xhci -device usb-kbd \
        -drive "if=none,id=os,format=raw,file=$osb_d/new.img" -device nvme,serial=1,drive=os
    osb_wait '^\[OMG-OS\] Console ready' && osb_wait '^\[OMG-OS\] USB .* keyboard$'
    osb_type "cat kept.txt"
    osb_wait '^\[TERM\] written on the new disk$'
    assert_eq "it starts from UEFI too, as an NVMe disk, and has the file" "0" "$?"
    osb_stop
fi

# Installing once more on a disk that is slow, and the power goes.
osb_start install-cut - -M q35 -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
    -drive "if=none,id=os,format=raw,snapshot=on,file=$osb_img" -device ide-hd,drive=os,bus=ide.0,bootindex=0 \
    -drive "if=none,id=new,format=raw,throttling.bps-write=1000000,file=$osb_d/new.img" -device ide-hd,drive=new,bus=ide.1
osb_wait '^\[OMG-OS\] Console ready'
osb_type "omg-install --name attic --zone berlin"
osb_wait '^\[TERM\] .*partition 3, .*: OMG OS$'
assert_eq "the installer recognises its own work" "0" "$?"
osb_type "sdb"
osb_wait '^\[TERM\] To go on, type: erase sdb'
osb_type "erase sdb"
osb_wait '^\[TERM\] Clearing\.$'
sleep 0.5
kill -9 "$OSB_PID"
osb_stop
tr -d '\r' < "$OSB_LOG" | grep -q 'OMG OS is installed'
assert_eq "the power goes before it is ready" "1" "$?"
assert_eq "and then no computer starts from half of it" "0 0" \
    "$(head -c 1048576 "$osb_d/new.img" | tr -d '\0' | wc -c) $(tail -c 1048576 "$osb_d/new.img" | tr -d '\0' | wc -c)"
}

# === Two systems on a disk ==================================================
# osb_choose <bios, uefi or large> <name> [word...]: a disk with a system in both of its
# slots, changed by the words, is started until something says which of them runs. With
# `large` it starts from UEFI and has sectors of 4096 bytes.
# Leaves "<name>: <system and seconds on trial>, <the record after that>".
#
#   0=5,1,2,0,0,40    the first copy of the record: its number, the slot that works,
#   1=...             the one to be tried, tried, failed, seconds. The second copy
#   hurt0 hurt1       a copy with one bit that is wrong
#   empty1 empty2     nothing is in that slot
#   nowrite           the record cannot be written
#   noread            the kernel in slot 2 cannot be read
#   menu              somebody holds a key, and then chooses 2
osb_choose() {
    local how="$1" name="$2" word d file="disk" i again=0
    shift 2
    d="$OSB_W/choose/$how-$name"
    mkdir -p "$d"
    cp --sparse=always "$OSB_W/choose/$([ "$how" = large ] && echo large || echo disk).img" "$d/disk.img"
    for word in "$@"; do
        case "$word" in
            [01]=*) "$OSB_W/choose/record" new "$d/record" $(printf '%s' "${word#*=}" | tr , ' ')
                osb_sector "$d" "$d/record" $((16 + 16 * ${word%%=*})) ;;
            hurt?) dd if="$d/disk.img" of="$d/record" bs=512 skip=$((2064 + 16 * ${word#hurt})) count=1 status=none
                printf '\001' | dd of="$d/record" bs=1 seek=100 conv=notrunc status=none
                osb_sector "$d" "$d/record" $((16 + 16 * ${word#hurt})) ;;
            empty?) osb_sector "$d" /dev/zero $((16384 * ${word#empty}))
                osb_sector "$d" /dev/zero $((16384 * ${word#empty} + 4096)) ;;
            nowrite) file="broken"
                printf '[inject-error]\nevent = "write_aio"\niotype = "write"\nerrno = "5"\nsector = "%s"\n' 2064 2080 > "$d/broken" ;;
            noread) file="broken"
                printf '[inject-error]\nevent = "read_aio"\nerrno = "5"\nsector = "%s"\n' 34916 39012 > "$d/broken" ;;
        esac
    done
    set -- -M q35
    [ "$how" = bios ] || set -- "$@" -bios "$osb_ovmf"
    if [ "$file" = broken ]; then
        set -- "$@" -drive "if=none,id=os,format=raw,rerror=report,werror=report,file.driver=blkdebug,file.config=$d/broken,file.image.filename=$d/disk.img"
    else
        set -- "$@" -drive "if=none,id=os,format=raw,file=$d/disk.img"
    fi
    if [ "$how" = large ]; then
        set -- "$@" -device nvme,serial=1,drive=os,logical_block_size=4096,physical_block_size=4096
    else
        set -- "$@" -device ide-hd,drive=os,bus=ide.0
    fi
    osb_start "choose-$how-$name" - "$@"
    if [ "$word" = menu ]; then
        # The chooser looks for a key for a fifth of a second. A computer that is busy with
        # other things may have none for it in just that time, and then the machine starts again.
        # UEFI for QEMU gets none at all when keys come while it still looks for a keyboard.
        cp --sparse=always "$d/disk.img" "$d/before.img"
        for ((i = 0; i < OSB_TIMEOUT * 10; i++)); do
            grep -q '^Press 1 or 2' "$OSB_LOG" && break
            if [ "$again" -lt 4 ] && grep -q '^\[OMG-OS\] This is system ' "$OSB_LOG"; then
                again=$((again + 1))
                osb_stop
                cp --sparse=always "$d/before.img" "$d/disk.img"
                osb_start "choose-$how-$name" - "$@"
            fi
            [ "$how" = bios ] || grep -aq 'BdsDxe: loading' "$OSB_LOG" && osb_monitor "sendkey spc 20"
            sleep 0.1
        done
        sleep 0.3
        osb_monitor "sendkey 2 20"
    fi
    osb_until '^\[OMG-OS\] This is system \|^\[BOOT\] FATAL: there is no system'
    osb_stop
    printf '%s: %s, %s\n' "$name" \
        "$(tr -d '\r' < "$OSB_LOG" | sed -n 's/^\[OMG-OS\] This is system \([12]\)$/\1/p; s/^\[OMG-OS\] This is system \([12]\), on trial for \([0-9]*\) .*/\1 \2/p; s/^\[BOOT\] FATAL: there is no system.*/none/p' | head -n 1)" \
        "$("$OSB_W/choose/record" show "$d/disk.img")" > "$OSB_W/choose/$how-$name.res"
    rm -rf "$d"
}

# osb_until <pattern> [count]: osb_wait, where a panic or a fatal error is part of it.
osb_until() {
    local i
    for ((i = 0; i < OSB_TIMEOUT * 10; i++)); do
        [ "$(grep -c -- "$1" "$OSB_LOG")" -ge "${2:-1}" ] && return 0
        kill -0 "$OSB_PID" 2>/dev/null || return 1
        sleep 0.1
    done
    osb_in_vain "$1"
}

osb_sector() {
    dd if="$2" of="$1/disk.img" bs=512 seek=$((2048 + $3)) count=1 conv=notrunc status=none
}

osb_part_choose() {
section "OMG-OS: which of two systems is started"
"$OMG_NATIVE" --build tools/os/install/install.omg "$OSB_W/install-tool" >/dev/null 2>&1
mkdir -p "$OSB_W/choose"
"$OMG_NATIVE" --build tests/fixtures/os/record.omg "$OSB_W/choose/record" >/dev/null 2>&1
"$OSB_W/install-tool" --from "$osb_img" --image "$OSB_W/choose/disk.img" --size 200M >/dev/null 2>&1
assert_eq "a disk is made" "1 0 0 0 0" "$("$OSB_W/choose/record" show "$OSB_W/choose/disk.img")"
# The same in slot 2, and no record.
dd if="$OSB_W/choose/disk.img" of="$OSB_W/choose/disk.img" bs=1M skip=9 seek=17 count=8 conv=notrunc status=none
osb_sector "$OSB_W/choose" /dev/zero 16
osb_sector "$OSB_W/choose" /dev/zero 32
if [ -n "$osb_ovmf" ]; then
    # That is always at the same place, so what changes one changes the other.
    "$OMG_NATIVE" --build tests/fixtures/os/locked.omg "$OSB_W/locked" >/dev/null 2>&1
    "$OSB_W/locked" install "$osb_img" "$OSB_W/choose/large.img" "" 4096
    assert_eq "and one with sectors of 4096 bytes" "1 0 0 0 0" "$("$OSB_W/choose/record" show "$OSB_W/choose/large.img")"
    dd if="$OSB_W/choose/disk.img" of="$OSB_W/choose/large.img" bs=1M skip=17 seek=17 count=8 conv=notrunc status=none
fi

# The chooser for a BIOS and the one for UEFI have to come to the same conclusions.
cat > "$OSB_W/choose/table" <<'EOS'
first; 1, 1 0 0 0 0; 0=5,1,0,0,0,0 1=4,2,0,0,0,0
second; 2, 2 0 0 0 0; 0=4,1,0,0,0,0 1=5,2,0,0,0,0
hurt; 2, 2 0 0 0 0; 0=6,1,0,0,0,0 1=5,2,0,0,0,0 hurt0
norecord; 1, no record; 0=6,2,0,0,0,0 1=5,2,0,0,0,0 hurt0 hurt1
trial; 2 40, 1 2 1 0 40; 0=5,1,2,0,0,40 1=4,1,0,0,0,0
trial1; 1 65535, 2 1 1 0 65535; 0=4,2,0,0,0,0 1=5,2,1,0,0,65535
tried; 1, 1 0 0 2 40; 0=5,1,2,1,0,40 1=4,1,2,0,0,40
notthere; 1, 1 2 1 0 40; 0=5,1,2,0,0,40 empty2
gone; 1, 2 0 0 0 0; 0=5,2,0,0,0,0 empty2
nowrite; 1, 1 2 0 0 40; 0=5,1,2,0,0,40 nowrite
nothing; none, 1 0 0 0 0; 0=5,1,0,0,0,0 empty1 empty2
noread; 1, *; 0=5,1,2,0,0,40 noread
menu; 2, 1 2 0 0 40; 0=5,1,2,0,0,40 menu
menu1; 2, 1 2 1 0 40; 0=5,1,2,1,0,40 menu
EOS
cp "$OSB_W/choose/table" "$OSB_W/choose/all"
for osb_how in bios ${osb_ovmf:+uefi large}; do
    # Only what reads or writes something else is tried with large sectors.
    [ "$osb_how" != large ] || grep '^\(second\|hurt\|trial\|gone\|nowrite\|noread\|menu\|menu1\);' "$OSB_W/choose/all" > "$OSB_W/choose/table"
    for osb_half in 0 1; do
        awk -v half="$osb_half" 'NR % 2 == half' "$OSB_W/choose/table" > "$OSB_W/choose/$osb_half"
        while IFS=';' read -r osb_name _ osb_words <&3; do
            osb_choose "$osb_how" "$osb_name" $osb_words
        done 3< "$OSB_W/choose/$osb_half" &
    done
    wait
    while IFS=';' read -r osb_name osb_want _; do
        osb_got=$(cat "$OSB_W/choose/$osb_how-$osb_name.res" 2>&1)
        # The star of `noread` stands for anything.
        if [[ "$osb_got" == "$osb_name:"$osb_want ]]; then
            pass "$osb_how, $osb_got"
        else
            fail "$osb_how, $osb_name:$osb_want" "$osb_got $(osb_tail "$OSB_W/choose-$osb_how-$osb_name.log")"
        fi
    done < "$OSB_W/choose/table"
    # The menu marks what starts when nobody asks: the new one, until it has been tried.
    assert_eq "$osb_how: the menu says which one starts by itself" "2 1" \
        "$(for osb_name in menu menu1; do tr -d '\r' < "$OSB_W/choose-$osb_how-$osb_name.log" | sed -n 's/^  \([12]\)  .*, starts by itself$/\1/p'; done | xargs)"
done
}

# === Updates ================================================================
# osb_updaters <directory>: builds what such systems have, and a key.
osb_updaters() {
    local p f
    OSB_U="$1"
    mkdir -p "$OSB_U"
    for p in install/install init/init init/service update/update crypt/disk; do
        case "$p" in init/*) f="tools/$p" ;; *) f="tools/os/$p" ;; esac
        "$OMG_NATIVE" --build "$f.omg" "$OSB_U/$(basename "$p")" >/dev/null 2>&1
    done
    mv "$OSB_U/update" "$OSB_U/omg-update"
    "$OMG_NATIVE" --build tools/os/build_update.omg "$OSB_U/build_update" >/dev/null 2>&1
    printf ';;;omg\nloop true { sleep_ms(1000) }\n' > "$OSB_U/ticks.omg"
    printf ';;;omg\nexit(1)\n' > "$OSB_U/crashes.omg"
    for p in ticks crashes; do "$OMG_NATIVE" --build "$OSB_U/$p.omg" "$OSB_U/$p" >/dev/null 2>&1; done
    (cd "$OSB_U" && ./build_update --new-key test) >/dev/null
}

# osb_system <name> <when> <service> [build_os options...]: a small system with
# /bin/init, omg-update and one service, and the update that brings it.
osb_system() {
    local name="$1" when="$2" service="$3" u="$OSB_U"
    shift 3
    mkdir -p "$u/$name/lib/services" "$u/$name/lib/update-keys"
    printf 'PRETTY_NAME="System %s"\nBUILD_ID=%s\n' "$name" "$when" > "$u/$name/lib/os-release"
    cp "$u/test.pub" "$u/$name/lib/update-keys/"
    cp tools/desktop/usr/lib/services/update.toml "$u/$name/lib/services/"
    printf 'run = ["/bin/work"]\n' > "$u/$name/lib/services/work.toml"
    "$OSB_W/build_os" --source tools/os --size 32 --add "$u/init=bin/init" --add "$u/service=bin/service" \
        --add "$u/omg-update=bin/omg-update" --add "$u/$service=bin/work" --add "$u/$name=usr" "$@" "$u/$name"
    "$u/build_update" --key "$u/test.key" "$u/$name.img" "$u/$name.update"
}

# osb_updating <name> <qemu options...>: start such a system from a disk of its own.
osb_updating() {
    local name="$1"
    shift
    osb_start "$name" - -m 256M -M q35 -smp 2 -fw_cfg "name=opt/omgos/cmdline,string=console=serial terminal=root" "$@"
    osb_until 'init: update: done$'
}
osb_sata() { echo -drive "if=none,id=os,format=raw,file=$1" -device ide-hd,drive=os,bus=ide.0; }

# As osb_seen, where a panic may be on the way.
osb_comes() {
    if osb_until "$2" "${3:-1}"; then
        printf 'ok\t%s\n' "$1"
    else
        printf 'no\t%s\n' "$1"
    fi
}

osb_record_is() {
    local got
    got=$("$OSB_W/update/record" show "$2")
    [ "$got" = "$3" ] && printf 'ok\t%s\n' "$1" || printf 'no\t%s: %s\n' "$1" "$got"
}

osb_update_good() {
    local d="$OSB_W/update/good.img"
    osb_updating update-good $(osb_sata "$d")
    osb_expect "there is no way back to nothing" "omg-update --back" '^\[TERM\] omg-update: there is no other system'
    osb_expect "an older system is not installed by accident" "omg-update old.update" '^\[TERM\] omg-update: that is older than this system'
    osb_expect "an update is installed" "omg-update new.update &" "$osb_updated"
    osb_type "reboot"
    osb_seen "the new system is started on trial" '^\[OMG-OS\] This is system 2, on trial for 300 seconds'
    osb_seen "and when its services run, it stays" '^\[OMG-OS\] The new system works'
    osb_wait 'init: update: done$' 2
    osb_expect "omg-update knows both" "omg-update" '^\[TERM\] Running:  system 2, System new$'
    osb_seen "and the one before is still there" '^\[TERM\] Other:    system 1, System one$'
    osb_stop
    osb_record_is "that is written down" "$d" "2 0 0 0 300"
}

osb_update_crash() {
    local d="$OSB_W/update/crash.img"
    osb_updating update-crash $(osb_sata "$d")
    osb_expect "a system whose service crashes is installed" "omg-update --wait 60 crash.update &" "$osb_updated"
    osb_type "reboot"
    osb_comes "it starts" '^\[OMG-OS\] This is system 2, on trial for 60 seconds'
    OSB_TIMEOUT=$((OSB_TIMEOUT + 60))
    osb_comes "and the time runs out" '^\[OMG-OS\] The watchdog starts the machine again'
    osb_comes "the one before is back" '^\[OMG-OS\] This is system 1$' 2
    osb_until 'init: update: done$' 2
    osb_expect "and says so" "omg-update" '^\[TERM\] Other:    system 2, System crash, was tried and did not prove itself'
    osb_stop
    osb_record_is "that is written down too" "$d" "1 0 0 2 60"
}

osb_update_dead() {
    local d="$OSB_W/update/dead.img"
    osb_updating update-dead -bios "$osb_ovmf" -drive "if=none,id=os,format=raw,file=$d" -device nvme,serial=1,drive=os
    osb_expect "UEFI: a system whose kernel cannot run is installed" "omg-update dead.update &" "$osb_updated"
    osb_type "reboot"
    osb_comes "UEFI: it is tried" '^\[BOOT\] A new system is tried'
    osb_comes "UEFI: and the one before is back" '^\[OMG-OS\] This is system 1$' 2
    osb_until 'init: update: done$' 2
    osb_stop
    osb_record_is "UEFI: that is written down" "$d" "1 0 0 2 300"
}

osb_update_cut() {
    local d="$OSB_W/update/cut.img"
    osb_updating update-cut -drive "if=none,id=os,format=raw,throttling.bps-write=1000000,file=$d" -device ide-hd,drive=os,bus=ide.0
    osb_type "omg-update new.update"
    osb_until '^\[TERM\] .*Copying'
    sleep 0.5
    kill -9 "$OSB_PID"
    osb_stop
    if grep -q "It is tried" "$OSB_LOG"; then printf 'no\t'; else printf 'ok\t'; fi
    echo "the power goes while an update is copied"
    osb_record_is "nothing is to be tried after that" "$d" "1 0 0 0 0"
    osb_updating update-again $(osb_sata "$d")
    osb_comes "and the system starts as before" '^\[OMG-OS\] This is system 1$'
    osb_expect "a system that panics is installed over the rest" "omg-update panic.update &" "$osb_updated"
    osb_type "reboot"
    osb_comes "it panics" '^\[PANIC\] a new system on trial: starting the machine again'
    osb_comes "and the one before is back" '^\[OMG-OS\] This is system 1$' 2
    osb_until 'init: update: done$' 2
    osb_stop
    if "$OSB_W/image" check "$d" | grep -q ", 0 problems"; then printf 'ok\t'; else printf 'no\t'; fi
    echo "nothing is wrong with the files"
}

osb_update_repair() {
    local d="$OSB_W/update/broken.img" u="$OSB_W/update"
    # Whatever a disk starts from is gone: stage 1, the record, the slots, UEFI's files.
    dd if=/dev/zero of="$d" bs=440 count=1 conv=notrunc status=none
    dd if=/dev/zero of="$d" bs=1M seek=1 count=40 conv=notrunc status=none
    osb_updating update-repair -drive "if=none,id=stick,format=raw,snapshot=on,file=$u/new.img" -device ide-hd,drive=stick,bus=ide.0,bootindex=0 \
        -drive "if=none,id=os,format=raw,file=$d" -device ide-hd,drive=os,bus=ide.1
    osb_expect "a disk that does not start any more can be repaired" "omg-install --repair" '^\[TERM\] Which one is to be repaired'
    osb_type "sda"
    osb_seen "but not the one that is running" '^\[TERM\] sda cannot be chosen: this system is running from it'
    osb_type "sdb"
    osb_wait '^\[TERM\] To go on, type: repair sdb'
    osb_type "repair sdb"
    osb_seen "after a last question" '^\[TERM\] OMG OS is repaired'
    osb_stop
    osb_updating update-repaired $(osb_sata "$d")
    osb_comes "it starts" 'init: update: done$'
    osb_expect "with the files that were on it" "cat kept.txt" '^\[TERM\] still here$'
    osb_stop
    if [ -n "$osb_ovmf" ]; then
        osb_updating update-repaired-uefi -bios "$osb_ovmf" -drive "if=none,id=os,format=raw,file=$d" -device nvme,serial=1,drive=os
        osb_comes "from UEFI too" 'init: update: done$'
        osb_stop
    fi
}

# The first error can come while init makes the accounts, long before a
# command fails. Look through both boots and check the disks with QEMU gone.
osb_check_update_disks() {
    local log="$OSB_W/update-good.log" first phase disk report dest
    local failures=$FAIL_COUNT
    if [ ! -s "$log" ] || ! first=$(awk '/^\[FS\] / { sub(/\r$/, ""); print; exit }' "$log"); then
        fail "read the serial log of the ordinary update" "$log"
    elif [ -n "$first" ]; then
        fail "no filesystem warning in either boot of the ordinary update" "$first"
    else
        pass "no filesystem warning in either boot of the ordinary update"
    fi
    for phase in before after; do
        disk="$OSB_W/update/disk.img"
        if [ "$phase" = after ]; then disk="$OSB_W/update/good.img"; fi
        if report=$("$OSB_W/image" check "$disk" 2>&1) && [[ "$report" == *", 0 problems" ]]; then
            pass "the filesystem is sound $phase the ordinary update"
        else
            fail "the filesystem is sound $phase the ordinary update" "$report"
        fi
    done

    # Only these two test disks. The directory also holds the signing key.
    if [ "$FAIL_COUNT" -gt "$failures" ] && [ -n "${OMG_TEST_LOGS:-}" ]; then
        dest="$OMG_TEST_LOGS/os-boot"
        mkdir -p "$dest" &&
            gzip -1c "$OSB_W/update/disk.img" > "$dest/update-before.img.gz" &&
            gzip -1c "$OSB_W/update/good.img" > "$dest/update-after.img.gz" ||
            echo "Could not save both update disks in $dest" >&2
    fi
}

osb_part_update() {
section "OMG-OS: updates that can be undone"
osb_d="$OSB_W/update"
osb_updaters "$osb_d"
"$OMG_NATIVE" --build tests/fixtures/os/record.omg "$osb_d/record" >/dev/null 2>&1

# A kernel that stops the processor before it can say why, and one that panics later.
for osb_p in dead panic; do
    mkdir -p "$osb_d/src-$osb_p"
    cp -r tools/os/kernel tools/os/efi "$osb_d/src-$osb_p/"
done
sed -i 's/^proc kernel_main() {$/&\n    __poke64(0x0000700000000000, 1)/' "$osb_d/src-dead/kernel/main.omg"
sed -i 's/^proc term_run_init() {$/&\n    kernel_panic("broken on purpose")/' "$osb_d/src-panic/kernel/console.omg"
osb_made=$({
    osb_system one 1800000000 ticks
    osb_system old 1700000000 ticks
    osb_system new 1800000100 ticks --add "$osb_d/install=bin/omg-install"
    osb_system crash 1800000100 crashes
    osb_system dead 1800000100 ticks --source "$osb_d/src-dead"
    osb_system panic 1800000100 ticks --source "$osb_d/src-panic"
} 2>&1)
assert_eq "six systems and their updates are made" "6" "$(printf '%s\n' "$osb_made" | grep -c 'signed by test')"

"$osb_d/install" --from "$osb_d/one.img" --image "$osb_d/disk.img" --size 200M >/dev/null 2>&1
printf 'still here\n' > "$osb_d/kept.txt"
"$OSB_W/image" put "$osb_d/disk.img" "$osb_d/kept.txt" kept.txt >/dev/null
for osb_p in old new crash dead panic; do
    "$OSB_W/image" put "$osb_d/disk.img" "$osb_d/$osb_p.update" "$osb_p.update" >/dev/null
done
for osb_p in good crash dead cut broken; do cp --sparse=always "$osb_d/disk.img" "$osb_d/$osb_p.img"; done

osb_update_good > "$OSB_W/update-good.res" &
osb_update_crash > "$OSB_W/update-crash.res" &
(osb_update_cut > "$OSB_W/update-cut.res") &
if [ -n "$osb_ovmf" ]; then osb_update_dead > "$OSB_W/update-dead.res"; fi
osb_update_repair > "$OSB_W/update-repair.res"
wait
osb_check_update_disks
osb_report update-good 8
osb_report update-crash 6
osb_report update-cut 7
if [ -n "$osb_ovmf" ]; then osb_report update-dead 4; fi
osb_report update-repair $((5 + (${#osb_ovmf} > 0)))
}

# === A disk with a GPT ======================================================

# === Beside another system ==================================================
#
# A disk as Windows divides it, with free space on it: OMG OS is installed there, starts,
# starts the other one and is updated, and not a byte of the other one has changed.

# osb_elsewhere <disk> <original> <first> <last> <n>: "same" when they differ only from the
# first to the last of these sectors of 512 bytes, and in the two copies of the partition
# table. A sector of the disk is n of those.
osb_elsewhere() {
    local all from to
    all=$(($(wc -c < "$1") / 512))
    for from in "0:$5" "$((32 + 2 * $5)):$3" "$(($4 + 1)):$((all - 32 - $5))"; do
        to=${from#*:}
        from=${from%:*}
        [ "$from" -lt "$to" ] || continue
        if ! cmp -s <(dd if="$1" bs=512 skip="$from" count=$((to - from)) status=none) \
            <(dd if="$2" bs=512 skip="$from" count=$((to - from)) status=none); then
            echo "something between $from and $to"
            return
        fi
    done
    echo same
}

# osb_beside <name> <file with the firmware and its variables> [qemu options...]
osb_beside() {
    local name="$1" firmware="$2"
    shift 2
    osb_start "$name" - -m 256M -M q35 -smp 2 -drive "if=pflash,format=raw,file=$firmware" \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial terminal=root" "$@"
}

osb_beside_windows() {
    local d="$OSB_W/beside"
    cp "$osb_ovmf" "$d/windows.fd"
    osb_beside beside-install "$d/windows.fd" -drive "if=none,id=stick,format=raw,file=$d/one.img" -device ide-hd,drive=stick,bus=ide.0,bootindex=0 \
        -drive "if=none,id=os,format=raw,file=$d/disk.img" -device ide-hd,drive=os,bus=ide.1
    osb_until 'init: update: done$'
    osb_expect "the kernel lets nobody change other things in the firmware" "uefi-entry rules" '^\[TERM\] uefi-entry: all ok'
    osb_expect "whoever is not root cannot even ask it" "uefi-user" '^\[TERM\] uefi-user = 0$'
    osb_expect "the other system is in the menu of the firmware" "uefi-entry add Windows sdb 1 /EFI/Microsoft/Boot/bootmgfw.efi" '^\[TERM\] entered as '
    osb_type "omg-install --name attic --zone berlin --plain"
    osb_wait '^\[TERM\] Which one is for OMG OS'
    osb_type "sdb"
    osb_seen "the installer finds the free space" '^\[TERM\]   1  use the 315 MB of free space on sdb, and keep everything else'
    osb_type "1"
    osb_wait '^\[TERM\] To go on, type: add to sdb'
    osb_type "erase sdb"
    osb_seen "it wants other words than for erasing" '^\[TERM\] Nothing was changed'
    osb_type "omg-install --name attic --zone berlin --plain"
    osb_wait '^\[TERM\] Which one is for OMG OS' 2
    osb_type "sdb"
    osb_wait '^\[TERM\]   1  use the 315 MB' 2
    osb_type "1"
    osb_wait '^\[TERM\] To go on, type: add to sdb' 2
    osb_type "add to sdb"
    osb_seen "it is installed" '^\[TERM\] It asks each time what is to be started: OMG OS, Windows'
    osb_expect "and is the first in the menu of the firmware" "omg-start" '^\[TERM\]   [0-9A-F]*  OMG OS: sdb, partition 7; shows the others for 5 seconds'
    osb_seen "before the other one, which has kept its place" '^\[TERM\]   [0-9A-F]*  Windows: sdb, partition 1$'
    osb_type "shutdown"
    osb_gone || osb_stop

    # The disk alone. The stand-in for Windows is OMG OS as well, but the firmware says what
    # it starts.
    "$OSB_W/image" put "$d/disk.img" "$d/new.update" new.update > /dev/null
    osb_beside beside-windows "$d/windows.fd" -drive "if=none,id=os,format=raw,file=$d/disk.img" -device nvme,serial=1,drive=os
    osb_until '^Press a number to start this system once'
    sleep 0.5
    osb_monitor "sendkey 2 20"
    osb_comes "it shows both when it starts, and a key starts the other one" 'BdsDxe: starting Boot[0-9A-F]* "Windows" from HD(1,GPT,'
    osb_monitor "system_reset"
    osb_comes "the time after that it is itself again, by itself" '^\[TERM\] init: update: done' 1
    osb_expect "an update is installed there" "omg-update new.update &" "$osb_updated"
    osb_type "reboot"
    osb_comes "and tried" '^\[OMG-OS\] This is system 2, on trial for 300 seconds'
    osb_comes "it stays" '^\[OMG-OS\] The new system works'
    osb_wait 'init: update: done$' 2
    osb_expect "the other system can be asked for" "omg-start --next win" '^\[TERM\] The next time, this computer starts Windows\.'
    osb_type "reboot"
    osb_comes "and is started" 'BdsDxe: starting Boot[0-9A-F]* "Windows" from HD(1,GPT,' 2
    osb_stop
}

# Encrypted, with sectors of 4096 bytes, and a firmware that knows nothing of it. The
# keyboard is a German one, where y and z have changed places.
osb_beside_large() {
    local d="$OSB_W/beside"
    cp "$osb_ovmf" "$d/large.fd"
    osb_beside beside-large "$d/large.fd" -cpu max -drive "if=none,id=os,format=raw,file=$d/large.img" \
        -device nvme,serial=1,drive=os,logical_block_size=4096,physical_block_size=4096
    osb_until 'unlock: asking for the password of nvme0n1p5'
    osb_type "Yebra 42 zz"
    osb_comes "an encrypted one starts beside another system, with sectors of 4096 bytes" 'init: update: done$'
    osb_expect "it can enter itself in the menu of the firmware" "omg-start --add" '^\[TERM\] This OMG OS is started first\.'
    osb_expect "with its partition" "omg-start" '^\[TERM\]   [0-9A-F]*  OMG OS: nvme0n1, partition 4$'
    osb_type "reboot"
    osb_comes "from which it starts again" 'BdsDxe: starting Boot[0-9A-F]* "OMG OS" from HD(4,GPT,'
    osb_comes "and asks again" 'unlock: asking for the password of nvme0n1p5' 2
    osb_stop
}

osb_part_beside() {
section "OMG-OS: beside another system"
export PATH="$PATH:/usr/sbin:/sbin" MTOOLS_SKIP_CHECK=1
if [ -z "$osb_ovmf" ]; then
    echo "  (skipped: there is no UEFI for QEMU here)"
    return
fi
if ! command -v mkfs.fat >/dev/null || ! command -v mcopy >/dev/null || ! command -v sfdisk >/dev/null; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "dosfstools, mtools and fdisk are installed" "OMG_OS_REQUIRE_QEMU is set and one of them is not there"
    else
        echo "  (skipped: dosfstools, mtools or fdisk is not installed)"
    fi
    return
fi
osb_updaters "$OSB_W/beside"
osb_crypt_tools beside > /dev/null
"$OMG_NATIVE" --build tools/os/firmware/start.omg "$osb_d/omg-start" >/dev/null 2>&1
"$OMG_NATIVE" --build tests/fixtures/os/uefi-entry.omg "$osb_d/uefi-entry" >/dev/null 2>&1
{ cat tests/fixtures/os/rawlib.omg; tail -n +2 tests/fixtures/os/uefi-user.omg; } > "$osb_d/uefi-user.omg"
"$OMG_NATIVE" --build --raw "$osb_d/uefi-user.omg" "$osb_d/uefi-user" >/dev/null 2>&1
osb_made=$(for osb_p in one:1800000000 new:1800000100; do
    osb_system "${osb_p%:*}" "${osb_p#*:}" ticks --add "$osb_d/install=bin/omg-install" --add "$osb_d/omg-start=bin/omg-start" \
        --add "$osb_d/uefi-entry=bin/uefi-entry" --add "$osb_d/uefi-user=bin/uefi-user" --asks "$osb_d/unlock=bin/init" \
        --asks tools/draw/fonts/Inter-Regular.ttf=usr/share/fonts/Inter-Regular.ttf
done 2>&1)
assert_eq "two systems are made" "2" "$(printf '%s\n' "$osb_made" | grep -c 'signed by test')"

# One for UEFI, one of Microsoft's own, itself, one of Linux, free space, and one for
# repairs at the end, with a mark that nobody else understands. All of it is filled.
truncate -s 480M "$osb_d/disk.img"
printf '%s\n' 'label: gpt' 'start=2048,size=98304,type=U' 'start=100352,size=32768,type=E3C9E316-0B5C-4DB8-817D-F92DF00215AE' \
    'start=133120,size=131072,type=EBD0A0A2-B9E5-4433-87C0-68B6B72699C7,name="Basic data partition"' 'start=264192,size=81920,type=L,name=home' \
    'start=962560,size=16384,type=DE94BBA4-06D1-4D40-A16A-BFD50179D6AC,attrs="RequiredPartition GUID:63"' | sfdisk -q "$osb_d/disk.img"
truncate -s 48M "$osb_d/efi.img"
mkfs.fat -F 32 "$osb_d/efi.img" >/dev/null 2>&1
"$OSB_W/image" get "$osb_img" /usr/lib/boot/bootx64.efi "$osb_d/bootx64.efi" >/dev/null
mmd -i "$osb_d/efi.img" ::/EFI ::/EFI/Microsoft ::/EFI/Microsoft/Boot
mcopy -i "$osb_d/efi.img" "$osb_d/bootx64.efi" ::/EFI/Microsoft/Boot/bootmgfw.efi
dd if="$osb_d/efi.img" of="$osb_d/disk.img" bs=1M seek=1 conv=notrunc status=none
yes 'somebody else' 2>/dev/null | head -c 120M | dd of="$osb_d/disk.img" bs=1M seek=49 conv=notrunc iflag=fullblock status=none
yes 'to repair it' 2>/dev/null | head -c 8M | dd of="$osb_d/disk.img" bs=1M seek=470 conv=notrunc iflag=fullblock status=none
printf '\353\122\220NTFS    ' | dd of="$osb_d/disk.img" bs=1M seek=65 conv=notrunc status=none
cp --sparse=always "$osb_d/disk.img" "$osb_d/before.img"

truncate -s 560M "$osb_d/large.img"
printf 'g\nn\n1\n256\n+25599\nn\n2\n137216\n\nw\n' | fdisk -b 4096 "$osb_d/large.img" >/dev/null 2>&1
yes 'somebody else' 2>/dev/null | head -c 100M | dd of="$osb_d/large.img" bs=1M seek=1 conv=notrunc iflag=fullblock status=none
cp --sparse=always "$osb_d/large.img" "$osb_d/large-before.img"
"$osb_d/locked" beside "$osb_d/one.img" "$osb_d/large.img" "Zebra 42 yy"

osb_beside_windows > "$OSB_W/beside-windows.res" &
osb_beside_large > "$OSB_W/beside-large.res"
wait
osb_report beside-windows 15
osb_report beside-large 5
sfdisk -d "$osb_d/before.img" | sed 's/.*img\([0-9]\)/\1/' | grep '^[0-9]' > "$osb_d/parts"
assert_eq "the partitions of the others are in the table as they were" "$(cat "$osb_d/parts")" \
    "$(sfdisk -d "$osb_d/disk.img" | sed 's/.*img\([0-9]\)/\1/' | grep '^[1-5] ')"
assert_contains "and nothing is wrong with it" "No errors detected" "$(sfdisk --verify "$osb_d/disk.img" 2>&1)"
assert_eq "every byte beside OMG OS is what it was" "same" "$(osb_elsewhere "$osb_d/disk.img" "$osb_d/before.img" 346112 962559 1)"
assert_eq "also with large sectors" "same" "$(osb_elsewhere "$osb_d/large.img" "$osb_d/large-before.img" 206848 1097727 8)"
assert_contains "nothing is wrong with its files" ", 0 problems" "$("$OSB_W/image" check "$osb_d/disk.img")"
}

# === Disks with Large Sectors ===============================================
#
# An NVMe disk and a stick with sectors of 4096 bytes. QEMU refuses to read or write
# anything but whole ones, as such disks do.

osb_part_large() {
section "OMG-OS: disks with sectors of 4096 bytes"
export PATH="$PATH:/usr/sbin:/sbin" LC_ALL=C.UTF-8 MTOOLS_SKIP_CHECK=1
if ! command -v mkfs.fat >/dev/null || ! command -v mcopy >/dev/null || ! command -v fdisk >/dev/null || ! exfat_tools; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "dosfstools, mtools, fdisk, exfatprogs and sleuthkit are installed" "OMG_OS_REQUIRE_QEMU is set and one of them is not there"
    else
        echo "  (skipped: dosfstools, mtools, fdisk, exfatprogs or sleuthkit is not installed)"
    fi
    return
fi
osb_crypt_tools large > /dev/null
mkdir -p "$osb_d/linux" "$osb_d/stick" "$osb_d/disk"
"$OMG_NATIVE" --build tests/fixtures/os/ufat.omg "$osb_d/ufat" >/dev/null 2>&1
"$OMG_NATIVE" --build tests/fixtures/os/ularge.omg "$osb_d/ularge" >/dev/null 2>&1
"$OMG_NATIVE" --build tests/fixtures/os/ucrypt.omg "$osb_d/ucrypt" >/dev/null 2>&1
"$OMG_NATIVE" --build tools/os/install/install.omg "$osb_d/omg-install" >/dev/null 2>&1
# An encrypted disk with sectors of 512 bytes, 4096 of them encrypted together, as Linux
# makes many.
truncate -s 40M "$osb_d/fat.img"
mkfs.fat -F 32 -s 1 -n SAFE "$osb_d/fat.img" >/dev/null 2>&1
echo "hello from Linux" > "$osb_d/linux/hello.txt"
mcopy -i "$osb_d/fat.img" "$osb_d/linux/hello.txt" ::/
"$osb_d/locked" wrap "$osb_d/fat.img" "$osb_d/safe.img" "other" 4096 > "$osb_d/key"
osb_build=$("$OSB_W/build_os" --size 32 --add "$osb_d/ufat=bin/ufat" --add "$osb_d/ularge=bin/ularge" --add "$osb_d/ucrypt=bin/ucrypt" \
    --add "$osb_d/key=usr/key" --add "$osb_d/omg-install=bin/omg-install" --asks "$osb_d/unlock=bin/init" \
    --asks tools/draw/fonts/Inter-Regular.ttf=usr/share/fonts/Inter-Regular.ttf "$osb_d/os" 2>&1)
assert_contains "an image with programs for that" "16 files" "$osb_build"

# The stick has one FAT32 partition. The disk has a GPT with exFAT and a partition with
# nothing in particular.
truncate -s 280M "$osb_d/stick.part"
truncate -s 282M "$osb_d/stick.img"
printf 'o\nn\np\n1\n256\n+71679\nt\nc\nw\n' | fdisk -b 4096 "$osb_d/stick.img" >/dev/null
mkfs.fat -F 32 -S 4096 -s 1 -n LARGE "$osb_d/stick.part" >/dev/null 2>&1
mcopy -i "$osb_d/stick.part" "$osb_d/linux/hello.txt" ::/
dd if="$osb_d/stick.part" of="$osb_d/stick.img" bs=1M seek=1 conv=notrunc,sparse status=none
truncate -s 64M "$osb_d/disk.img"
printf 'g\nn\n1\n256\n+10239\nn\n2\n\n\nw\n' | fdisk -b 4096 "$osb_d/disk.img" >/dev/null
"$OMG_NATIVE" tests/fixtures/os/exfat-disk.omg "$osb_d/disk.part" 40 4096
dd if="$osb_d/disk.part" of="$osb_d/disk.img" bs=1M seek=1 conv=notrunc status=none
head -c 1048576 "$osb_img" > "$osb_d/bytes"
dd if="$osb_d/bytes" of="$osb_d/disk.img" bs=1M seek=41 conv=notrunc status=none

# And one that is empty, for the installer.
truncate -s 460M "$osb_d/new.img"
# Half a sector more, which nobody can read.
printf '%2048s' '' >> "$osb_d/new.img"
osb_start large "$osb_d/os.img" -M q35 "${osb_audio[@]}" -device qemu-xhci,id=usb \
    -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
    -blockdev "driver=raw,node-name=stick,file.driver=file,file.filename=$osb_d/stick.img" \
    -device usb-bot,id=st1,bus=usb.0 \
    -device scsi-hd,bus=st1.0,drive=stick,logical_block_size=4096,physical_block_size=4096 \
    -drive "if=none,id=large,format=raw,file=$osb_d/disk.img" \
    -device nvme,serial=1,drive=large,logical_block_size=4096,physical_block_size=4096 \
    -drive "if=none,id=new,format=raw,file=$osb_d/new.img" \
    -device virtio-blk-pci,drive=new,logical_block_size=4096,physical_block_size=4096 \
    -drive "if=none,id=safe,format=raw,file=$osb_d/safe.img" -device ide-hd,drive=safe,bus=ide.1
osb_wait '^\[TERM\] sdc1, 280 MiB, FAT32, LARGE is at /media/LARGE$'
assert_eq "such a stick turns up in /media" "0" "$?"
osb_type "mount nvme0n1p1 /data"
osb_wait '^\[TERM\] /data: exFAT on nvme0n1p1, '
assert_eq "an NVMe disk with a GPT and exFAT is mounted" "0" "$?"
osb_type "cp /media/LARGE/hello.txt /data/hello.txt"
osb_type "ufat change /media/LARGE"
osb_wait '^\[TERM\] change ok$'
assert_eq "files are made, changed and removed there" "0" "$?"
osb_type "ufat list /media/LARGE"
osb_wait '^\[TERM\] list ok$'
assert_eq "and read" "0" "$?"
osb_type "ufat change /data"
osb_wait '^\[TERM\] change ok$' 2
assert_eq "the same is done there" "0" "$?"
osb_type "ufat list /data"
osb_wait '^\[TERM\] list ok$' 2
assert_eq "and read as well" "0" "$?"
osb_type "ularge /dev/nvme0n1p2"
osb_wait '^\[TERM\] large done$'
assert_eq "a program sees how large the sectors are, and can write to parts of them" \
    "in between: true nvme0n1: 4096 sda: 512 sdb: 512 sdc: 4096 vda: 4096" \
    "$(tr -d '\r' < "$OSB_LOG" | sed -n '/\$ ularge /,/large done$/p' | sed '1d; $d; s/^\[TERM\] //; s/ *$//' | LC_ALL=C sort | xargs)"
# On the encrypted one FAT writes 512 bytes, and 4096 are encrypted together.
osb_type "ucrypt open sdb 32768 0 4096"
osb_wait '^\[TERM\] open sdb 32768 0 4096: ok' && osb_type "mount crypt0 /safe" && osb_wait '^\[TERM\] /safe: FAT32 '
assert_eq "a partition encrypted in pieces of 4096 bytes is mounted" "0" "$?"
osb_type "ufat change /safe"
osb_wait '^\[TERM\] change ok$' 3
assert_eq "files are made, changed and removed there too" "0" "$?"
osb_type "umount /safe"
osb_type "ucrypt close crypt0"
osb_wait '^\[TERM\] close crypt0: ok'
assert_eq "and it is closed" "0" "$?"
osb_type "omg-install --name attic --zone berlin --plain"
osb_wait '^\[TERM\] Which one is for OMG OS'
osb_type "vda"
osb_wait '^\[TERM\] OMG OS will be installed on vda, ' && osb_wait '^\[TERM\] To go on, type: erase vda'
osb_type "erase vda"
osb_wait '^\[TERM\] OMG OS is installed'
assert_eq "OMG OS is installed on an empty disk with such sectors" "0" "$?"
osb_type "shutdown" && osb_gone
assert_eq "the machine is switched off" "0" "$?"
osb_stop

"$osb_d/ufat" change "$osb_d/linux" > /dev/null
"$osb_d/ufat" list "$osb_d/linux" | sed 's/[^ -~]/?/g' > "$osb_d/list.txt"
assert_eq "both have what the same program makes on Linux" "$(cat "$osb_d/list.txt" "$osb_d/list.txt")" \
    "$(tr -d '\r' < "$OSB_LOG" | sed -n '/^\[TERM\] .*ufat list /,/^\[TERM\] list ok$/p' | grep -v '\$ ufat list ' | sed 's/^\[TERM\] //')"
dd if="$osb_d/stick.img" of="$osb_d/stick.part" bs=1M skip=1 count=280 status=none
dd if="$osb_d/disk.img" of="$osb_d/disk.part" bs=1M skip=1 count=40 status=none
osb_out=$(fsck.fat -n "$osb_d/stick.part" 2>&1)
assert_eq "fsck.fat finds nothing wrong on the stick" "0" "$?"
osb_out=$(fsck.exfat -n "$osb_d/disk.part" 2>&1)
assert_eq "nor fsck.exfat on the disk" "0" "$?"
assert_eq "nor does the map of its clusters have anything wrong" "" "$(exfat_look_at_map "$osb_d/disk.part")"
exfat_take_out "$osb_d/disk.part" "$osb_d/disk"
assert_eq "another reader finds what Linux makes" "" "$(diff -r "$osb_d/linux" "$osb_d/disk" 2>&1 | head -n 5)"
mcopy -s -n -i "$osb_d/stick.part" '::*' "$osb_d/stick/"
mv "$osb_d/linux/Straße nach Köln/smile 😀" "$osb_d/linux/Straße nach Köln/smile __"
assert_eq "on both" "" "$(diff -r "$osb_d/linux" "$osb_d/stick" 2>&1 | head -n 5)"
for osb_w in "5000 1000" "511 2" "12288 4096" "20000 100000"; do
    # shellcheck disable=SC2086
    set -- $osb_w
    head -c "$2" /dev/zero | tr '\0' "\\$(printf '%o' $(($1 % 251)))" | dd of="$osb_d/bytes" bs=64K seek="$1" oflag=seek_bytes conv=notrunc status=none
done
assert_eq "what is beside the bytes of the program stays" "" \
    "$(dd if="$osb_d/disk.img" bs=1M skip=41 count=1 status=none | cmp - "$osb_d/bytes" 2>&1)"
"$osb_d/locked" unwrap "$osb_d/safe.img" "$osb_d/fat.img" "other"
osb_out=$(fsck.fat -n "$osb_d/fat.img" 2>&1)
assert_eq "fsck.fat finds nothing wrong in the encrypted one" "0" "$?"
rm -rf "${osb_d:?}/stick"
mkdir "$osb_d/stick"
mcopy -s -n -i "$osb_d/fat.img" '::*' "$osb_d/stick/"
assert_eq "and the same files are there" "" "$(diff -r "$osb_d/linux" "$osb_d/stick" 2>&1 | head -n 5)"

# OMG OS on such a disk. No BIOS can read it.
[ -n "$osb_ovmf" ] || return
osb_large() {
    local name="$1" file="$2"
    shift 2
    osb_start "$name" - -M q35,pit=off,i8042=off -cpu max -bios "$osb_ovmf" "${osb_audio[@]}" \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial" -device qemu-xhci -device usb-kbd \
        -drive "if=none,id=os,format=raw,file=$file" -device "$@,drive=os,logical_block_size=4096,physical_block_size=4096"
}
osb_large large-installed "$osb_d/new.img" nvme,serial=1
osb_wait '^\[OMG-OS\] Console ready' && osb_wait '^\[OMG-OS\] USB .* keyboard$'
osb_type "cat /etc/hostname"
osb_wait '^\[TERM\] attic$'
assert_eq "the installed one starts from UEFI" "0" "$?"
osb_stop
assert_contains "nothing is wrong with its files" "0 problems" "$("$osb_d/locked" check "$osb_d/new.img" "" 2>&1)"

"$osb_d/locked" install "$osb_d/os.img" "$osb_d/new.img" "Zebra 42" 4096
# This controller takes 100 times 512 bytes at once, which is no whole number of sectors.
osb_large large-crypt "$osb_d/new.img" virtio-scsi-pci,max_sectors=100 -device scsi-hd
osb_wait 'unlock: asking for the password of sda3' && osb_wait '^\[OMG-OS\] USB .* keyboard$'
osb_type "Yebra 42"
osb_wait 'unlock: crypt0 is open' && osb_wait 'init (pid 1) ended, exit code 0'
assert_eq "so does one with encrypted files, after the password" "0" "$?"
osb_type "write kept.txt behind a password"
osb_wait '^\[TERM\] Saved'
assert_eq "a file is saved on it" "0" "$?"
osb_type "shutdown" && osb_gone
osb_stop
assert_contains "nothing is wrong with the files" "0 problems" "$("$osb_d/locked" check "$osb_d/new.img" "Zebra 42" 2>&1)"
assert_eq "and the new one can be read from outside" "behind a password" "$("$osb_d/locked" cat "$osb_d/new.img" "Zebra 42" /kept.txt 2>&1)"
}

osb_part_gpt() {
section "OMG-OS: a disk with a GPT"
export PATH="$PATH:/usr/sbin:/sbin" MTOOLS_SKIP_CHECK=1
if ! command -v mkfs.fat >/dev/null || ! command -v mcopy >/dev/null || ! command -v sfdisk >/dev/null; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "dosfstools, mtools and fdisk are installed" "OMG_OS_REQUIRE_QEMU is set and one of them is not there"
    else
        echo "  (skipped: dosfstools, mtools or fdisk is not installed)"
    fi
    return
fi

# Made by hand from what is in /usr/lib/boot: stage 1 with the sector of stage 2 in
# its bytes 432 to 439, stage 2 and the kernel in a partition for a BIOS, the loader
# in one for UEFI, and the files.
osb_d="$OSB_W/gpt"
mkdir -p "$osb_d"
truncate -s 128M "$osb_d/disk.img"
printf '%s\n' 'label: gpt' 'start=2048,size=16384,type=21686148-6449-6E6F-744E-656564454649' \
    'start=18432,size=131072,type=U' 'start=149504,size=28672,type=EDA1483A-C765-4D17-A9D8-7F614E070F28' \
    | sfdisk -q "$osb_d/disk.img"
"$OSB_W/image" get "$osb_img" /usr/lib/boot/bios.bin "$osb_d/bios.bin"
"$OSB_W/image" get "$osb_img" /usr/lib/boot/bootx64.efi "$osb_d/bootx64.efi"
{ head -c 432 "$osb_d/bios.bin"; printf '\000\010\000\000\000\000\000\000'; } \
    | dd of="$osb_d/disk.img" conv=notrunc status=none
tail -c +513 "$osb_d/bios.bin" | dd of="$osb_d/disk.img" bs=1M seek=1 conv=notrunc status=none
mkfs.fat -F 32 -s 1 --offset 18432 "$osb_d/disk.img" 65536 >/dev/null 2>&1
mmd -i "$osb_d/disk.img@@9M" ::/EFI ::/EFI/BOOT
mcopy -i "$osb_d/disk.img@@9M" "$osb_d/bootx64.efi" ::/EFI/BOOT/BOOTX64.EFI
dd if="$osb_img" of="$osb_d/disk.img" bs=1M skip=2 seek=73 count=14 conv=notrunc status=none
assert_contains "image.omg finds the files on it" ", 0 problems" "$("$OSB_W/image" check "$osb_d/disk.img")"
cp "$osb_d/disk.img" "$osb_d/hurt.img"
dd if=/dev/zero of="$osb_d/hurt.img" bs=512 seek=1 count=1 conv=notrunc status=none
dd if=/dev/zero of="$osb_d/hurt.img" bs=512 seek=149504 count=8 conv=notrunc status=none

(osb_try gpt-bios "it starts from a BIOS" "$osb_d/disk.img" -M q35 "${osb_audio[@]}" "${osb_full[@]}") &
(osb_try gpt-hurt "also when the first of the two tables is damaged, and where the files begin" "$osb_d/hurt.img" -M q35) &
# The other disk holds the same kernel and comes first.
(osb_try gpt-beside "next to a disk with the same system" - -M q35 \
    -drive "if=none,id=a,format=raw,file=$osb_img" -device ide-hd,drive=a,bus=ide.0 \
    -drive "if=none,id=b,format=raw,file=$osb_d/disk.img" -device ide-hd,drive=b,bus=ide.1,bootindex=0) &
if [ -n "$osb_ovmf" ]; then
    osb_try gpt-uefi "it starts from UEFI, as an NVMe disk" - -M q35 -bios "$osb_ovmf" \
        -drive "if=none,id=os,format=raw,file=$osb_d/disk.img" -device nvme,serial=1,drive=os
fi
wait
osb_check gpt-bios
osb_check gpt-hurt
assert_contains "and it says so" "The first block of the disk is damaged. There is a copy" "$(cat "$OSB_W/gpt-hurt.log")"
osb_check gpt-beside
[ -z "$osb_ovmf" ] || osb_check gpt-uefi
assert_eq "each time the files are those on the disk that was started from" "gpt-beside:1 gpt-bios:0 gpt-hurt:0${osb_ovmf:+ gpt-uefi:0}" \
    "$(for osb_f in "$OSB_W"/gpt-*.log; do
        printf '%s:%s\n' "$(basename "$osb_f" .log)" "$(sed -n 's/^\[OMG-OS\] Disk \([0-9]\): .* 128 MiB, has the files.*/\1/p' "$osb_f")"
    done | paste -sd' ')"
}

# === Files in memory ========================================================
#
# Linux is the reference again: the same file runs there.
osb_part_maps() {
section "OMG-OS: files in the memory of programs"
(osb_maps maps_one 1 -cpu max) &
(osb_maps maps_two 2 -M q35 -smp 2) &
(osb_maps maps_four 3 -cpu max -smp 4) &
(osb_maps_large) &
(osb_maps_power) &
(cd "$OSB_W" && timeout 20 ./umap > umap.linux 2>&1) &
wait
local osb_m osb_want
osb_want=$(cat "$OSB_W/umap.linux")
assert_contains "the calls for memory work on Linux" "maps done" "$osb_want"
osb_log="$OSB_W/maps_one.log"
assert_eq "every one of them gives the same on OMG OS" "$osb_want" "$(osb_shown umap)"
osb_log="$OSB_W/maps_two.log"
assert_eq "also with two cores, twice" "$osb_want
$osb_want" "$(osb_shown umap)"
osb_log="$OSB_W/maps_four.log"
assert_eq "and with four, three times" "$osb_want
$osb_want
$osb_want" "$(osb_shown umap)"
osb_log="$OSB_W/maps_large.log"
assert_eq "a file that is larger than what is left of the memory" \
    "room for it = 0|wrong = 0|and as its own = 1|the other memory = 3584|unmap = 0|close = 0|unlink = 0|maps done" \
    "$(osb_shown "umap big 2 9 14" | paste -sd '|')"
assert_eq "what msync made permanent is there after a power cut" "" "$(cat "$OSB_W/maps_power.res")"
for osb_m in one two four large power; do
    assert_eq "no fault was the kernel's: $osb_m" "" "$(grep '^\[PANIC\]\|^\[FAULT\]' "$OSB_W/maps_$osb_m.log")"
done
}

# === The Same as Linux ======================================================
# osb_same <name> <program> <times> [qemu options...]: run it so often on one machine.
osb_same() {
    local name="$1" program="$2" times="$3" i
    shift 3
    osb_start "$name" "$OSB_W/same.img" -snapshot "$@" -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
    osb_wait '^\[OMG-OS\] Console ready'
    for ((i = 1; i <= times; i++)); do
        osb_type "$program"
        osb_wait "^\[TERM\] $(osb_last "$program")\$" "$i"
    done
    osb_stop
}

# The last line that a program prints.
osb_last() {
    case $1 in
        uhunger) echo "hunger done" ;;
        uthreads) echo "threads done" ;;
        uepoll) echo "epoll done" ;;
        ufine) echo "fine done" ;;
        urest) echo "rest done" ;;
        ulimits) echo "limits done" ;;
        ufifo) echo "fifo done" ;;
        uholes) echo "holes done" ;;
        unotify) echo "notify done" ;;
        ushares) echo "shares done" ;;
        ucpu) echo "cpu done" ;;
        ulocks) echo "locks done" ;;
        uclock) echo "clock done" ;;
        uvdso*) echo "uvdso ended" ;;
        userve) echo "serve done" ;;
        uasync) echo "async done" ;;
        ucopy) echo "copy done" ;;
        uareas) echo "areas done" ;;
        utrace) echo "trace done" ;;
        useccomp) echo "seccomp done" ;;
        uipc) echo "ipc done" ;;
        uatonce) echo "at once done" ;;
        upinned) echo "pinned done" ;;
        uowntime) echo "own time done" ;;
        udumps) echo "dumps done" ;;
        uused) echo "used done" ;;
        upids) echo "pids done" ;;
        ufull) echo "full done" ;;
        useals) echo "seals done" ;;
        usplice) echo "splice done" ;;
        umore) echo "more done" ;;
        ulog) echo "log done" ;;
        utty) echo "tty done" ;;
        ulend*) echo "lending done" ;;
        uattrs*) echo "attributes done" ;;
        uatimes*) echo "times done" ;;
        uhandles*) echo "handles done" ;;
        upath*) echo "names done" ;;
        uopen2*) echo "ways done" ;;
        utmpfs*) echo "mounts done" ;;
        urseq*) echo "pieces done" ;;
        ulandlock*) echo "rules done" ;;
        *) echo "the end" ;;
    esac
}

# osb_as_linux <program> <name>:<times>...: what these machines have to have printed.
osb_as_linux() {
    local program="$1" m n i all want
    shift
    want=$(cat "$OSB_W/$program.linux")
    assert_eq "$program gets to its end on Linux" "$(osb_last "$program")" "$(tail -n 1 "$OSB_W/$program.linux")"
    for m in "$@"; do
        n=${m#*:}
        m=${m%:*}
        all="$want"
        for ((i = 1; i < n; i++)); do
            all="$all
$want"
        done
        osb_log="$OSB_W/$m.log"
        assert_eq "the same on OMG OS, $n times: $m" "$all" "$(osb_shown "$program")"
        assert_eq "no fault was the kernel's: $m" "" "$(grep '^\[PANIC\]\|^\[FAULT\]' "$osb_log")"
    done
}

# Threads and the locks that they wait on. What goes wrong there does so now and
# then, with several cores more often.
osb_part_threads() {
section "OMG-OS: threads"
(osb_same threads_one uthreads 2 -cpu max) &
(osb_same threads_two uthreads 4 -M q35 -smp 2 -m 64M) &
(osb_same threads_four uthreads 6 -cpu max -smp 4) &
(cd "$OSB_W" && timeout 20 ./uthreads > uthreads.linux 2>&1) &
wait
osb_as_linux uthreads threads_one:2 threads_two:4 threads_four:6
}

# Who gets a processor, and how soon. That can only be seen where there are processors to
# be had, so nothing else runs beside these machines (OSB_ALONE). Among four parts with
# others beside them one try after the other failed: the kernel was told late that a
# time had come.
osb_part_turns() {
section "OMG-OS: programs share the processors"
(osb_same shares_one ushares 1) &
(osb_same shares_four ushares 2 -M q35 -smp 4) &
wait
# not from here, because it needs root on Linux
cp tests/fixtures/os/ushares.expected "$OSB_W/ushares.linux"
osb_as_linux ushares shares_one:1 shares_four:2
}

# Waiting for many files and for time, and how exactly, calls that programs seldom
# make, locks on parts of files, files with several names or none, semaphores and messages
# between programs, what a program may use at most, and what it leaves behind when a signal
# ends it.
osb_part_calls() {
section "OMG-OS: epoll, timers, locks and names of files, messages, limits, and other calls"
# Those that look how exact times are, and later the others: all at once is too much for
# a computer with four processors.
(osb_same fine_one ufine 2) &
(osb_same fine_two ufine 2 -M q35 -smp 2) &
(osb_same cpu_two ucpu 2 -smp 2) &
wait
(osb_same epoll_two uepoll 2 -cpu max -smp 2) &
(osb_same locks_one ulocks 2 -cpu max) &
(osb_same locks_four ulocks 2 -M q35 -smp 4) &
(osb_same rest_one urest 2) &
(osb_same names_one unames 2 -cpu max) &
(osb_same names_two unames 2 -M q35 -smp 2 -m 64M) &
(osb_same fds_two ufds 2 -cpu max -smp 2) &
(osb_same fifo_two ufifo 2 -M q35 -smp 2) &
(osb_same holes_one uholes 2) &
(osb_same notify_one unotify 2) &
wait
(osb_same limits_two ulimits 2 -smp 2) &
(osb_same serve_two userve 2 -cpu max -smp 2) &
(osb_same async_two uasync 2 -M q35 -smp 2) &
(osb_same copy_one ucopy 2) &
(osb_same copy_four ucopy 3 -cpu max -smp 4) &
(osb_same areas_one uareas 2 -m 96M) &
(osb_same trace_one utrace 2 -cpu max) &
(osb_same trace_four utrace 3 -M q35 -smp 4) &
wait
(osb_same seccomp_one useccomp 2 -cpu max) &
(osb_same seccomp_four useccomp 3 -M q35 -smp 4) &
(osb_same hunger_one uhunger 2 -cpu max) &
(osb_same hunger_two uhunger 1 -M q35 -smp 2 -m 96M) &
wait
(osb_same ipc_one uipc 2 -cpu max) &
(osb_same ipc_four uipc 3 -M q35 -smp 4) &
wait
(osb_same atonce_one uatonce 1 -cpu max) &
(osb_same atonce_two uatonce 1 -M q35 -smp 2) &
(osb_same pinned_one upinned 2 -cpu max) &
wait
(osb_same pinned_four upinned 3 -M q35 -smp 4) &
(osb_same owntime_one uowntime 2) &
(osb_same owntime_two uowntime 2 -cpu max -smp 2) &
(osb_same used_two uused 2 -cpu max -smp 2) &
(osb_same pids_one upids 2) &
wait
(osb_same dumps_one udumps 2 -cpu max) &
(osb_same dumps_four udumps 3 -M q35 -cpu max -smp 4) &
(osb_same full_two ufull 2 -cpu max -smp 2) &
(osb_same full_four ufull 2 -M q35 -smp 4) &
wait
(osb_same seals_one useals 2) &
(osb_same splice_one usplice 2 -cpu max) &
(osb_same splice_four usplice 3 -M q35 -smp 4) &
(osb_same more_two umore 2 -cpu max -smp 2) &
(osb_same tty_two utty 3 -M q35 -smp 2) &
# Without a network, whose lines in the kernel's log come when they like.
(osb_same log_one ulog 2 -nic none) &
wait
(osb_same lend_one ulend 1 -cpu max) &
(osb_same lend_four ulend 2 -M q35 -smp 4) &
(osb_same lend_storm "ulend storm 1 60" 4 -cpu max -smp 2) &
(osb_same attrs_one uattrs 2) &
(osb_same attrs_shm "uattrs /dev/shm" 2 -cpu max -smp 2) &
(osb_same atimes_one uatimes 2 -cpu max) &
(osb_same atimes_shm "uatimes /dev/shm" 2 -smp 2) &
wait
# Each in a directory that it makes, on the disk and in memory.
(osb_same handles_disk "uhandles /d" 2) &
(osb_same handles_shm "uhandles /dev/shm" 2 -smp 2) &
(osb_same path_disk "upath /d" 2 -cpu max -smp 2) &
(osb_same path_shm "upath /dev/shm" 2) &
wait
(osb_same open2_disk "uopen2 /d" 2 -cpu max) &
(osb_same open2_shm "uopen2 /dev/shm" 2 -smp 2) &
(osb_same tmpfs_one "utmpfs /d" 2 -smp 2) &
(osb_same tmpfs_others "utmpfs /d /bin/upath" 1) &
wait
(osb_same rseq_one urseq 1) &
(osb_same rseq_four urseq 3 -M q35 -cpu max -smp 4) &
(osb_same landlock_disk "ulandlock /d" 2 -cpu max -smp 4) &
(osb_same landlock_shm "ulandlock /dev/shm" 2 -M q35) &
wait
local osb_p osb_n
for osb_p in uepoll ufine ucpu ulocks urest unames ufds ufifo uholes unotify ulimits userve uasync ucopy uareas utrace useccomp uipc uowntime uused ufull useals usplice umore utty; do
    (cd "$OSB_W" && timeout 20 "./$osb_p" > "$osb_p.linux" 2>&1)
done
osb_as_linux uepoll epoll_two:2
osb_as_linux ufine fine_one:2 fine_two:2
# not from here, because these need root on Linux
cp tests/fixtures/os/uatonce.expected "$OSB_W/uatonce.linux"
osb_as_linux uatonce atonce_one:1 atonce_two:1
cp tests/fixtures/os/upinned.expected "$OSB_W/upinned.linux"
osb_as_linux upinned pinned_one:2 pinned_four:3
cp tests/fixtures/os/udumps.expected "$OSB_W/udumps.linux"
osb_as_linux udumps dumps_one:2 dumps_four:3
cp tests/fixtures/os/upids.expected "$OSB_W/upids.linux"
osb_as_linux upids pids_one:2
cp tests/fixtures/os/ulend.expected "$OSB_W/ulend.linux"
osb_as_linux ulend lend_one:1 lend_four:2
osb_log="$OSB_W/lend_storm.log"
assert_eq "programs that are killed while they have locks that lend, or wait for one, 4 times" \
    "4 mistakes = 0" "$(osb_shown "ulend storm 1 60" | grep -v "^lending done" | sort | uniq -c | sed 's/^ *//')"
assert_eq "no fault was the kernel's: lend_storm" "" "$(grep '^\[PANIC\]\|^\[FAULT\]' "$osb_log")"
cp tests/fixtures/os/uattrs.expected "$OSB_W/uattrs.linux"
osb_as_linux uattrs attrs_one:2
cp tests/fixtures/os/uatimes.expected "$OSB_W/uatimes.linux"
osb_as_linux uatimes atimes_one:2
for osb_p in attrs atimes; do
    osb_log="$OSB_W/${osb_p}_shm.log"
    assert_eq "$osb_p of files in memory, 2 times" "$(cat "tests/fixtures/os/u$osb_p.expected"{,})" "$(osb_shown "u$osb_p /dev/shm")"
    assert_eq "no fault was the kernel's: ${osb_p}_shm" "" "$(grep '^\[PANIC\]\|^\[FAULT\]' "$osb_log")"
done
for osb_p in handles path open2 landlock; do
    for osb_n in disk:/d shm:/dev/shm; do
        osb_log="$OSB_W/${osb_p}_${osb_n%:*}.log"
        assert_eq "the same as on Linux: u$osb_p ${osb_n#*:}, 2 times" "$(cat "tests/fixtures/os/u$osb_p.expected"{,})" "$(osb_shown "u$osb_p ${osb_n#*:}")"
        assert_eq "no fault was the kernel's: u$osb_p ${osb_n#*:}" "" "$(grep '^\[PANIC\]\|^\[FAULT\]' "$osb_log")"
    done
done
osb_log="$OSB_W/tmpfs_one.log"
assert_eq "directories in memory as on Linux: utmpfs /d, 2 times" "$(cat tests/fixtures/os/utmpfs.expected{,})" "$(osb_shown "utmpfs /d")"
assert_eq "no fault was the kernel's: utmpfs /d" "" "$(grep '^\[PANIC\]\|^\[FAULT\]' "$osb_log")"
osb_log="$OSB_W/tmpfs_others.log"
assert_eq "and in such a directory all of upath" "$(cat tests/fixtures/os/upath.expected; printf 'it = 0\nout = 0\nmounts done\n')" "$(osb_shown "utmpfs /d /bin/upath")"
cp tests/fixtures/os/urseq.expected "$OSB_W/urseq.linux"
osb_as_linux urseq rseq_one:1 rseq_four:3
osb_as_linux uowntime owntime_one:2 owntime_two:2
osb_as_linux ufull full_two:2 full_four:2
# nor this one, which uses up all of the memory.
cp tests/fixtures/os/uhunger.expected "$OSB_W/uhunger.linux"
osb_as_linux uhunger hunger_one:2 hunger_two:1
osb_as_linux ucpu cpu_two:2
osb_as_linux ulocks locks_one:2 locks_four:2
osb_as_linux urest rest_one:2
osb_as_linux unames names_one:2 names_two:2
osb_as_linux ufds fds_two:2
osb_as_linux ufifo fifo_two:2
osb_as_linux uholes holes_one:2
osb_as_linux uused used_two:2
osb_as_linux useals seals_one:2
osb_as_linux usplice splice_one:2 splice_four:3
osb_as_linux umore more_two:2
osb_as_linux utty tty_two:3
cp tests/fixtures/os/ulog.expected "$OSB_W/ulog.linux"
osb_as_linux ulog log_one:2
osb_as_linux unotify notify_one:2
osb_as_linux ulimits limits_two:2
osb_as_linux userve serve_two:2
osb_as_linux uipc ipc_one:2 ipc_four:3
osb_as_linux uasync async_two:2
osb_as_linux uareas areas_one:2
osb_as_linux ucopy copy_one:2 copy_four:3
osb_as_linux utrace trace_one:2 trace_four:3
osb_as_linux useccomp seccomp_one:2 seccomp_four:3
}

# === The Clock ==============================================================
# Setting and steering it, and what waits for it. The Linux that runs this suite keeps
# its time: uclock.expected is from another one.
osb_part_clock() {
section "OMG-OS: the clock is set and steered"
(osb_same clock_one uclock 1) &
(osb_same clock_two uclock 1 -M q35 -smp 2) &
(osb_same clock_look "uvdso all" 1 -cpu max -smp 2) &
(osb_same clock_race "uvdso set 5000" 2 -smp 4) &
(
    osb_start clock_chip "$OSB_W/same.img" -snapshot -rtc base=2020-02-29T23:59:59 -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
    osb_wait '^\[OMG-OS\] Console ready'
    osb_type "uclock look"
    osb_wait '^\[TERM\] a little later than that = 158' || echo "it does not begin with what the chip says"
    osb_type "uclock set"
    osb_wait '^\[TERM\] set to 2030 = 0$' || echo "the time cannot be set"
    osb_type "reboot"
    osb_wait '^\[OMG-OS\] Console ready' 2 || echo "it does not start again"
    osb_type "uclock look"
    osb_wait '^\[TERM\] a little later than that = yes$' || echo "the time is lost"
    osb_stop
) > "$OSB_W/clock_chip.res" &
wait
cp tests/fixtures/os/uclock.expected "$OSB_W/uclock.linux"
osb_as_linux uclock clock_one:1 clock_two:1
assert_eq "the clock chip has the new time after a restart" "" "$(cat "$OSB_W/clock_chip.res")"
osb_log="$OSB_W/clock_look.log"
assert_eq "programs look at the clock without a system call, as on Linux" "$(cat tests/fixtures/os/uvdso.expected)" "$(osb_shown "uvdso all")"
osb_log="$OSB_W/clock_race.log"
assert_eq "it never goes back, on any core, whoever sets and steers it" "somebody saw the clock go back = 0
enough looks = 1
uvdso ended
somebody saw the clock go back = 0
enough looks = 1
uvdso ended" "$(osb_shown "uvdso set 5000")"
assert_eq "no fault was the kernel's: looking at the clock" "" "$(grep -h '^\[PANIC\]\|^\[FAULT\]' "$OSB_W/clock_look.log" "$OSB_W/clock_race.log")"
}

# === Power Cuts =============================================================
osb_part_power() {
section "OMG-OS: the power goes while a program writes"
osb_power > "$OSB_W/power.res"
osb_report power 2
}

# === Power ==================================================================
# osb_acpi <name> [qemu options...]: a machine for one of these checks.
osb_acpi() {
    local name="$1"
    shift
    osb_start "$name" "$osb_img" -snapshot "$@" \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
    osb_wait '^\[OMG-OS\] Console ready'
}

osb_part_acpi() {
section "OMG-OS: what the ACPI tables say, and the power button"

osb_acpi acpi_pc -M pc -smp 3
assert_contains "finds three processors on a PC board" "(0 bad), 3 processors, 1 I/O APICs, off=1" "$(cat "$OSB_LOG")"
osb_monitor "system_powerdown"
osb_off "the power button switches it off"

osb_acpi acpi_q35 -M q35 -smp 2
assert_contains "finds two processors on a Q35 board" "(0 bad), 2 processors, 1 I/O APICs, off=1 restart=1" "$(cat "$OSB_LOG")"
osb_type "acpi"
osb_wait '^\[TERM\] The power button shuts the system down'
assert_contains "acpi lists the tables" "[TERM] APIC  at 0x" "$(cat "$OSB_LOG")"
osb_type "reboot"
osb_wait '^\[OMG-OS\] Console ready' 2
assert_eq "restarts through the reset register" "0" "$?"
osb_type "shutdown"
osb_off "and shutdown switches it off"

osb_acpi acpi_none -M pc,acpi=off
assert_contains "does without the tables" "ACPI: no tables" "$(cat "$OSB_LOG")"
osb_type "reboot"
osb_wait '^\[OMG-OS\] Console ready' 2
assert_eq "restarts without them" "0" "$?"
osb_type "shutdown"
osb_wait '^\[OMG-OS\] This machine did not switch itself off'
assert_eq "and says when it cannot switch itself off" "0" "$?"
osb_stop

osb_start firmware "$OSB_W/firmware.img" -snapshot -M pc -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
osb_wait '^\[OMG-OS\] Console ready'
osb_type "ufirmware"
osb_wait '^\[TERM\] press$' && osb_monitor "system_powerdown"
osb_wait '^\[TERM\] plug$' && osb_monitor "device_add e1000,id=one"
osb_wait '^\[TERM\] plug another$' && osb_monitor "device_add e1000,id=two"
osb_wait '^\[TERM\] events done$'
osb_log="$OSB_LOG"
assert_eq "a program can look after hardware: registers, tables, events, batteries" \
    "$(cat tests/fixtures/os/ufirmware.expected)" "$(osb_shown ufirmware)"
osb_monitor "system_powerdown"
osb_off "and when it has ended, the power button is the kernel's again"

# A notebook, as far as QEMU can be one: tests/power/qemu.asl.
# Its processor has the instruction for sleeping deeply, and forgets the number for how deep.
osb_start notebook "$OSB_W/notebook.img" -snapshot -M pc -cpu max -fw_cfg "name=opt/omgos/cmdline,string=console=serial idle=any" \
    -serial null -serial null -serial null -acpitable file=tests/power/qemu.aml
osb_wait '^\[TERM\] press lid$' && osb_monitor "o /b 0x3ef 1" && osb_monitor "device_add e1000,id=lid,addr=4"
# Long enough for the clocks to stand still.
osb_wait '^\[OMG-OS\] At rest' && sleep 2
osb_monitor "o /b 0x3ef 0"
osb_monitor "device_add e1000,id=lid2,addr=6"
osb_wait '^\[TERM\] press power$' && osb_wait '^\[OMG-OS\] At rest' 2 && osb_monitor "system_powerdown"
osb_wait '^\[TERM\] press key$' && osb_wait '^\[OMG-OS\] At rest' 3 && osb_monitor "sendkey a"
osb_wait '^\[TERM\] press cable$' && osb_monitor "device_add e1000,id=cable,addr=5"
osb_wait '^\[TERM\] press button$' && osb_monitor "system_powerdown"
osb_wait '^\[TERM\] press button and empty$' && osb_monitor "system_powerdown"
osb_wait '^\[OMG-OS\] At rest' 4 && osb_monitor "o /b 0x2ff 1"
osb_wait '^\[TERM\] power done$'
assert_eq "its lid, its cable and its battery are known, it rests, and it is switched off in time" \
    "$(cat tests/power/onboard.expected)" "$(tr -d '\r' < "$OSB_LOG" | sed -n 's/^\[TERM\] //p' | sed -n '/^at first$/,/^power done$/p')"
osb_stop
}

# === The computer at rest ===================================================
# osb_still <name> [qemu options...]: all other programs stand still, and the processor has
# nothing to do. In <name>.used is how long QEMU has run in six of its twelve seconds, in hundredths.
osb_still() {
    local name="$1" before
    shift
    osb_start "$name" "$OSB_W/still.img" -snapshot -fw_cfg "name=opt/omgos/cmdline,string=console=serial" "$@"
    osb_wait '^\[TERM\] press key$' && osb_monitor "sendkey a"
    osb_wait '^\[TERM\] press button$' && osb_monitor "mouse_button 1" && sleep 0.2 && osb_monitor "mouse_button 0"
    if osb_wait '^\[TERM\] resting$'; then
        sleep 1
        before=$(awk '{ print $14 + $15 }' "/proc/$OSB_PID/stat")
        sleep 6
        awk -v before="$before" '{ print $14 + $15 - before }' "/proc/$OSB_PID/stat" > "$OSB_W/$name.used"
    fi
    osb_wait '^\[TERM\] still done$'
    osb_stop
}

# Again and again for a moment, while programs make random system calls.
osb_rests() {
    osb_start rests "$OSB_W/rests.img" -snapshot -M q35 -smp 3 -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
    osb_wait '^\[OMG-OS\] Console ready'
    osb_type "urests 700 20"
    osb_wait '^\[TERM\] rests over$'
    osb_type "shutdown"
    osb_gone || osb_stop
}

osb_part_rest() {
section "OMG-OS: the computer at rest"

local osb_names="still_pc still_usb" osb_title osb_used
(osb_rests) &
osb_pids=($!)
(osb_still still_pc -M pc -smp 3) &
osb_pids+=($!)
(osb_still still_usb -M q35,pit=off -device qemu-xhci -device usb-kbd -device usb-mouse) &
osb_pids+=($!)
wait "${osb_pids[@]}"
for osb_m in $osb_names; do
    osb_title="three processors and an old keyboard"
    [ "$osb_m" = still_usb ] && osb_title="no 8254 and a keyboard on USB"
    osb_used=$(cat "$OSB_W/$osb_m.used" 2>/dev/null)
    assert_eq "programs, clocks and the screen stand still, and go on: $osb_title" \
        "$(cat tests/fixtures/os/ustill.expected)" \
        "$(tr -d '\r' < "$OSB_W/$osb_m.log" | sed -n 's/^\[TERM\] //p' | sed -n '/^still begins$/,/^still done$/p' | grep -v '^$')"
    # While a program waits and the timer ticks, it is ten times as much.
    assert_eq "  the processor has next to nothing to do" "yes" "$([ "${osb_used:-999}" -lt 25 ] && echo yes || echo "$osb_used hundredths of 6 s")"
done
osb_log="$OSB_W/rests.log"
assert_eq "it rests again and again in the middle of random system calls" $'storm over\nit has rested often enough\nrests that did not work = 0\nthe storm ended with = 0\nrests over' \
    "$(osb_shown "urests 700 20" | grep -v '^round ')"
assert_eq "and no fault was the kernel's" "" "$(grep '^\[FAULT\]\|^\[PANIC\]\|^BUG' "$osb_log")"
}

# === Network cards ==========================================================
osb_part_network() {
section "OMG-OS: every network card it has a driver for"

# The full self-test sends 300 frames through the card and back, and checks
# that it interrupts. The run above did so with QEMU's default card.
osb_nic() {
    osb_try "$1" "$2" "$osb_img" "${osb_audio[@]}" -nic "$3" \
        -fw_cfg "name=opt/omgos/cmdline,string=selftest=full"
}
osb_nics="nic82545 nic82544 nic82574 nic82576 nic8139 nonic"
osb_pids=()
(osb_nic nic82545 "Intel 82545EM" user,model=e1000-82545em) &
osb_pids+=($!)
(osb_nic nic82544 "Intel 82544GC" user,model=e1000-82544gc) &
osb_pids+=($!)
(osb_nic nic82574 "Intel 82574L" user,model=e1000e) &
osb_pids+=($!)
(osb_nic nic82576 "Intel 82576" user,model=igb) &
osb_pids+=($!)
(osb_nic nic8139 "Realtek RTL8139C+" user,model=rtl8139) &
osb_pids+=($!)
(osb_nic nonic "no card at all" none) &
osb_pids+=($!)
wait "${osb_pids[@]}"
for osb_m in $osb_nics; do
    osb_check "$osb_m"
    case "$osb_m" in
        nonic) osb_want="skip net-loopback" ;;
        *) osb_want="ok   net-loopback" ;;
    esac
    assert_contains "  $osb_want" "[SELFTEST] $osb_want" "$(cat "$OSB_W/$osb_m.log")"
done
}

# === A fault the kernel cannot survive ======================================
osb_part_panic() {
section "OMG-OS: a kernel panic"

osb_start panic "$osb_img" -snapshot -smp 2 -fw_cfg "name=opt/omgos/cmdline,string=fault=panic"
for ((osb_i = 0; osb_i < OSB_TIMEOUT * 10; osb_i++)); do
    grep -q 'the machine has stopped' "$OSB_LOG" && break
    sleep 0.1
done
osb_ask "screendump $OSB_W/panic.ppm"
osb_stop
assert_contains "COM1 says what happened and where" \
    "[PANIC] page fault: write to 0x0 (not mapped) in task sys/console (pid 0) at rip 0x" "$(cat "$OSB_W/panic.log")"
assert_eq "and in which proc, and who called that" "1 1" \
    "$(grep -c '^\[PANIC\] .* (kernel_main+0x[0-9A-F]*)' "$OSB_W/panic.log") $(grep -c '^\[PANIC\]  called from 0x[0-9A-F]* _start+0x' "$OSB_W/panic.log")"
assert_eq "and so does the screen" "panic box" "$(osb_screen "$OSB_W/panic.ppm")"

# What it leaves for the next kernel, which comes up by itself when it is told to: see
# tools/os/kernel/laststop.omg.
{ cat tests/fixtures/os/rawlib.omg; tail -n +2 tests/fixtures/os/ustops.omg; } > "$OSB_W/ustops.omg"
"$OMG_NATIVE" --build --raw "$OSB_W/ustops.omg" "$OSB_W/ustops" >/dev/null 2>&1
"$OMG_NATIVE" --build tools/crash/crash.omg "$OSB_W/omg-crash" >/dev/null 2>&1
osb_build=$("$OSB_W/build_os" --add "$OSB_W/ustops=bin/ustops" --add "$OSB_W/omg-crash=bin/omg-crash" --add tests/crash/stopped=bin/stopped "$OSB_W/stops" 2>&1)
assert_contains "a disk with programs that look for that builds" "13 files" "$osb_build"

# osb_again <pattern> <how often>: as osb_wait, but a panic is what is wanted here.
osb_again() {
    local i
    for ((i = 0; i < OSB_TIMEOUT * 10; i++)); do
        [ "$(grep -c -- "$1" "$OSB_LOG")" -ge "$2" ] && return 0
        kill -0 "$OSB_PID" 2>/dev/null || return 1
        sleep 0.1
    done
    osb_in_vain "$1"
}
# osb_stops <name> [qemu options...]: a panic, a reset by hand, and a start as it should be
osb_stops() {
    local name="$1"
    shift
    osb_start "$name" "$OSB_W/stops.img" -snapshot "$@" -fw_cfg "name=opt/omgos/cmdline,string=console=serial panic=2"
    osb_again '^\[OMG-OS\] Console ready' 1
    osb_type "ustops"
    osb_again '^\[TERM\] stops done' 1
    osb_type "ustops crash"
    osb_again '^\[OMG-OS\] Console ready' 2
    osb_type "ustops"
    osb_again '^\[TERM\] stops done' 2
    osb_type "ustops wait"
    osb_again '^\[TERM\] stops waits' 1
    osb_ask "system_reset"
    osb_again '^\[OMG-OS\] Console ready' 3
    osb_type "ustops"
    osb_again '^\[TERM\] stops done' 3
    osb_type "reboot"
    osb_again '^\[OMG-OS\] Console ready' 4
    osb_type "ustops"
    osb_again '^\[TERM\] stops done' 4
    osb_type "ustops crash"
    osb_again '^\[OMG-OS\] Console ready' 5
    osb_type "omg-crash --service"
    osb_again '^\[TERM\] /var/log/crash/' 1
    osb_type "omg-crash"
    osb_again '^\[TERM\] 1  ' 1
    osb_type "ustops"
    osb_again '^\[TERM\] stops done' 5
    osb_stop
}
# osb_reported <name> [qemu options...]: a program goes wrong, and omg-crash tells why
osb_reported() {
    local name="$1"
    shift
    osb_start "$name" "$OSB_W/stops.img" -snapshot "$@" -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
    osb_wait '^\[OMG-OS\] Console ready'
    osb_type "stopped"
    osb_type "omg-crash --service"
    osb_type "omg-crash"
    osb_wait '^\[TERM\] nothing has crashed'
    osb_type "stopped"
    osb_wait 'omg-crash: /var/log/crash/'
    osb_type "omg-crash show"
    osb_wait '^\[TERM\] 000000400000'
    osb_stop
}
# osb_locked <name> <processors>: one of them takes the kernel lock and keeps it.
osb_locked() {
    osb_start "$1" "$osb_img" -snapshot -smp "$2" -fw_cfg "name=opt/omgos/cmdline,string=fault=lock watchdog_thresh=2"
    osb_again 'the machine has stopped' 1
    osb_stop
}
(osb_stops stops_bios -smp 2) &
if [ -n "$osb_ovmf" ]; then (osb_stops stops_uefi -M q35 -m 256M -bios "$osb_ovmf") & fi
(osb_reported reported_one) &
(osb_reported reported_four -M q35 -cpu max -smp 4) &
(osb_locked locked_two 2) &
(osb_locked locked_four 4) &
wait
local osb_m
for osb_m in bios ${osb_ovmf:+uefi}; do
    assert_eq "what the last kernel wrote, after a panic and a reset: $osb_m" "$(cat tests/fixtures/os/ustops.expected)" \
        "$(tr -d '\r' < "$OSB_W/stops_$osb_m.log" | sed -n 's/^\[TERM\] //p' | sed -n '/\$ ustops$/,/^stops done/p' | grep -v '\$ ustops$')"
    assert_contains "omg-crash makes a report of it: $osb_m" "  the kernel stopped with a fault: a program asked for it: /proc/sysrq-trigger" \
        "$(grep '^\[TERM\] 1  ' "$OSB_W/stops_$osb_m.log")"
    assert_eq "and the kernel says so at its start: $osb_m" "The kernel stopped with a fault the last time: /sys/fs/pstore/dmesg-ramoops-0
The last time the machine came to no end: /sys/fs/pstore/console-ramoops-0
The kernel stopped with a fault the last time: /sys/fs/pstore/dmesg-ramoops-0" \
        "$(tr -d '\r' < "$OSB_W/stops_$osb_m.log" | sed -n 's/^\[OMG-OS\] \(The .*last time.*\)/\1/p')"
done
for osb_m in one four; do
    osb_log="$OSB_W/reported_$osb_m.log"
    assert_eq "a program that a signal has ended gets a report: $osb_m" "$(grep '^#\|^Why' tests/crash/stopped.expected)" \
        "$(tr -d '\r' < "$osb_log" | sed -n 's/^\[TERM\] //p' | awk '/^Why/ && length == 127 { getline more; $0 = $0 more } /^#|^Why/')"
    assert_eq "no fault was the kernel's: reported_$osb_m" "" "$(grep '^\[PANIC\]\|^\[FAULT\]\|^BUG' "$osb_log")"
done
for osb_m in two four; do
    assert_contains "a core that keeps the kernel lock says so, with $osb_m" \
        "[PANIC] this core has had the kernel lock for too long in task sys/console (pid 0) at rip 0x" "$(cat "$OSB_W/locked_$osb_m.log")"
    assert_eq "and where: $osb_m" "1" "$(grep -c '^\[PANIC\] this core .* (kernel_main+0x[0-9A-F]*)' "$OSB_W/locked_$osb_m.log")"
done
}

# === Several cores ==========================================================
osb_part_cores() {
section "OMG-OS: several processor cores"

(osb_try cores_max "three cores with every feature QEMU has" "$osb_img" -cpu max -smp 3 "${osb_audio[@]}") &
(osb_try cores_two "two of four cores, as cpus=2 says" "$osb_img" -smp 4 -fw_cfg "name=opt/omgos/cmdline,string=cpus=2") &
(osb_try cores_many "twenty cores, more than it can use" "$osb_img" -smp 20) &
wait
for osb_m in "cores_max 3 of 3" "cores_two 2 of 4" "cores_many 16 of 20"; do
    osb_check "${osb_m%% *}"
    assert_contains "and it uses ${osb_m#* }" "Processor cores: ${osb_m#* }" "$(cat "$OSB_W/${osb_m%% *}.log")"
done

cp "$OSB_W/spawn.img" "$OSB_W/cores.img"
osb_start cores "$OSB_W/cores.img" -M q35 -cpu max -smp 4 "${osb_audio[@]}" \
    -fw_cfg "name=opt/omgos/cmdline,string=console=serial selftest=full"
osb_wait '^\[OMG-OS\] Console ready'
osb_verdict=$(osb_result "$OSB_LOG")
case "$osb_verdict" in
    *"RESULT PASS "*" fail=0 skip=0") pass "four cores, self-test with nothing skipped: ${osb_verdict#*RESULT }" ;;
    *) fail "four cores, self-test with nothing skipped" "$osb_verdict $(osb_tail "$OSB_LOG")" ;;
esac
osb_type "ucores"
osb_wait '^\[TERM\] cores done'
osb_type "ucores all"
osb_wait '^\[TERM\] used = '
osb_type "uavx"
osb_wait '^\[TERM\] avx done'
osb_type "lscpu"
osb_wait '^\[TERM\] 3 .*%'
osb_type "reboot"
osb_wait '^\[OMG-OS\] Console ready' 2
assert_eq "it starts again with all of them" "2" "$(grep -c '^\[OMG-OS\] Processor cores: 4 of 4' "$OSB_LOG")"
osb_type "shutdown"
osb_off "and switches off"
osb_log="$OSB_W/cores.log"
(cd "$OSB_W" && timeout 60 ./ucores > ucores.linux 2>&1; timeout 20 ./uavx > uavx.linux4 2>&1)
assert_eq "many programs at once do not get in each other's way" "$(cat "$OSB_W/ucores.linux")" "$(osb_shown ucores)"
assert_eq "and four that compute get a core each" $'cores = 4\nused = 4' "$(osb_shown "ucores all")"
assert_eq "every program has the AVX registers for itself on all cores" "$(cat "$OSB_W/uavx.linux4")" "$(osb_shown uavx)"
assert_contains "lscpu shows the cores" "Cores:    4 of 4" "$(osb_shown lscpu)"
assert_eq "no fault was the kernel's" "" "$(grep '^\[PANIC\]' "$osb_log")"
}

# === UEFI ===================================================================
osb_part_uefi() {
section "OMG-OS: started by UEFI"

if [ -z "$osb_ovmf" ] && [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
    fail "OVMF is installed" "OMG_OS_REQUIRE_QEMU is set and there is no OVMF.fd"
elif [ -z "$osb_ovmf" ]; then
    echo "  (skipped: OVMF is not installed)"
else
    (
        osb_start uefi-blind "$osb_img" -snapshot -bios "$osb_ovmf" -vga none
        for ((osb_i = 0; osb_i < OSB_TIMEOUT * 10; osb_i++)); do
            grep -q 'BdsDxe: failed to start' "$OSB_LOG" && break
            sleep 0.1
        done
        osb_stop
    ) &
    (osb_try uefi-old "an older board, with an IDE disk" "$osb_img" -bios "$osb_ovmf") &
    (osb_try uefi-nvme "an NVMe disk, and no old timer chip" - -bios "$osb_ovmf" -M q35,pit=off \
        -vga none -device VGA,edid=off \
        -drive "if=none,id=os,format=raw,file=$osb_img" -device nvme,serial=1,drive=os) &
    # What the screen says about itself, from the firmware to a program.
    (osb_start uefi-edid "$OSB_W/edid.img" -snapshot -bios "$osb_ovmf" \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
        osb_wait '^\[OMG-OS\] Console ready' && osb_type "screen-size" && osb_wait '^\[TERM\] screen '
        osb_stop) &
    # A program writes to nearly all of the memory, and the machine starts again at once.
    (osb_start uefi-left "$OSB_W/firmware.img" -snapshot -bios "$osb_ovmf" -M q35 -m 256M -smp 2 \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
        osb_wait '^\[OMG-OS\] Console ready' && osb_type "uleft" && osb_wait '^\[OMG-OS\] Console ready' 2
        osb_stop) &
    # (QEMU says no more than 50 pictures in a second in the plain way.)
    (osb_try uefi-fine "a screen with 3840 x 2160" "$osb_img" -bios "$osb_ovmf" -vga none \
        -device VGA,vgamem_mb=64,xres=3840,yres=2160,refresh_rate=50000) &
    # What a PC made today looks like when it is started from a stick: no old
    # timer chip, no old keyboard controller, everything on USB, and a wide screen.
    cp "$osb_img" "$OSB_W/uefi.img"
    osb_start uefi - -M q35,pit=off,i8042=off -smp 4 -bios "$osb_ovmf" "${osb_audio[@]}" "${osb_full[@]}" \
        -drive "if=none,id=os,format=raw,file=$OSB_W/uefi.img" -device qemu-xhci -device usb-storage,drive=os \
        -device usb-kbd -vga none -device VGA,xres=1920,yres=1080
    osb_wait '^\[OMG-OS\] Console ready' && osb_wait '^\[OMG-OS\] USB .* keyboard$'
    assert_contains "UEFI starts the loader from the same disk image" "[BOOT] UEFI loader" "$(cat "$OSB_LOG")"
    assert_contains "the loader finds the ACPI tables" "[BOOT] ACPI tables: RSDP at 0x" "$(cat "$OSB_LOG")"
    assert_contains "and all processor cores start" "Processor cores: 4 of 4" "$(cat "$OSB_LOG")"
    osb_verdict=$(osb_result "$OSB_LOG")
    case "$osb_verdict" in
        *"RESULT PASS "*" fail=0 skip=0") pass "self-test with nothing skipped: ${osb_verdict#*RESULT }" ;;
        *) fail "self-test with nothing skipped" "$osb_verdict $(osb_tail "$OSB_LOG")" ;;
    esac
    osb_ask "screendump $OSB_W/uefi.ppm"
    osb_type "write uefi.txt from uefi"
    osb_wait '^\[TERM\] Saved' && osb_type "reboot" && osb_wait '^\[OMG-OS\] Console ready' 2 \
        && osb_wait '^\[OMG-OS\] USB .* keyboard$' 2
    assert_eq "a file is saved and the machine starts again" "0" "$?"
    osb_type "cat uefi.txt"
    osb_wait '^\[TERM\] from uefi$'
    assert_eq "the file is still there after the reboot" "0" "$?"
    osb_stop
    assert_eq "the console is as large as the screen says it is" "text" \
        "$(osb_screen "$OSB_W/uefi.ppm" "1920 1080")"

    wait
    osb_check uefi-old
    osb_check uefi-nvme
    osb_check uefi-fine
    assert_contains "and its letters are twice as large" "Console ready (3840x2160, 239 by 71 characters)" \
        "$(cat "$OSB_W/uefi-fine.log")"
    assert_contains "a screen that does not say its size gets that of the firmware" \
        "[BOOT] Screen 1280x800x32" "$(cat "$OSB_W/uefi-nvme.log")"
    assert_contains "one that does say it gets that, and programs know how large it is" \
        "screen [1600, 900] [344, 194]" "$(cat "$OSB_W/uefi-edid.log")"
    assert_eq "after a restart the firmware finds nothing in the memory that it takes for its own" \
        "pieces with something in them = 1, 2 starts" \
        "$(tr -d '\r' < "$OSB_W/uefi-left.log" | sed -n 's/^\[TERM\] \(pieces .*\)/\1/p'), $(grep -c '^\[OMG-OS\] Console ready' "$OSB_W/uefi-left.log") starts"
    assert_contains "without a screen it says so" \
        "[BOOT] FATAL: the firmware has no graphics output" "$(cat "$OSB_W/uefi-blind.log")"
    assert_contains "and the firmware goes on" "BdsDxe: failed to start" "$(cat "$OSB_W/uefi-blind.log")"
fi
}

# === The test itself ========================================================
osb_part_broken() {
section "OMG-OS: a broken kernel is caught"

# The scheduler never switches tasks away on a timer tick, and ring 0
# ignores read-only pages. The second one forgets the SSE registers of the
# task it switches to. They are built from a source of their own: other parts
# build from the common one at the same time, and later.
rm -rf "$OSB_W/wrong"
mkdir -p "$OSB_W/wrong"
cp "$OSB_W/build_os" "$OSB_W/wrong/build_os"
cp -r tools/os/kernel tools/os/efi "$OSB_W/wrong/"
sed 's/ahead <= far \* tsc_per_us/0 == 0/' \
    tools/os/kernel/mem_sched.omg > "$OSB_W/wrong/kernel/mem_sched.omg"
sed 's/ | CR0_WP//' \
    tools/os/kernel/vmm.omg > "$OSB_W/wrong/kernel/vmm.omg"
"$OSB_W/wrong/build_os" "$OSB_W/broken" >/dev/null 2>&1
cp tools/os/kernel/vmm.omg "$OSB_W/wrong/kernel/vmm.omg"
sed 's/^ *cpu_fxrstor(.*$//' tools/os/kernel/mem_sched.omg > "$OSB_W/wrong/kernel/mem_sched.omg"
"$OSB_W/wrong/build_os" "$OSB_W/broken2" >/dev/null 2>&1
osb_start broken "$OSB_W/broken.img" -snapshot \
    -fw_cfg "name=opt/omgos/cmdline,string=selftest=full"
osb_wait '^\[SELFTEST\] RESULT'
osb_stop
osb_start broken2 "$OSB_W/broken2.img" -snapshot
osb_wait '^\[SELFTEST\] RESULT'
osb_stop
assert_contains "without preemption the self-test says so" "FAIL preempt" "$(cat "$OSB_W/broken.log")"
assert_contains "without write protection too" "FAIL fault-write-code" "$(cat "$OSB_W/broken.log")"
assert_contains "and the verdict is FAIL" "RESULT FAIL" "$(osb_result "$OSB_W/broken.log")"
assert_contains "tasks that share SSE registers are noticed" "FAIL fpu-switch" "$(cat "$OSB_W/broken2.log")"
}

# === Sound ==================================================================
osb_hda=(-M q35 -device ich9-intel-hda)

# osb_notes <recording>: how many of the six notes it has, in their order. Both the
# beeps of the shell and usound play these.
osb_notes() {
    "$OMG_NATIVE" tests/os/tones.omg "$1" 2>&1 | sed -n 's/^notes://p' | awk '
        BEGIN { split("523 659 784 1047 784 1047", want); n = 1 }
        { for (i = 1; i <= NF; i++) if (n <= 6 && ($i - want[n]) ^ 2 <= (want[n] / 40) ^ 2) n++ }
        END { print n - 1 }'
}

# osb_hear <name> <card of usb_card.omg, or ""> <what QEMU gets>: what uhear says about the
# microphone of a machine, in the file <name>.said. Up to three machines, because a slow
# computer has no time for one now and then, and then samples are missing.
osb_hear() {
    local name="$1" card="$2" try pid=""
    shift 2
    for try in 1 2 3; do
        rm -f "$OSB_W/$name.sock"
        osb_start "$name" "$OSB_W/spawn.img" -snapshot -M q35 "$@" -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
        osb_wait '^\[OMG-OS\] Console ready'
        if [ -n "$card" ]; then
            timeout $((OSB_TIMEOUT * 3)) "${osb_card:-$OSB_W/usb_card}" "$OSB_W/$name.sock" 24000 "$card" > "$OSB_W/$name.card" 2>&1 &
            pid=$!
            osb_wait "Test $card .*, sound"
        fi
        osb_type "uhear"
        osb_wait '^\[TERM\] hearing done$'
        osb_stop
        [ -z "$pid" ] || kill "$pid" 2>/dev/null
        osb_log="$OSB_LOG"
        osb_shown uhear | sed '/^uhear (pid/d' > "$OSB_W/$name.said"
        cmp -s "$OSB_W/$name.said" "$OSB_W/$name.want" && break
    done
}

osb_part_sound() {
section "OMG-OS: HD Audio"

# QEMU writes what the machine plays into a file, while it plays: when the computer
# under it stands still for a moment, a part of a note is not in the recording, and
# the machine's clock is behind. That says nothing about the kernel, so up to three
# machines play, until one recording is whole.
# The self-test plays 440 Hz for 300 ms on the left side only, and then the shell
# beeps.
for osb_i in 1 2 3; do
    osb_start hda "$osb_img" -snapshot "${osb_hda[@]}" "${osb_full[@]}" \
        -device hda-output,audiodev=snd0 -audiodev "wav,id=snd0,path=$OSB_W/hda.wav,out.frequency=48000"
    osb_wait '^\[OMG-OS\] Console ready'
    osb_verdict=$(osb_result "$OSB_LOG")
    sleep 1.2                                   # the kernel's chime
    osb_n=0
    for osb_p in 523 659 784 1047 784 1047; do
        osb_n=$((osb_n + 1))
        osb_type "beep $osb_p"
        osb_wait '^\[TERM\] Beep!$' "$osb_n"
        sleep 0.3
    done
    osb_type "audio"
    osb_wait '^\[TERM\] HD Audio: codec 1AF40012 | Outputs=1'
    osb_named=$?
    sleep 0.3
    osb_stop
    osb_tones=$("$OMG_NATIVE" tests/os/tones.omg "$OSB_W/hda.wav" 2>&1)
    osb_heard=$(osb_notes "$OSB_W/hda.wav")
    case "$osb_verdict $osb_tones" in
        *"RESULT PASS "*" fail=0 skip=0 "*"left only: 440 Hz, 3"[0-4]"0 ms"*)
            [ "$osb_named $osb_heard" = "0 6" ] && break ;;
    esac
done
case "$osb_verdict" in
    *"RESULT PASS "*" fail=0 skip=0") pass "the self-test plays as a program would: ${osb_verdict#*RESULT }" ;;
    *) fail "the self-test plays as a program would" "$osb_verdict $(osb_tail "$OSB_LOG")" ;;
esac
assert_eq "the shell names the card" "0" "$osb_named"
case "$osb_tones" in
    *"left only: 440 Hz, 3"[0-4]"0 ms"*)
        pass "the note is in the recording, on its side and as long as it should be" ;;
    *) fail "the note is in the recording, on its side and as long as it should be" "$osb_tones" ;;
esac
assert_eq "and six more from the shell, in their order" "6" "$osb_heard"

# The same card as a file, for programs.
for osb_i in 1 2 3; do
    osb_start dsp "$OSB_W/spawn.img" -snapshot "${osb_hda[@]}" "${osb_full[@]}" \
        -device hda-output,audiodev=snd0 -audiodev "wav,id=snd0,path=$OSB_W/dsp.wav,out.frequency=48000"
    osb_wait '^\[OMG-OS\] Console ready'
    sleep 1.2
    osb_type "usound"
    osb_wait '^\[TERM\] sound done$'
    sleep 0.5                                   # the last note
    osb_stop
    osb_log="$OSB_W/dsp.log"
    osb_said=$(osb_shown usound | sed '/^usound (pid/d')
    osb_heard=$(osb_notes "$OSB_W/dsp.wav")
    [ "$osb_said $osb_heard" = "$(cat tests/fixtures/os/usound.expected) 6" ] && break
done
assert_eq "/dev/dsp answers as it should" "$(cat tests/fixtures/os/usound.expected)" "$osb_said"
assert_eq "a note in each of four formats is heard, and two of a program and its child" "6" "$osb_heard"

# The microphone of QEMU's card hears nothing, but it does that 48,000 times a second.
sed 's/^it counts, .*/silence/' tests/fixtures/os/uhear.expected > "$OSB_W/hda-hears.want"
(osb_hear hda-hears "" -device ich9-intel-hda -device hda-micro,audiodev=snd0 -audiodev none,id=snd0) &
(osb_try hda-second "sound: the second of two cards, on an odd address" "$osb_img" "${osb_full[@]}" \
    "${osb_hda[@]}" -device ich9-intel-hda,id=h2 -device hda-micro,bus=h2.0,cad=7,audiodev=snd0 \
    -audiodev none,id=snd0) &
(osb_try hda-old "sound: a PC of 2004, with a Sound Blaster as well" "$osb_img" "${osb_full[@]}" \
    -device intel-hda -device hda-duplex,audiodev=snd0 "${osb_audio[@]}") &

# A card that stops for good after a second is given up, and nothing else stops.
rm -rf "$OSB_W/stops"
mkdir -p "$OSB_W/stops"
cp -r tools/os/kernel tools/os/efi "$OSB_W/stops/"
sed -i 's/^    alloc now := __peek32(hda_out + HDA_SD_LPIB)$/    if pit_ticks > 100 {\n        __poke8(hda_out + HDA_SD_CTL, 0)\n    }\n&/' \
    "$OSB_W/stops/kernel/hda.omg"
cp "$OSB_W/build_os" "$OSB_W/stops/build_os"
"$OSB_W/stops/build_os" "$OSB_W/stops/omgos" >/dev/null 2>&1
osb_start hda-stops "$OSB_W/stops/omgos.img" -snapshot "${osb_hda[@]}" "${osb_full[@]}" \
    -device hda-output,audiodev=snd0 -audiodev none,id=snd0
osb_wait 'HD Audio: the card stopped playing' && osb_wait '^\[OMG-OS\] Console ready'
assert_eq "a card that stops is given up" "0" "$?"
osb_type "audio"
osb_wait '^\[TERM\] No sound card found; using the PC speaker'
assert_eq "and the PC speaker takes over" "0" "$?"
osb_stop
wait
assert_eq "/dev/dsp opened for reading is the microphone" "$(cat "$OSB_W/hda-hears.want")" "$(cat "$OSB_W/hda-hears.said")"
osb_check hda-second
osb_check hda-old
assert_contains "and HD Audio is the one that plays" "HD Audio (codec=" "$(cat "$OSB_W/hda-old.log")"
}

# Sound through USB. QEMU has a loudspeaker with 48,000 Hz and 16-bit stereo, on a machine
# that has no other card.
osb_part_usbsound() {
local pid
section "OMG-OS: sound through USB"
for osb_i in 1 2 3; do
    osb_start usbdsp "$OSB_W/spawn.img" -snapshot -M q35 -device qemu-xhci "${osb_full[@]}" \
        -device usb-audio,audiodev=snd0 -audiodev "wav,id=snd0,path=$OSB_W/usbdsp.wav,out.frequency=48000"
    osb_wait '^\[OMG-OS\] Console ready'
    osb_wait 'QEMU USB Audio.*, sound'
    sleep 1.2
    osb_type "usound"
    osb_wait '^\[TERM\] sound done$'
    sleep 0.5
    osb_stop
    osb_log="$OSB_W/usbdsp.log"
    osb_said=$(osb_shown usound | sed '/^usound (pid/d')
    osb_heard=$(osb_notes "$OSB_W/usbdsp.wav")
    [ "$osb_said $osb_heard" = "$(cat tests/fixtures/os/usound.expected) 6" ] && break
done
assert_eq "a loudspeaker on USB is /dev/dsp" "$(cat tests/fixtures/os/usound.expected)" "$osb_said"
assert_eq "and its notes are heard" "6" "$osb_heard"

# Cards that tests/fixtures/os/usb_card.omg imitates, as the second one of a machine. Each
# checks every sample that it gets. Then some come that are no good, and after them one
# that is.
if ! "$OSB_QEMU" -device help 2>/dev/null | grep -q '"usb-redir"'; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "QEMU has usb-redir" "OMG_OS_REQUIRE_QEMU is set and this QEMU cannot do that"
    else
        echo "  (skipped: this QEMU has no usb-redir)"
    fi
    return
fi
local cards=(headset adapter desk odd studio mono old high stubborn third maze torn)
"$OMG_NATIVE" --build tests/fixtures/os/usb_card.omg "$OSB_W/usb_card" >/dev/null 2>&1
"$OMG_NATIVE" --build tests/fixtures/os/uplug.omg "$OSB_W/uplug" >/dev/null 2>&1
osb_build=$("$OSB_W/build_os" --add "$OSB_W/uplug=bin/uplug" "$OSB_W/uplug-os" 2>&1)
assert_contains "the disk with a program that plays on each card builds" "11 files" "$osb_build"
osb_start usbcards "$OSB_W/uplug-os.img" -snapshot "${osb_hda[@]}" -device qemu-xhci,id=usb \
    -device hda-output,audiodev=snd0 -audiodev none,id=snd0 \
    -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
    -chardev "socket,id=card,path=$OSB_W/card.sock,server=on,wait=off" -device usb-redir,chardev=card,bus=usb.0
osb_wait '^\[OMG-OS\] Console ready'
osb_type "uplug 1 24000"
osb_wait '^\[TERM\] uplug: ready'
timeout $((OSB_TIMEOUT * 10)) "$OSB_W/usb_card" "$OSB_W/card.sock" 24000 "${cards[@]}" crowd bent:3 bent:101 headset recorder \
    > "$OSB_W/cards.txt" 2>&1 &
pid=$!
osb_says "^recorder: plugged in" "$OSB_W/cards.txt"
assert_eq "one card after the other is plugged in" "0" "$?"
osb_wait 'Test recorder .*, sound$'
assert_eq "one that only records is a card as well" "0" "$?"
kill "$pid" 2>/dev/null
wait "$pid" 2>/dev/null
osb_stop
assert_eq "each is told what it has to know, and hears every sample" \
    "$(cat tests/fixtures/os/usb_card.expected)" "$(sed '/: plugged in$/d; /^crowd/,$d' "$OSB_W/cards.txt")"
assert_eq "one that is good still plays after some that are not" "$(head -n 1 tests/fixtures/os/usb_card.expected)" \
    "$(sed '/: plugged in$/d; /^bent/,$!d' "$OSB_W/cards.txt" | tail -n 1)"
assert_eq "and the program knows what it plays on, and when it is gone" "$(cat tests/fixtures/os/uplug.expected)" \
    "$(tr -d '\r' < "$OSB_LOG" | sed -n 's/^\[TERM\] uplug: //p' | head -n $((2 * ${#cards[@]} + 1)))"
assert_eq "nothing else went wrong" "" "$(grep 'PANIC\|BUG' "$OSB_LOG")"

# The microphones of three of them. Each sample is one more than the one before, so none is
# missing if that is so in the end, with one channel of 16 bits or two of 24. The recorder
# has nothing to play on.
local mic
for mic in headset recorder meeting; do
    sed "$([ $mic = recorder ] && echo '/^to play meanwhile/s/fine/-19/; /^plays/s/0/-19/')" tests/fixtures/os/uhear.expected > "$OSB_W/hears-$mic.want"
    (osb_hear "hears-$mic" $mic -device qemu-xhci,id=usb \
        -chardev "socket,id=card,path=$OSB_W/hears-$mic.sock,server=on,wait=off" -device usb-redir,chardev=card,bus=usb.0) &
done
wait
for mic in headset recorder meeting; do
    assert_eq "the microphone of a $mic on USB is heard, every sample" \
        "$(cat "$OSB_W/hears-$mic.want")" "$(cat "$OSB_W/hears-$mic.said")"
done

# A program plays for six seconds through the sound server. A headset is plugged in after
# one, and pulled out when it has heard two of them.
local prog
osb_add=()
for prog in tools/desktop/sound/soundd tools/desktop/sound/volume tools/desktop/sound/record tests/sound/pattern \
    tests/fixtures/os/uhops tests/fixtures/os/umic tests/fixtures/os/ukeys; do
    "$OMG_NATIVE" --build "$prog.omg" "$OSB_W/$(basename "$prog")" >/dev/null 2>&1
    osb_add+=(--add "$OSB_W/$(basename "$prog")=bin/$(basename "$prog")")
done
osb_build=$("$OSB_W/build_os" --size 28 "${osb_add[@]}" "$OSB_W/uhops-os" 2>&1)
assert_contains "the disk with the sound server builds" "17 files" "$osb_build"
for osb_i in 1 2 3; do
    rm -f "$OSB_W/card.sock"
    osb_start usbhops "$OSB_W/uhops-os.img" -snapshot "${osb_hda[@]}" -device qemu-xhci,id=usb \
        -device hda-output,audiodev=snd0 -audiodev "wav,id=snd0,path=$OSB_W/hops.wav,out.frequency=48000" \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
        -chardev "socket,id=card,path=$OSB_W/card.sock,server=on,wait=off" -device usb-redir,chardev=card,bus=usb.0
    osb_wait '^\[OMG-OS\] Console ready'
    sleep 1.2
    osb_type "uhops 288000"
    osb_wait '^\[TERM\] uhops: it plays'
    sleep 1
    timeout $((OSB_TIMEOUT * 2)) "$OSB_W/usb_card" "$OSB_W/card.sock" 96000 listener > "$OSB_W/hops.txt" 2>&1
    osb_wait '^\[TERM\] uhops: done$'
    sleep 0.3
    osb_stop
    osb_heard=$(sed -n 's/^listener:.* heard \([0-9]*\)$/\1/p' "$OSB_W/hops.txt")
    osb_said=$("$OSB_W/pattern" most "$OSB_W/hops.wav" $((288000 - ${osb_heard:-0})) 0 2>&1)
    [ "$osb_said" = "low yes, high yes" ] && break
done
assert_eq "sound moves to a headset that is plugged in, and back, and the program does not notice" \
    "$(cat tests/fixtures/os/uhops.expected)" "$(tr -d '\r' < "$OSB_LOG" | sed -n '/^\[TERM\] \(uhops: \|soundd: playing\|low: \|[* ] [a-z]\)/s/^\[TERM\] //p')"
assert_eq "the headset heard two seconds, and the built-in card the rest" "yes, low yes, high yes" \
    "$([ "${osb_heard:-0}" -gt 96000 ] && echo yes), $osb_said"

# Two programs record through the sound server from the microphone of a headset, while
# another one plays on it.
for osb_i in 1 2 3; do
    rm -f "$OSB_W/card.sock"
    osb_start usbmic "$OSB_W/uhops-os.img" -snapshot "${osb_hda[@]}" -device qemu-xhci,id=usb \
        -device hda-output,audiodev=snd0 -audiodev none,id=snd0 \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
        -chardev "socket,id=card,path=$OSB_W/card.sock,server=on,wait=off" -device usb-redir,chardev=card,bus=usb.0
    osb_wait '^\[OMG-OS\] Console ready'
    timeout $((OSB_TIMEOUT * 2)) "$OSB_W/usb_card" "$OSB_W/card.sock" 1 headset > /dev/null 2>&1 &
    pid=$!
    osb_type "umic"
    osb_wait '^\[TERM\] umic: done$'
    osb_stop
    kill "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    osb_said=$(tr -d '\r' < "$OSB_LOG" | sed -n 's/^\[TERM\] umic: //p')
    [ "$osb_said" = "$(cat tests/fixtures/os/umic.expected)" ] && break
done
assert_eq "programs record through the sound server, without a gap, while others play" \
    "$(cat tests/fixtures/os/umic.expected)" "$osb_said"

# The keys of a headset, and those of a keyboard that not every one has.
for osb_i in 1 2 3; do
    rm -f "$OSB_W/card.sock"
    osb_start usbkeys "$OSB_W/uhops-os.img" -snapshot -M q35 -device qemu-xhci,id=usb -device usb-kbd,bus=usb.0 \
        -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
        -chardev "socket,id=card,path=$OSB_W/card.sock,server=on,wait=off" -device usb-redir,chardev=card,bus=usb.0
    osb_wait '^\[OMG-OS\] Console ready' && osb_wait '^\[OMG-OS\] USB 0 port .*, keyboard$'
    sleep 1.2
    osb_type "ukeys 8"
    osb_wait '^\[TERM\] ukeys: ready$'
    timeout "$OSB_TIMEOUT" "$OSB_W/usb_card" "$OSB_W/card.sock" 1 keys > /dev/null 2>&1
    osb_wait '^\[TERM\] ukeys: .*-'
    osb_type "ukeys 6"
    osb_wait '^\[TERM\] ukeys: ready$' 2
    osb_monitor "sendkey volumeup 900"
    sleep 1.2
    osb_monitor "sendkey volumedown"
    osb_monitor "sendkey audiomute"
    osb_wait '^\[TERM\] ukeys: .*-' 2
    osb_stop
    osb_said=$(tr -d '\r' < "$OSB_LOG" | sed -n 's/^\[TERM\] ukeys: \([-+]\)/\1/p' | paste -sd ,)
    [ "$osb_said" = "+115 -115 +114 =114 -114 +113 -113 +115 -115,+115 =115 -115 +114 -114 +113 -113" ] && break
done
assert_eq "louder, softer and mute on a headset, also when it is pulled out with one down, and on a keyboard" \
    "+115 -115 +114 =114 -114 +113 -113 +115 -115,+115 =115 -115 +114 -114 +113 -113" "$osb_said"
}

# USB devices for programs: one that tests/fixtures/os/usb_thing.omg imitates. The answers that
# uusb gets are those of Linux 6.8 with the same device. Only the eleven lines about transfers
# that are called off (called_off there) could not be compared: Linux waits for ever for what
# QEMU 8.2 forgets then.
osb_part_usbfiles() {
section "OMG-OS: programs that use USB devices themselves"
if ! "$OSB_QEMU" -device help 2>/dev/null | grep -q '"usb-redir"'; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "QEMU has usb-redir" "OMG_OS_REQUIRE_QEMU is set and this QEMU cannot do that"
    else
        echo "  (skipped: this QEMU has no usb-redir)"
    fi
    return
fi
local prog pid
"$OMG_NATIVE" --build tests/fixtures/os/usb_thing.omg "$OSB_W/usb_thing" >/dev/null 2>&1
osb_add=()
for prog in uusb utree; do
    { cat tests/fixtures/os/rawlib.omg; tail -n +2 "tests/fixtures/os/$prog.omg"; } > "$OSB_W/$prog.omg"
    "$OMG_NATIVE" --build --raw "$OSB_W/$prog.omg" "$OSB_W/$prog" >/dev/null 2>&1
    osb_add+=(--add "$OSB_W/$prog=bin/$prog")
done
osb_build=$("$OSB_W/build_os" "${osb_add[@]}" "$OSB_W/things-os" 2>&1)
assert_contains "the disk with programs that use USB devices builds" "12 files" "$osb_build"
osb_start things "$OSB_W/things-os.img" -snapshot -M q35 -smp 4 -device qemu-xhci,id=usb \
    -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
    -chardev "socket,id=thing,path=$OSB_W/thing.sock,server=on,wait=off" -device usb-redir,chardev=thing,bus=usb.0
osb_wait '^\[OMG-OS\] Console ready'
osb_type "uusb"
osb_wait '^\[TERM\] uusb: ready'
timeout $((OSB_TIMEOUT * 4)) "$OSB_W/usb_thing" "$OSB_W/thing.sock" echo > "$OSB_W/things.txt" 2>&1 &
pid=$!
osb_wait '^\[TERM\] uusb: over'
kill "$pid" 2>/dev/null
wait "$pid" 2>/dev/null
osb_type "utree 2 /sys/devices/usb1/1-5 /sys/devices/usb1/devpath /dev/bus/usb"
osb_wait '^\[TERM\] utree: ready'
timeout $((OSB_TIMEOUT * 4)) "$OSB_W/usb_thing" "$OSB_W/thing.sock" echo >> "$OSB_W/things.txt" 2>&1 &
pid=$!
osb_wait '^\[TERM\] the second part'
kill "$pid" 2>/dev/null
wait "$pid" 2>/dev/null
osb_wait '^\[TERM\] utree: over'
# The same device with USB 3: it says more about itself, and is reset in another way.
osb_type "uusb"
osb_wait '^\[TERM\] uusb: ready' 2
timeout $((OSB_TIMEOUT * 4)) "$OSB_W/usb_thing" "$OSB_W/thing.sock" fast >> "$OSB_W/things.txt" 2>&1 &
pid=$!
osb_wait '^\[TERM\] uusb: over' 2
kill "$pid" 2>/dev/null
wait "$pid" 2>/dev/null
osb_stop
tr -d '\r' < "$OSB_LOG" | sed -n 's/^\[TERM\] //p' > "$OSB_W/things.said"
assert_eq "transfers, what a program may do, and a device that is pulled out: as on Linux" \
    "$(cat tests/fixtures/os/uusb.expected)" "$(sed -n '/^uusb: ready/,/^uusb: over/p; /^uusb: over/q' "$OSB_W/things.said")"
assert_eq "what /sys and /dev say about a device, and news when it comes and goes" \
    "$(cat tests/fixtures/os/utree.expected)" "$(sed -n '/^utree: ready/,/^utree: over/p' "$OSB_W/things.said")"
assert_eq "the same with USB 3" \
    "$(sed 's/^read = 114$/read = 138/; s/^sum of it = 6847564$/sum of it = 11478248/; s/^speed = 3$/speed = 5/' tests/fixtures/os/uusb.expected)" \
    "$(sed '1,/^utree: over/d' "$OSB_W/things.said" | sed -n '/^uusb: ready/,/^uusb: over/p')"
assert_eq "nothing else went wrong" "" "$(grep 'PANIC\|BUG' "$OSB_LOG")"
}

osb_part_pci() {
section "OMG-OS: a program that is the driver of a PCI device"
if ! "$OSB_QEMU" -device help 2>/dev/null | grep -q '"edu"'; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "QEMU has the device edu" "OMG_OS_REQUIRE_QEMU is set and this QEMU does not have it"
    else
        echo "  (skipped: this QEMU has no device edu)"
    fi
    return
fi
local pid
"$OMG_NATIVE" --build tests/fixtures/os/upci.omg "$OSB_W/upci" >/dev/null 2>&1
osb_build=$("$OSB_W/build_os" --add "$OSB_W/upci=bin/upci" "$OSB_W/pci-os" 2>&1)
assert_contains "the disk with a driver that is a program builds" "11 files" "$osb_build"
osb_start pci "$OSB_W/pci-os.img" -snapshot -M q35 -smp 2 \
    -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
    -device pcie-root-port,id=rp1,chassis=1 -device pcie-pci-bridge,id=br1,bus=rp1 \
    -device edu,bus=br1,addr=3
osb_wait '^\[OMG-OS\] Console ready'
osb_type "upci"
osb_wait '^\[TERM\] pci done'
osb_type "upci hold&"
osb_wait '^\[TERM\] held'
osb_type "ps"
osb_wait '^\[TERM\] [0-9][0-9]* .* upci'
pid=$(tr -d '\r' < "$OSB_LOG" | sed -n 's/^\[TERM\] \([0-9][0-9]*\) .* upci$/\1/p' | tail -n 1)
osb_type "kill $pid"
osb_type "upci again"
osb_wait '^\[TERM\] pci done' 2
osb_stop
tr -d '\r' < "$OSB_LOG" | sed -n 's/^\[TERM\] //p' > "$OSB_W/pci.said"
assert_eq "registers, interrupts and memory that both can reach, and what is refused" \
    "$(cat tests/fixtures/os/upci.expected)" "$(sed -n '/^kind /,/^pci done/p; /^pci done/q' "$OSB_W/pci.said")"
assert_eq "the same after a program that was killed while it had the device" \
    "$(cat tests/fixtures/os/upci.expected)" "$(sed '1,/^pci done/d' "$OSB_W/pci.said" | sed -n '/^kind /,/^pci done/p')"
assert_eq "nothing else went wrong" "" "$(grep 'PANIC\|BUG' "$OSB_LOG")"
}

# Cameras and phones that do not exist, through the kernel: tests/usb.sh has the same without it.
osb_part_phones() {
section "OMG-OS: files of cameras and phones"
if ! "$OSB_QEMU" -device help 2>/dev/null | grep -q '"usb-redir"'; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "QEMU has usb-redir" "OMG_OS_REQUIRE_QEMU is set and this QEMU cannot do that"
    else
        echo "  (skipped: this QEMU has no usb-redir)"
    fi
    return
fi
"$OMG_NATIVE" --build tests/fixtures/os/usb_thing.omg "$OSB_W/usb_phone" >/dev/null 2>&1
"$OMG_NATIVE" --build tests/usb/files_test.omg "$OSB_W/files_test" >/dev/null 2>&1
"$OMG_NATIVE" --build --raw tools/usb/raw/talk.omg "$OSB_W/omg-usb-talk" >/dev/null 2>&1
"$OMG_NATIVE" --build tests/fixtures/os/ufolder.omg "$OSB_W/ufolder" >/dev/null 2>&1
"$OMG_NATIVE" --build tools/folders/folder.omg "$OSB_W/omg-folder" >/dev/null 2>&1
"$OMG_NATIVE" --build --raw tools/unix/raw/mount.omg "$OSB_W/mount" >/dev/null 2>&1
osb_build=$("$OSB_W/build_os" --size 64 --add "$OSB_W/files_test=bin/files_test" --add "$OSB_W/omg-usb-talk=bin/omg-usb-talk" --add "$OSB_W/ufolder=bin/ufolder" \
    --add "$OSB_W/omg-folder=bin/omg-folder" --add "$OSB_W/mount=bin/mount" --add "$OSB_W/mount=bin/umount" "$OSB_W/phones-os" 2>&1)
assert_contains "the disk with the programs for cameras and phones builds" "16 files" "$osb_build"
osb_start phones "$OSB_W/phones-os.img" -snapshot -M q35 -smp 4 -device qemu-xhci,id=usb \
    -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
    -chardev "socket,id=phone,path=$OSB_W/phone.sock,server=on,wait=off" -device usb-redir,chardev=phone,bus=usb.0
osb_wait '^\[OMG-OS\] Console ready'
local n=1 kind pid
# Each is plugged in when the one before it is out, and gets the next number.
for kind in camera:apart:stalls phone:old:lingers; do
    n=$((n + 1))
    timeout $((OSB_TIMEOUT * 4)) "$OSB_W/usb_phone" "$OSB_W/phone.sock" "$kind" > "$OSB_W/phone-$n.txt" 2>&1 &
    pid=$!
    osb_wait '^\[OMG-OS\] USB .* port .*not used' "$((n - 1))"
    osb_type "files_test which"
    osb_wait '^\[TERM\] .*: OMG ' "$((n - 1))"
    osb_type "files_test $kind /dev/bus/usb/001/00$n /bin/omg-usb-talk"
    osb_wait '^\[TERM\] \(all is as it should be\|[0-9]* mistakes\)' "$((n - 1))"
    [ "$kind" = phone:old:lingers ] && {
        osb_type "files_test random 5 150 phone:old:lingers /dev/bus/usb/001/00$n /bin/omg-usb-talk"
        osb_wait '^\[TERM\] \(all is as it should be\|[0-9]* mistakes\)' 3
        osb_type "files_test left /dev/bus/usb/001/00$n /bin/omg-usb-talk"
        osb_wait '^\[TERM\] \(all is as it should be\|[0-9]* mistakes\)' 4
        osb_type "ufolder"
        osb_wait '^\[TERM\] folder: pull it out' 1
    }
    kill "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
done
osb_wait '^\[TERM\] folder: over' 1
osb_stop
assert_eq "a phone as a folder for all programs: opened, opened again at once, and pulled out" \
"true 0 /net/OMG_Phone [\"Internal shared storage\", \"SD card\"]
closed 0 , still there false
again 0 /net/OMG_Phone true
from OMG OS, in use 1, still there true
pull it out
it goes away by itself true []
1 omg-folder: nothing is plugged in at usb://1-5
over" \
    "$(tr -d '\r' < "$OSB_LOG" | sed -n 's/^\[TERM\] folder: //p')"
assert_eq "which of them is what, also when only a name says it" "camera: OMG Camera, phone: OMG Phone" \
    "$(tr -d '\r' < "$OSB_LOG" | sed -n 's/^\[TERM\] \(.*: OMG .*\)/\1/p' | paste -s -d , | sed 's/,/, /')"
assert_eq "every question to a camera and to a phone, three programs at once, and one that is cut off" \
    "$(yes 'all is as it should be' | head -4)" \
    "$(tr -d '\r' < "$OSB_LOG" | sed -n 's/^\[TERM\] //p' | grep 'WRONG\|^all is\|mistakes$\|rror')"
assert_eq "nothing else went wrong" "" "$(grep 'PANIC\|BUG' "$OSB_LOG")"
}

# Webcams that do not exist, through the kernel: tests/camera.sh has the same without it. Their
# pictures come in packets that keep time, some 8,000 of them in a second.
# Sound, microphones and webcams on the USB controllers from before USB 3. QEMU has no hub that
# translates for slow devices, so those are at an OHCI or a UHCI controller here
# (tests/os/usb_old.omg has the hub).
osb_part_oldsound() {
local ohci="-device pci-ohci,id=usb" uhci="-device piix3-usb-uhci,id=usb" ehci="-device usb-ehci,id=usb" kind
section "OMG-OS: sound and webcams on USB controllers from before USB 3"
for kind in ohci uhci; do
    (
        for osb_i in 1 2 3; do
            # shellcheck disable=SC2086
            osb_start "olddsp-$kind" "$OSB_W/spawn.img" -snapshot -M q35 ${!kind} "${osb_full[@]}" \
                -device usb-audio,bus=usb.0,audiodev=snd0 -audiodev "wav,id=snd0,path=$OSB_W/olddsp-$kind.wav,out.frequency=48000"
            osb_wait '^\[OMG-OS\] Console ready'
            osb_wait 'QEMU USB Audio.*, sound'
            sleep 1.2
            osb_type "usound"
            osb_wait '^\[TERM\] sound done$'
            sleep 0.5
            osb_stop
            osb_log="$OSB_LOG"
            echo "$(osb_shown usound | sed '/^usound (pid/d') $(osb_notes "$OSB_W/olddsp-$kind.wav")" > "$OSB_W/olddsp-$kind.said"
            [ "$(cat "$OSB_W/olddsp-$kind.said")" = "$(cat tests/fixtures/os/usound.expected) 6" ] && break
        done
    ) &
done
wait
for kind in ohci uhci; do
    assert_eq "a loudspeaker on ${kind^^}, and its notes are heard" "$(cat tests/fixtures/os/usound.expected) 6" "$(cat "$OSB_W/olddsp-$kind.said")"
done

if ! "$OSB_QEMU" -device help 2>/dev/null | grep -q '"usb-redir"'; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "QEMU has usb-redir" "OMG_OS_REQUIRE_QEMU is set and this QEMU cannot do that"
    else
        echo "  (skipped: this QEMU has no usb-redir)"
    fi
    return
fi

# The imitated cards check every sample that they get.
local source what
for source in tests/fixtures/os/usb_card tests/fixtures/os/uplug tests/camera/camera_test; do
    "$OMG_NATIVE" --build "$source.omg" "$OSB_W/old-${source##*/}" >/dev/null 2>&1 &
done
"$OMG_NATIVE" --build tests/fixtures/os/usb_thing.omg "$OSB_W/old-thing" >/dev/null 2>&1 &
"$OMG_NATIVE" --build --raw tools/usb/raw/talk.omg "$OSB_W/old-talk" >/dev/null 2>&1 &
wait
osb_build=$("$OSB_W/build_os" --size 64 --add "$OSB_W/old-uplug=bin/uplug" --add "$OSB_W/old-camera_test=bin/camera_test" \
    --add "$OSB_W/old-talk=bin/omg-usb-talk" "$OSB_W/oldsound-os" 2>&1)
assert_contains "the disk with programs that play and that film builds" "13 files" "$osb_build"
old_redir() {
    echo "-chardev socket,id=card,path=$OSB_W/$1.sock,server=on,wait=off -device usb-redir,chardev=card,bus=usb.0"
}
local -A cards=([ohci]="headset desk odd mono old" [uhci]="headset desk mono stubborn torn" [ehci]="adapter studio high")
# Where the computer of the tests stands still for a moment, QEMU's controllers go on without the
# kernel and leave packets out. So each has three tries: a mistake is there in all of them.
old_cards() { grep "^$1:" tests/fixtures/os/usb_card.expected; }
for kind in ohci uhci ehci; do
    (
        for osb_i in 1 2 3; do
            # shellcheck disable=SC2046,SC2086
            osb_start "oldcards-$kind" "$OSB_W/oldsound-os.img" -snapshot "${osb_hda[@]}" ${!kind} \
                -device hda-output,audiodev=snd0 -audiodev none,id=snd0 -fw_cfg "name=opt/omgos/cmdline,string=console=serial" $(old_redir "oldcards-$kind")
            osb_wait '^\[OMG-OS\] Console ready'
            osb_type "uplug 1 24000"
            osb_wait '^\[TERM\] uplug: ready'
            # shellcheck disable=SC2086
            timeout $((OSB_TIMEOUT * 4)) "$OSB_W/old-usb_card" "$OSB_W/oldcards-$kind.sock" 24000 ${cards[$kind]} recorder \
                > "$OSB_W/oldcards-$kind.txt" 2>&1 &
            osb_says "^recorder: plugged in" "$OSB_W/oldcards-$kind.txt"
            # It has to be gone before the machine is: else it may say that nobody has set up the recorder.
            kill $!
            wait $! 2>/dev/null
            osb_stop
            sed '/: plugged in$/d; /^recorder:/d' "$OSB_W/oldcards-$kind.txt" > "$OSB_W/oldcards-$kind.said"
            [ "$(cat "$OSB_W/oldcards-$kind.said")" = "$(for what in ${cards[$kind]}; do old_cards "$what"; done)" ] && break
            echo "  (cards on ${kind^^}, try $osb_i: $(grep -m 1 WRONG "$OSB_W/oldcards-$kind.said" | cut -c 1-200))"
        done
    ) &
done
wait
for kind in ohci uhci ehci; do
    assert_eq "cards on ${kind^^}, and each hears every sample" \
        "$(for what in ${cards[$kind]}; do old_cards "$what"; done)" "$(cat "$OSB_W/oldcards-$kind.said")"
done

# Their microphones, where no sample may be missing.
local osb_card="$OSB_W/old-usb_card"
for kind in ohci uhci ehci; do
    cp tests/fixtures/os/uhear.expected "$OSB_W/oldhears-$kind.want"
    # shellcheck disable=SC2086
    (osb_hear "oldhears-$kind" "$([ $kind = ehci ] && echo meeting || echo headset)" ${!kind} \
        -chardev "socket,id=card,path=$OSB_W/oldhears-$kind.sock,server=on,wait=off" -device usb-redir,chardev=card,bus=usb.0) &
done
wait
for kind in ohci uhci ehci; do
    assert_eq "a microphone on ${kind^^} is heard, every sample" "$(cat "$OSB_W/oldhears-$kind.want")" "$(cat "$OSB_W/oldhears-$kind.said")"
done

# A webcam at 480 Mbit/s with 8,000 packets a second, and one at 12.
for kind in ehci ohci uhci; do
    what=webcam:$([ $kind = ehci ] && echo quick || echo slow)
    (
        for osb_i in 1 2 3; do
            # shellcheck disable=SC2046,SC2086
            osb_start "oldeye-$kind" "$OSB_W/oldsound-os.img" -snapshot -m 512M -M q35 ${!kind} \
                -fw_cfg "name=opt/omgos/cmdline,string=console=serial" $(old_redir "oldeye-$kind")
            osb_wait '^\[OMG-OS\] Console ready'
            timeout $((OSB_TIMEOUT * 4)) "$OSB_W/old-thing" "$OSB_W/oldeye-$kind.sock" $what > /dev/null 2>&1 &
            osb_wait '^\[OMG-OS\] USB .* port .*not used'
            osb_type "camera_test /bin/omg-usb-talk $what@/dev/bus/usb/001/002"
            osb_wait '^\[TERM\] webcam.*: \(ok\|[0-9]* faults\)'
            osb_stop
            kill $!
            wait $! 2>/dev/null
            tr -d '\r' < "$OSB_LOG" | sed -n 's/^\[TERM\] //p' | grep 'WRONG\|^webcam.*: \|rror' > "$OSB_W/oldeye-$kind.said"
            [ "$(cat "$OSB_W/oldeye-$kind.said")" = "$what: ok" ] && break
            echo "  (a webcam on ${kind^^}, try $osb_i: $(tail -n 1 "$OSB_W/oldeye-$kind.said"))"
        done
    ) &
done
wait
for kind in ehci ohci uhci; do
    assert_eq "the pictures of a webcam on ${kind^^}" "webcam:$([ $kind = ehci ] && echo quick || echo slow): ok" "$(cat "$OSB_W/oldeye-$kind.said")"
done
assert_eq "nothing else went wrong" "" "$(grep -h 'PANIC\|BUG' "$OSB_W"/old{dsp,cards,hears,eye}-*.log)"
}

osb_part_webcam() {
section "OMG-OS: webcams"
if ! "$OSB_QEMU" -device help 2>/dev/null | grep -q '"usb-redir"'; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "QEMU has usb-redir" "OMG_OS_REQUIRE_QEMU is set and this QEMU cannot do that"
    else
        echo "  (skipped: this QEMU has no usb-redir)"
    fi
    return
fi
"$OMG_NATIVE" --build tests/fixtures/os/usb_thing.omg "$OSB_W/usb_webcam" >/dev/null 2>&1 &
"$OMG_NATIVE" --build tests/camera/camera_test.omg "$OSB_W/camera_test" >/dev/null 2>&1 &
"$OMG_NATIVE" --build tools/camera/camera.omg "$OSB_W/omg-camera" >/dev/null 2>&1 &
"$OMG_NATIVE" --build --raw tools/usb/raw/talk.omg "$OSB_W/camera-talk" >/dev/null 2>&1 &
wait
osb_build=$("$OSB_W/build_os" --size 64 --add "$OSB_W/camera_test=bin/camera_test" --add "$OSB_W/omg-camera=bin/camera" \
    --add "$OSB_W/camera-talk=bin/omg-usb-talk" "$OSB_W/webcam-os" 2>&1)
assert_contains "the disk with the program for webcams builds" "13 files" "$osb_build"
osb_start webcam "$OSB_W/webcam-os.img" -m 512M -M q35 -smp 2 -device qemu-xhci,id=usb \
    -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
    -chardev "socket,id=eye,path=$OSB_W/eye.sock,server=on,wait=off" -device usb-redir,chardev=eye,bus=usb.0
osb_wait '^\[OMG-OS\] Console ready'
osb_type "camera"
osb_wait '^\[TERM\] There is no camera on USB'
local n=1 kind pid
# Each is plugged in when the one before it is out, and gets the next number.
for kind in webcam webcam:bulk webcam:new:jpeg:halts; do
    n=$((n + 1))
    timeout $((OSB_TIMEOUT * 4)) "$OSB_W/usb_webcam" "$OSB_W/eye.sock" "$kind" > "$OSB_W/webcam-$n.txt" 2>&1 &
    pid=$!
    osb_wait '^\[OMG-OS\] USB .* port .*not used' "$((n - 1))"
    osb_type "camera_test /bin/omg-usb-talk $kind@/dev/bus/usb/001/00$n"
    osb_wait '^\[TERM\] webcam.*: \(ok\|[0-9]* faults\)' "$((n - 1))"
    osb_type "camera photo photo$n.jpg"
    osb_wait "^\\[TERM\\] photo$n.jpg: "
    [ "$kind" = webcam:new:jpeg:halts ] && {
        osb_type "camera photo -w 90 never.jpg"
        sleep 4
    }
    kill "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
done
osb_wait '^\[TERM\] camera: Test Camera: it was unplugged'
osb_type "shutdown" && osb_gone
osb_stop
assert_eq "their sizes, their pictures, what can be set, and one that stops now and then" \
"webcam: ok
webcam:bulk: ok
webcam:new:jpeg:halts: ok" \
    "$(tr -d '\r' < "$OSB_LOG" | sed -n 's/^\[TERM\] //p' | grep 'WRONG\|^webcam.*: \|rror')"
assert_eq "photos with the command, and one that is pulled out meanwhile" \
"There is no camera on USB.
photo2.jpg: 640x480
photo3.jpg: 640x480
photo4.jpg: 640x480
camera: Test Camera: it was unplugged" \
    "$(tr -d '\r' < "$OSB_LOG" | sed -n 's/^\[TERM\] //p' | grep '^There is no\|^photo.*: \|^camera: ')"
for n in 2 3 4; do
    "$OSB_W/image" get "$OSB_W/webcam-os.img" "photo$n.jpg" "$OSB_W/photo$n.jpg" >/dev/null 2>&1
    "$OSB_W/camera_test" --photo "$OSB_W/photo$n.jpg"
done > "$OSB_W/photos.txt" 2>&1
assert_eq "and the photos show what is before the camera" "$(for n in 2 3 4; do echo 'a photo of the test camera, 640x480'; done)" "$(cat "$OSB_W/photos.txt")"
assert_eq "nothing else went wrong" "" "$(grep 'PANIC\|BUG' "$OSB_LOG")"
}

# Braille displays that do not exist, through the kernel: tests/braille.sh has the same without it.
osb_part_braille() {
section "OMG-OS: Braille displays"
if ! "$OSB_QEMU" -device help 2>/dev/null | grep -q '"usb-redir"'; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "QEMU has usb-redir" "OMG_OS_REQUIRE_QEMU is set and this QEMU cannot do that"
    else
        echo "  (skipped: this QEMU has no usb-redir)"
    fi
    return
fi
"$OMG_NATIVE" --build tests/braille/plugged.omg "$OSB_W/plugged" >/dev/null 2>&1
"$OMG_NATIVE" --build tests/braille/on_os.omg "$OSB_W/on_os" >/dev/null 2>&1
"$OMG_NATIVE" --build --raw tools/usb/raw/talk.omg "$OSB_W/braille-talk" >/dev/null 2>&1
osb_build=$("$OSB_W/build_os" --size 64 --add "$OSB_W/on_os=bin/on_os" --add "$OSB_W/braille-talk=bin/omg-usb-talk" "$OSB_W/braille-os" 2>&1)
assert_contains "the disk with the program for Braille displays builds" "12 files" "$osb_build"
osb_start braille "$OSB_W/braille-os.img" -snapshot -M q35 -smp 4 -device qemu-xhci,id=usb \
    -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
    -chardev "socket,id=dots,path=$OSB_W/dots.sock,server=on,wait=off" -device usb-redir,chardev=dots,bus=usb.0
osb_wait '^\[OMG-OS\] Console ready'
osb_type "on_os 3 /bin/omg-usb-talk"
osb_wait '^\[TERM\] on_os: ready'
local n=0 kind pid
for kind in hid:cells=20:numbered baum:cells=40 hid:mouse; do
    n=$((n + 1))
    timeout $((OSB_TIMEOUT * 4)) "$OSB_W/plugged" "$kind" "$OSB_W/dots-$n" "$OSB_W/dots.sock" &
    pid=$!
    if [ "$kind" = hid:mouse ]; then
        osb_wait '^\[TERM\] .*: user ' "$n"
    else
        osb_wait '^\[TERM\] a display with' "$n"
        osb_says '⠎⠑⠑⠝' "$OSB_W/dots-$n.shown"
        printf 'dot1 space\ncell3\n' >> "$OSB_W/dots-$n.keys"
        osb_wait '^\[TERM\] held: cell' "$n"
    fi
    kill "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    osb_wait '^\[TERM\] gone' "$n"
done
osb_wait '^\[TERM\] on_os: over'
osb_stop
assert_eq "people may use displays and not a mouse, and what is written and pressed arrives" \
    "$(cat tests/braille/on_os.expected)" "$(tr -d '\r' < "$OSB_LOG" | sed -n 's/^\[TERM\] //p' | sed -n '/^on_os: ready/,/^on_os: over/p')"
assert_eq "nothing else went wrong" "" "$(grep 'PANIC\|BUG' "$OSB_LOG")"
}

# A printer that does not exist, through the kernel and the service for printers on USB. The
# suite `print` has the same without a kernel.
osb_part_usbprint() {
section "OMG-OS: a printer on USB"
if ! "$OSB_QEMU" -device help 2>/dev/null | grep -q '"usb-redir"'; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "QEMU has usb-redir" "OMG_OS_REQUIRE_QEMU is set and this QEMU cannot do that"
    else
        echo "  (skipped: this QEMU has no usb-redir)"
    fi
    return
fi
local d="$OSB_W/usbprint" part port try paper pid
mkdir -p "$d/paper"
for part in tests/fixtures/os/usb_thing tests/print/printer tests/print/usb_test tools/print/usb/usb_printers; do
    "$OMG_NATIVE" --build "$part.omg" "$d/${part##*/}" >/dev/null 2>&1
done
"$OMG_NATIVE" --build --raw tools/usb/raw/talk.omg "$d/omg-usb-talk" >/dev/null 2>&1
"$OMG_NATIVE" --build --raw tools/usb/raw/news.omg "$d/omg-usb-news" >/dev/null 2>&1
osb_build=$("$OSB_W/build_os" --size 64 --add "$d/usb_test=bin/usb_test" --add "$d/usb_printers=bin/omg-usb-printers" \
    --add "$d/omg-usb-talk=bin/omg-usb-talk" --add "$d/omg-usb-news=bin/omg-usb-news" "$d/os" 2>&1)
assert_contains "the disk with the programs for printers on USB builds" "14 files" "$osb_build"
for try in 1 2 3 4 5; do
    port=$((20000 + RANDOM % 12000))
    "$d/printer" "$port" "$d/paper" office > "$d/printer.txt" 2>&1 &
    paper=$!
    sleep 0.5
    grep -q ready "$d/paper/log" 2>/dev/null && break
done
osb_start usbprint "$d/os.img" -snapshot -M q35 -smp 4 -device qemu-xhci,id=usb \
    -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
    -chardev "socket,id=paper,path=$d/usb.sock,server=on,wait=off" -device usb-redir,chardev=paper,bus=usb.0
osb_wait '^\[OMG-OS\] Console ready'
osb_type "usb_test real /bin/omg-usb-printers alt:full"
timeout $((OSB_TIMEOUT * 4)) "$d/usb_thing" "$d/usb.sock" "printer:port=$port:alt:full" > "$d/thing.txt" 2>&1 &
pid=$!
osb_wait '^\[TERM\] pull it out'
kill "$pid" 2>/dev/null
wait "$pid" 2>/dev/null
osb_wait '^\[TERM\] the service ends'
osb_stop
kill "$paper"
wait "$paper" 2>/dev/null
assert_eq "it is found, asked by several programs at once, printed on and pulled out" \
"it is there for others
it is found
what it says about itself
eight programs ask at the same time
questions of all lengths
several questions on one connection
old and wrong questions
a page that is not there
a document arrives as it was
while others ask
it is printed
after eight that hung up
the next document is whole
pull it out
it is not there any more when it is pulled out
the service ends" \
    "$(tr -d '\r' < "$OSB_LOG" | sed -n 's/^\[TERM\] //p' | sed -n '/^it is there/,/^the service ends/p')"
"$d/usb_test" document "$d/document"
assert_eq "both documents have come through the cable as they were" "yes yes" \
    "$(for part in $(sed -n 's/^it has all of document \([0-9]*\),.*/\1/p' "$d/paper/log"); do cmp -s "$d/document" "$d/paper/$part" && echo yes || echo no; done | xargs)"
assert_eq "and nobody has done what one must not do" "" "$(cat "$d/paper/log" "$d/thing.txt" | grep "WRONG\|broken\|rror"; grep 'PANIC\|BUG' "$OSB_LOG")"
}

# === Encrypted disks ========================================================
# osb_password <count> <password>: type it when the computer asks for the <count>th time.
osb_password() {
    osb_until 'unlock: asking for the password' "$1"
    osb_type "$2"
}

# The programs that both parts need, in $osb_d, and in $osb_asks what goes with a system to
# ask for the password.
osb_crypt_tools() {
    osb_d="$OSB_W/$1"
    mkdir -p "$osb_d"
    "$OMG_NATIVE" --build tools/os/unlock/unlock.omg "$osb_d/unlock"
    "$OMG_NATIVE" --build tests/fixtures/os/locked.omg "$osb_d/locked"
    "$OMG_NATIVE" --build tests/crypt/texts_test.omg "$osb_d/texts_test"
    "$OMG_NATIVE" tools/os/unlock/make_texts.omg "$osb_d/texts"
    osb_asks=(--asks "$osb_d/unlock=bin/init" --asks tools/draw/fonts/Inter-Regular.ttf=usr/share/fonts/Inter-Regular.ttf)
    local code
    for code in "$osb_d"/texts/*; do osb_asks+=(--asks "$code=usr/share/unlock/${code##*/}"); done
}

# osb_card <name> <language> <keyboard>: is the question on the screen, in this language?
# It says so before it is drawn, which takes a slow machine some time.
osb_card() {
    local i said
    for i in {1..20}; do
        osb_picture "$1"
        said=$("$osb_d/texts_test" "$osb_d/texts" on "$OSB_W/$1.ppm" "$2" "$3" 2>&1)
        [ "$said" != "it is there" ] || break
    done
    echo "$said"
}

# A whole system with /bin/init and services on an encrypted disk: a new password, an
# update, and a repair.
osb_part_cryptupdate() {
    section "OMG-OS: updates of encrypted disks"
    osb_crypt_tools cryptupdate > /dev/null
    local d="$osb_d/whole.img" res="$OSB_W/crypt-update.res"
    osb_updaters "$osb_d/up"
    osb_build=$({
        osb_system one 1800000000 ticks --add "$OSB_U/disk=bin/omg-disk" "${osb_asks[@]}"
        osb_system bare 1800000050 ticks
        "$OMG_NATIVE" --build tools/os/check/fsck.omg "$OSB_U/fsck"
        "$OMG_NATIVE" --build --raw tools/unix/raw/mount.omg "$OSB_U/mount"
        osb_system new 1800000100 ticks --add "$OSB_U/install=bin/omg-install" --add "$OSB_U/fsck=bin/fsck" --add "$OSB_U/mount=bin/mount" "${osb_asks[@]}"
        "$osb_d/locked" install "$OSB_U/one.img" "$d" "first word"
        "$osb_d/locked" put "$d" "first word" "$OSB_U/bare.update" bare.update
        "$osb_d/locked" put "$d" "first word" "$OSB_U/new.update" new.update
    } 2>&1)
    assert_eq "a whole system is put on an encrypted disk" "3" "$(printf '%s\n' "$osb_build" | grep -c 'signed by test')"
    {
        osb_start crypt-update - -m 256M -M q35 -cpu max -smp 4 -fw_cfg "name=opt/omgos/cmdline,string=console=serial terminal=root" $(osb_sata "$d")
        osb_password 1 "first word"
        osb_comes "init and its services run" 'init: update: done$'
        osb_type "omg-disk --change"
        osb_wait 'Which password is to be changed' && osb_type "first word"
        osb_wait 'What is the new password' && osb_type "short"
        osb_seen "a short password will not do" '^\[TERM\] That does not work: it needs 8'
        osb_wait 'What is the new password' 2 && osb_type "second words"
        osb_wait 'Once more:' && osb_type "second words"
        osb_seen "the password is changed" '^\[TERM\] The password is changed'
        osb_expect "so is the language" "omg-disk --language ar" '^\[TERM\] When the computer starts, it asks for the password in '
        osb_expect "an update that cannot ask for it is refused" "omg-update bare.update" '^\[TERM\] omg-update: this disk is encrypted, and the update has'
        osb_expect "one that can is installed" "omg-update new.update &" "$osb_updated"
        osb_type "reboot"
        osb_comes "the new system is on trial" '^\[OMG-OS\] This is system 2, on trial for 300 seconds'
        osb_until 'unlock: asking for the password' 2
        osb_build=$(osb_card crypt-ar ar German)
        [ "$osb_build" = "it is there" ] && printf 'ok\t' || printf 'no\t'
        echo "which is Arabic now: $osb_build"
        osb_type "first word"
        osb_comes "the old password does not count any more" 'unlock: that is not the password'
        osb_type "second words"
        osb_comes "the new one does, and the new system stays" '^\[OMG-OS\] The new system works'
        osb_wait 'init: update: done$' 2
        osb_type "fsck"
        osb_seen "its files are checked while it runs" '^\[TERM\] Everything is whole: '
        osb_stop

        # Whatever it starts from is gone.
        dd if=/dev/zero of="$d" bs=440 count=1 conv=notrunc status=none
        dd if=/dev/zero of="$d" bs=1M seek=1 count=40 conv=notrunc status=none
        dd if=/dev/zero of="$d" bs=512 seek=198656 count=8 conv=notrunc status=none
        osb_updating crypt-repair -cpu max -drive "if=none,id=stick,format=raw,snapshot=on,file=$OSB_U/new.img" -device ide-hd,drive=stick,bus=ide.0,bootindex=0 \
            -drive "if=none,id=os,format=raw,file=$d" -device ide-hd,drive=os,bus=ide.1
        osb_type "omg-install --repair"
        osb_wait '^\[TERM\] Which one is to be repaired' && osb_type "sdb"
        osb_wait 'are encrypted. What is their password' && osb_type "second"
        osb_seen "to repair it takes the password" '^\[TERM\] That is not the password'
        osb_wait 'are encrypted. What is their password' 2 && osb_type "second words"
        osb_wait '^\[TERM\] To go on, type: repair sdb' && osb_type "repair sdb"
        osb_seen "then it is repaired" '^\[TERM\] OMG OS is repaired'
        osb_stop
        osb_start crypt-repaired - -m 256M -M q35 -cpu max -fw_cfg "name=opt/omgos/cmdline,string=console=serial" $(osb_sata "$d")
        osb_password 1 "second words"
        osb_comes "and starts" 'init: update: done$'
        # No terminal=root this time.
        osb_type "write typed.txt x"
        sleep 2
        if grep -q 'typed.txt\|Saved' "$OSB_LOG"; then printf 'no\t'; else printf 'ok\t'; fi
        echo "while init runs, the kernel's terminal takes no commands"
        osb_stop

        # Its files are damaged. They are looked at from outside, and repaired from inside.
        "$osb_d/locked" hurt "$d" "second words"
        osb_build=$(printf 'second words\n' | "$OSB_U/fsck" "$d" 2>&1)
        case $osb_build in
            *"is encrypted."*"This is wrong as well:"*"To repair it: "*) printf 'ok\t' ;;
            *) printf 'no\t' ;;
        esac
        echo "damage is found from outside too, with the password: ${osb_build##*$'\n'}"
        osb_start crypt-hurt - -m 256M -M q35 -cpu max -fw_cfg "name=opt/omgos/cmdline,string=console=serial terminal=root" $(osb_sata "$d")
        osb_password 1 "second words"
        osb_wait 'init: work: started'
        osb_type "fsck -y"
        osb_seen "the files of the running system are repaired" '^\[TERM\] The disk is repaired: '
        osb_password 2 "second words"
        osb_comes "and it starts again" 'init: update: done$'
        osb_type "fsck"
        osb_seen "with files that are whole" '^\[TERM\] Everything is whole: '
        osb_stop
    } > "$res"
    osb_report crypt-update 19
    assert_contains "nothing is wrong with its files" "0 problems" "$("$osb_d/locked" check "$d" "second words" 2>&1)"
    assert_eq "and what is in front of them is there twice again" "LUKS SKUL" \
        "$(dd if="$d" bs=512 skip=198656 count=1 status=none | head -c 4) $(dd if="$d" bs=512 skip=198688 count=1 status=none | head -c 4)"
}

osb_part_crypt() {
section "OMG-OS: encrypted disks"
if ! command -v mkfs.fat >/dev/null || ! command -v mcopy >/dev/null; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "dosfstools and mtools are installed" "OMG_OS_REQUIRE_QEMU is set and one of them is not there"
    else
        echo "  (skipped: dosfstools or mtools is not installed)"
    fi
    return
fi
export PATH="$PATH:/usr/sbin:/sbin"
osb_crypt_tools crypt > /dev/null
osb_build=$({
    "$OMG_NATIVE" --build tests/fixtures/os/ucrypt.omg "$osb_d/ucrypt"
    truncate -s 16M "$osb_d/fat.img"
    mkfs.fat -F 16 -n SAFE "$osb_d/fat.img"
    printf 'kept in a safe\n' > "$osb_d/inside.txt"
    mcopy -i "$osb_d/fat.img" "$osb_d/inside.txt" ::
    "$osb_d/locked" wrap "$osb_d/fat.img" "$osb_d/second.img" "other" > "$osb_d/key"
    "$OSB_W/build_os" --size 32 --add "$osb_d/ucrypt=bin/ucrypt" --add "$osb_d/key=usr/key" "${osb_asks[@]}" "$osb_d/from"
    "$osb_d/locked" install "$osb_d/from.img" "$osb_d/disk.img" "Zebra 42 yy"
} 2>&1)
assert_contains "a system is put on an encrypted disk" "0 problems" "$("$osb_d/locked" check "$osb_d/disk.img" "Zebra 42 yy" 2>&1)$osb_build"
if command -v cryptsetup >/dev/null; then
    printf 'other' | cryptsetup open --test-passphrase --key-file - "$osb_d/second.img" 2>&1
    assert_eq "cryptsetup of Linux takes the password too" "0" "$?"
elif [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
    fail "cryptsetup is installed" "OMG_OS_REQUIRE_QEMU is set and it is not there"
fi

# The keyboard is a German one: y and z are in each other's place. This processor has
# no instructions for AES.
osb_start crypt "$osb_d/disk.img" -M q35 -m 256M -cpu qemu64 -smp 2 "${osb_full[@]}" \
    -drive "if=none,id=second,format=raw,file=$osb_d/second.img" -device ide-hd,drive=second,bus=ide.1
osb_wait '^\[TERM\] unlock: asking for the password of sda3'
assert_eq "it asks for the password" "0" "$?"
assert_eq "in the language of the installation" "it is there" "$(osb_card crypt-de de German)"
osb_type "Yebra 42"
osb_wait '^\[TERM\] unlock: that is not the password'
assert_eq "and not every one will do" "0" "$?"
osb_type "Yebra 42 zz"
osb_wait '^\[OMG-OS\] The files are on an encrypted disk' && osb_wait '^\[TERM\] unlock: crypt0 is open' \
    && osb_wait '^\[TERM\] init (pid 1) ended, exit code 0'
assert_eq "the right one opens the disk" "0" "$?"
osb_type "write kept.txt behind a password"
osb_wait '^\[TERM\] Saved'
assert_eq "a file is saved on it" "0" "$?"
osb_type "ucrypt"
osb_wait '^\[TERM\] crypt done$'
assert_eq "who may do what with encrypted disks" "$(cat tests/fixtures/os/ucrypt.out)" \
    "$(tr -d '\r' < "$OSB_LOG" | sed -n '/^\[TERM\] what is open:$/,/^\[TERM\] crypt done$/p' | sed 's/^\[TERM\] //')"
osb_type "mount crypt1 /safe"
osb_wait '^\[TERM\] /safe: ' && osb_type "cat /safe/inside.txt" && osb_wait '^\[TERM\] kept in a safe$'
assert_eq "a filesystem in the other one is mounted" "0" "$?"
osb_type "write /safe/new.txt also kept"
osb_wait '^\[TERM\] Saved' 2
osb_type "ucrypt close crypt1"
osb_wait '^\[TERM\] close crypt1: os error 16'
assert_eq "it cannot be closed while it is mounted" "0" "$?"
osb_type "umount /safe"
osb_type "ucrypt close crypt1"
osb_wait '^\[TERM\] close crypt1: ok'
assert_eq "but after that" "0" "$?"
# What is in the memory of the machine now. The kernel has the key of the open disk
# once, in the order in which it was made.
osb_monitor "pmemsave 0 0x10000000 \"$osb_d/memory\""
osb_until_size "$osb_d/memory" 268435456
osb_key=$("$osb_d/locked" key "$osb_d/disk.img" "Zebra 42 yy")
osb_hex() { printf '%s' "$1" | od -An -v -tx1 | tr -d ' \n'; }
assert_eq "no program has left the key or the password in memory, and the closed disk's is gone" "1 0 0 0" \
    "$("$osb_d/locked" seen "$osb_d/memory" "${osb_key:0:64}" "$(osb_hex "$osb_key")" "$(osb_hex "Zebra 42 yy")" "$(cut -c1-64 "$osb_d/key")")"
rm -f "$osb_d/memory"
osb_type "ucrypt open sdb 32768 0"
osb_wait '^\[TERM\] open sdb 32768 0: ok' && osb_type "mount crypt1 /again" && osb_type "cat /again/new.txt" \
    && osb_wait '^\[TERM\] also kept$'
assert_eq "opened again, the new file is there" "0" "$?"
osb_type "shutdown"
osb_gone
assert_contains "nothing is wrong with the files" "0 problems" "$("$osb_d/locked" check "$osb_d/disk.img" "Zebra 42 yy" 2>&1)"
assert_eq "and the new one can be read from outside" "behind a password" "$("$osb_d/locked" cat "$osb_d/disk.img" "Zebra 42 yy" /kept.txt 2>&1)"
! grep -aq "behind a password" "$osb_d/disk.img"
assert_eq "but not without the password" "0" "$?"

# From UEFI, with a processor that has instructions for AES, everything on USB, and
# another password. The second disk is a stick now, and is pulled out.
[ -n "$osb_ovmf" ] || return
"$osb_d/locked" add "$osb_d/disk.img" "Zebra 42 yy" "words 2 and 3"
# The first copy of what is in front of the files is gone; there is a second one.
dd if=/dev/zero of="$osb_d/disk.img" bs=512 seek=198656 count=8 conv=notrunc status=none
osb_start crypt-uefi - -M q35,pit=off,i8042=off -m 512M -cpu max -smp 4 -bios "$osb_ovmf" "${osb_full[@]}" \
    -device qemu-xhci,id=usb -device usb-kbd,bus=usb.0,port=1 \
    -drive "if=none,id=os,format=raw,file=$osb_d/disk.img" -device nvme,serial=1,drive=os \
    -blockdev "driver=raw,node-name=stick,file.driver=file,file.filename=$osb_d/second.img" \
    -device usb-storage,id=st1,drive=stick,bus=usb.0,port=2 \
    -blockdev driver=null-co,node-name=empty,size=16777216,read-zeroes=on
osb_wait 'unlock: asking for the password of nvme0n1p3' && osb_wait '^\[OMG-OS\] USB .* keyboard$'
osb_type "words 2 and 3"
osb_wait 'unlock: crypt0 is open' && osb_wait 'init (pid 1) ended, exit code 0' && osb_wait '^\[OMG-OS\] USB .*, disk$'
assert_eq "UEFI, NVMe, a USB keyboard and another password" "0" "$?"
osb_type "cat kept.txt"
osb_wait '^\[TERM\] behind a password$'
assert_eq "the file is there" "0" "$?"
osb_type "ucrypt open sda 32768 0"
osb_wait '^\[TERM\] open sda 32768 0: ok' && osb_wait '^\[OMG-OS\] crypt1, .* is at /media/SAFE$' && osb_type "cat /media/SAFE/new.txt" \
    && osb_wait '^\[TERM\] also kept$'
assert_eq "an encrypted stick is opened, and its files turn up in /media" "0" "$?"
osb_monitor "device_del st1"
osb_wait 'disk unplugged$'
osb_type "cat /media/SAFE/inside.txt"
osb_type "ucrypt close crypt1"
osb_wait '^\[TERM\] close crypt1: os error 2'
assert_eq "when it is pulled out, what was in it is gone too" "0" "$?"
osb_monitor "device_add usb-storage,id=st2,drive=stick,bus=usb.0,port=2"
osb_wait '^\[OMG-OS\] USB .*, disk$' 2
osb_type "ucrypt open sda 32768 0"
osb_wait '^\[TERM\] open sda 32768 0: ok' 2 && osb_wait '^\[OMG-OS\] crypt1, .* is at /media/SAFE$' 2 && osb_type "cat /media/SAFE/new.txt" \
    && osb_wait '^\[TERM\] also kept$' 2
assert_eq "and it can be opened again" "0" "$?"
osb_monitor "device_add usb-storage,id=st3,drive=empty,bus=usb.0,port=3"
osb_wait '^\[OMG-OS\] USB .*, disk$' 3
osb_type "umount /media/SAFE"
osb_type "ucrypt close crypt1"
osb_wait '^\[TERM\] close crypt1: ok' && osb_type "ucrypt disks" && osb_wait '^\[TERM\] disks: crypt0 sda sdb$'
assert_eq "closing it gives no other disk another name" "0" "$?"
osb_stop
assert_contains "the system still has no problems" "0 problems" "$("$osb_d/locked" check "$osb_d/disk.img" "words 2 and 3" 2>&1)"

# The whole system on a stick. Its files are those of the system, and not one more thing for /media.
osb_start crypt-stick - -M q35,pit=off,i8042=off -m 512M -cpu max -smp 4 -bios "$osb_ovmf" "${osb_full[@]}" \
    -device qemu-xhci,id=usb -device usb-kbd,bus=usb.0,port=1 \
    -drive "if=none,id=os,format=raw,file=$osb_d/disk.img" -device usb-storage,drive=os,bus=usb.0,port=2,removable=on
osb_wait 'unlock: asking for the password of sda3' && osb_wait '^\[OMG-OS\] USB .* keyboard$'
osb_type "words 2 and 3"
osb_wait 'unlock: crypt0 is open' && osb_wait 'init (pid 1) ended, exit code 0'
osb_type "cat kept.txt"
osb_wait '^\[TERM\] behind a password$'
assert_eq "an encrypted system starts from a stick" "0" "$?"
osb_type "umount /media/OMGOS"
osb_wait '^\[TERM\] /media/OMGOS: '
assert_eq "and its files are not in /media as well" "0" "$(grep -c 'crypt0.* is at /media' "$OSB_LOG")"
osb_stop
}

# === Filesystems that programs look after ===================================
osb_part_foreign() {
section "OMG-OS: disks of Linux and Windows, and filesystems as programs"
osb_d="$OSB_W/foreign"
mkdir -p "$osb_d"
for osb_p in ufuse ufwrite; do
    { cat tests/fixtures/os/rawlib.omg; tail -n +2 "tests/fixtures/os/$osb_p.omg"; } > "$osb_d/$osb_p.omg"
    "$OMG_NATIVE" --build --raw "$osb_d/$osb_p.omg" "$osb_d/$osb_p" >/dev/null 2>&1
done
"$OMG_NATIVE" --build --raw tools/unix/raw/mount.omg "$osb_d/mount" >/dev/null 2>&1
"$OMG_NATIVE" --build tools/os/foreign/mount.omg "$osb_d/omg-mount" >/dev/null 2>&1
"$OMG_NATIVE" --build tests/foreign/foreign_test.omg "$osb_d/uforeign" >/dev/null 2>&1
{ cat tests/fixtures/os/rawlib.omg; tail -n +2 tests/folders/calls.omg; } > "$osb_d/calls.omg"
"$OMG_NATIVE" --build --raw "$osb_d/calls.omg" "$osb_d/calls" >/dev/null 2>&1
"$OMG_NATIVE" --build tests/foreign/ntfs_test.omg "$osb_d/ntfs" >/dev/null 2>&1
"$OMG_NATIVE" --build tests/foreign/ext4_test.omg "$osb_d/ext" >/dev/null 2>&1
osb_add=(--add "$osb_d/mount=bin/umount")
for osb_p in ufuse ufwrite mount omg-mount uforeign calls; do osb_add+=(--add "$osb_d/$osb_p=bin/$osb_p"); done
for osb_p in ext4 inline ext2 crash clusters ntfs asleep btrfs xfs-crash apfs hfs-crash; do
    gzip -dc "tests/foreign/disks/$osb_p.img.gz" > "$osb_d/$osb_p.img"
    # Users and groups have 16 bits here. Who does not fit in there is nobody.
    sed 's/:70000 /:65534 /' "tests/foreign/disks/$osb_p.txt" > "$osb_d/$osb_p.txt"
    osb_add+=(--add "$osb_d/$osb_p.txt=want/${osb_p%-*}")
done
# Two that Windows has encrypted: a disk, and a whole stick. A file with the key opens both,
# because a password takes a minute in here.
"$OMG_NATIVE" --build tests/foreign/lock.omg "$osb_d/lock" >/dev/null 2>&1
gzip -dc tests/foreign/disks/exfat.img.gz > "$osb_d/exfat.img"
"$osb_d/lock" "$osb_d/asleep.img" "$osb_d/bit.img" 32773 512 "file=$osb_d/key.BEK" &
"$osb_d/lock" "$osb_d/exfat.img" "$osb_d/togo.img" 32772 512 togo password=secret "file=$osb_d/same.BEK"
wait $!
# And one as Ubuntu encrypts it, with LVM inside. foreign.sh says where the volume is.
"$OMG_NATIVE" --build tests/foreign/linux.omg "$osb_d/linux" >/dev/null 2>&1
gzip -dc tests/foreign/disks/lvm.img.gz > "$osb_d/lvm.img"
osb_i=0
for osb_p in 0 1 2 3 4 5 6 7 13 14 17 18; do
    dd if="$osb_d/ext4.img" of="$osb_d/lvm.img" bs=1M count=1 skip=$osb_i seek=$((osb_p + 1)) conv=notrunc 2>/dev/null
    osb_i=$((osb_i + 1))
done
"$osb_d/linux" "$osb_d/lvm.img" "$osb_d/luks.img" 2 aes-xts-plain64 64 sha256 argon2id 512 secret
osb_add+=(--add "$osb_d/key.BEK=want/key" --add tests/foreign/disks/exfat.txt=want/exfat --add tests/foreign/disks/btrfs-raid5.txt=want/raid)
# And one on four disks. The last one is on a stick.
"$OMG_NATIVE" --build tests/foreign/raid_test.omg "$osb_d/raid" >/dev/null 2>&1
gzip -dc tests/foreign/disks/btrfs-raid5.pack.gz > "$osb_d/raid.pack"
"$osb_d/raid" unpack "$osb_d/raid.pack" "$osb_d"
osb_build=$("$OSB_W/build_os" --size 40 "${osb_add[@]}" "$osb_d/os" 2>&1)
assert_contains "an image with programs for that" "31 files" "$osb_build"
cp "$osb_d/ntfs.img" "$osb_d/changed.img"
cp "$osb_d/ext4.img" "$osb_d/changed4.img"

# A stick with FAT, which the kernel mounts by itself, beside them.
osb_fat=()
if command -v mkfs.fat >/dev/null; then
    mkfs.fat -C -n PLAIN "$osb_d/fat.img" 4096 >/dev/null 2>&1
    osb_fat=(-drive "if=none,id=d9,format=raw,file=$osb_d/fat.img" -device usb-storage,id=st2,drive=d9,bus=usb.0)
fi
osb_togo=sd$([ "${#osb_fat[@]}" -eq 0 ] && echo h || echo i)
osb_last=sd$([ "${#osb_fat[@]}" -eq 0 ] && echo i || echo j)
osb_start foreign "$osb_d/os.img" -M q35 -smp 2 -nic none -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
    -drive "if=none,id=d1,format=raw,snapshot=on,file=$osb_d/ext4.img" -device ide-hd,drive=d1,bus=ide.1 \
    -drive "if=none,id=d2,format=raw,snapshot=on,file=$osb_d/inline.img" -device ide-hd,drive=d2,bus=ide.2 \
    -drive "if=none,id=d3,format=raw,snapshot=on,file=$osb_d/ext2.img" -device ide-hd,drive=d3,bus=ide.3 \
    -drive "if=none,id=d4,format=raw,snapshot=on,file=$osb_d/crash.img" -device ide-hd,drive=d4,bus=ide.4 \
    -drive "if=none,id=d5,format=raw,snapshot=on,file=$osb_d/clusters.img" -device ide-hd,drive=d5,bus=ide.5 \
    -drive "if=none,id=d6,format=raw,snapshot=on,file=$osb_d/ntfs.img" -device virtio-blk-pci,drive=d6 \
    -drive "if=none,id=d7,format=raw,snapshot=on,file=$osb_d/asleep.img" -device virtio-blk-pci,drive=d7 \
    -device qemu-xhci,id=usb -drive "if=none,id=d8,format=raw,snapshot=on,file=$osb_d/clusters.img" -device usb-storage,id=st1,drive=d8,bus=usb.0 "${osb_fat[@]}" \
    -drive "if=none,id=d10,format=raw,snapshot=on,file=$osb_d/bit.img" -device virtio-blk-pci,drive=d10 \
    -drive "if=none,id=d11,format=raw,snapshot=on,file=$osb_d/togo.img" -device usb-storage,id=st3,drive=d11,bus=usb.0 \
    -drive "if=none,id=d12,format=raw,snapshot=on,file=$osb_d/luks.img" -device virtio-blk-pci,drive=d12 \
    -drive "if=none,id=d13,format=raw,snapshot=on,file=$osb_d/btrfs.img" -device virtio-blk-pci,drive=d13 \
    -drive "if=none,id=d14,format=raw,file=$osb_d/changed.img" -device virtio-blk-pci,drive=d14 \
    -drive "if=none,id=d15,format=raw,snapshot=on,file=$osb_d/xfs-crash.img" -device virtio-blk-pci,drive=d15 \
    -drive "if=none,id=d16,format=raw,file=$osb_d/changed4.img" -device virtio-blk-pci,drive=d16 \
    -drive "if=none,id=d17,format=raw,snapshot=on,file=$osb_d/1.img" -device virtio-blk-pci,drive=d17 \
    -drive "if=none,id=d18,format=raw,snapshot=on,file=$osb_d/2.img" -device virtio-blk-pci,drive=d18 \
    -drive "if=none,id=d19,format=raw,snapshot=on,file=$osb_d/3.img" -device virtio-blk-pci,drive=d19 \
    -drive "if=none,id=d20,format=raw,snapshot=on,file=$osb_d/4.img" -device usb-storage,id=st4,drive=d20,bus=usb.0 \
    -drive "if=none,id=d21,format=raw,snapshot=on,file=$osb_d/apfs.img" -device virtio-blk-pci,drive=d21 \
    -drive "if=none,id=d22,format=raw,snapshot=on,file=$osb_d/hfs-crash.img" -device virtio-blk-pci,drive=d22
osb_wait '^\[OMG-OS\] Console ready'

# osb_printed <command> <last line>: run it, and show what it has printed on the terminal
osb_printed() {
    local seen
    seen=$(grep -c "^\\[TERM\\] $2" "$OSB_LOG")
    osb_type "$1"
    osb_wait "^\\[TERM\\] $2" $((seen + 1))
    tr -d '\r' < "$OSB_LOG" | sed -n "/^\\[TERM\\] .*\\\$ ${1//\//\\/}\$/,/^\\[TERM\\] $2/p" | sed -n '1d; s/^\[TERM\] //p' | grep -v '^Stopped: '
}
osb_type "mkdir mnt"
osb_wait '^\[TERM\] Created'
osb_type "uforeign mounts /mnt sdb-ext4 sdc-inline sdd-ext2 sde-crash sdf-clusters vda-ntfs vdb-asleep"
osb_wait '^\[TERM\] mounts done'
for osb_p in "ext4: all 382" "inline: all 157" "ext2: all 157" "crash: all 69" "clusters: all 69" "ntfs: all 296" \
    "asleep: (Windows is only asleep, an) all 81"; do
    assert_eq "${osb_p%%:*}: every file is the same" "1" "$(grep -c "^\[TERM\] $osb_p are the same" "$OSB_LOG")"
done
assert_eq "and after umount none of them is there" "1" "$(grep -c '^\[TERM\] mounts done, 0 left' "$OSB_LOG")"
osb_locked=$(osb_printed "uforeign mounts /mnt vdc-asleep-/want/key $osb_togo-exfat-/want/key" "mounts done")
assert_eq "a disk and a stick that Windows has encrypted, with the file that has their key" "asleep: (Windows is only asleep, an) all 81 are the same
exfat: all $(wc -l < tests/foreign/disks/exfat.txt) are the same
mounts done, 0 left" "$osb_locked"
assert_eq "one that Linux has encrypted, with its password" "ext4: all 382 are the same
mounts done, 0 left" "$(osb_printed "uforeign mounts /mnt vdd-ext4-secret" "mounts done")"

assert_eq "one with btrfs, its subvolumes and a snapshot" "btrfs: all $(wc -l < tests/foreign/disks/btrfs.txt) are the same
mounts done, 0 left" "$(osb_printed "uforeign mounts /mnt vde-btrfs" "mounts done")"
assert_eq "one on four disks: the others in the computer are found, and the one on a stick is not taken" \
    "raid: (Only 3 of the 4 disks of t) all $(wc -l < tests/foreign/disks/btrfs-raid5.txt) are the same
mounts done, 0 left" "$(osb_printed "uforeign mounts /mnt vdj-raid" "mounts done")"
assert_eq "nor does a stick get disks of the computer" "omg-mount: not supported: this is on another disk of this btrfs, or on several of them" \
    "$(osb_printed "omg-mount /dev/$osb_last /mnt" "omg-mount: ")"
assert_eq "one with XFS, after a crash" "xfs: all $(wc -l < tests/foreign/disks/xfs-crash.txt) are the same
mounts done, 0 left" "$(osb_printed "uforeign mounts /mnt vdg-xfs" "mounts done")"
assert_eq "two of a Mac, the older one after a crash" "apfs: all $(wc -l < tests/foreign/disks/apfs.txt) are the same
hfs: all $(wc -l < tests/foreign/disks/hfs-crash.txt) are the same
mounts done, 0 left" "$(osb_printed "uforeign mounts /mnt vdl-apfs vdm-hfs" "mounts done")"

assert_eq "without saying where, they are in /media, each of them once" "$(cat tests/fixtures/os/uforeign.media)" \
    "$(osb_printed "uforeign media vda vdb" "media done" | grep -v PLAIN)"
[ "${#osb_fat[@]}" -eq 0 ] ||
    assert_eq "and a stick of the kernel's own beside them" "2" "$(grep -c '^\[TERM\] /dev/sdh /media/PLAIN vfat rw' "$OSB_LOG")"

# An NTFS that is written to, by the same calls as an ordinary disk here. umount comes back when
# nothing is left to do, so the disk is copied at once.
mkdir "$osb_d/ordinary"
assert_eq "random calls give the same on an NTFS as on an ordinary disk" "umount: , 0 left" \
    "$(osb_printed "uforeign calls vdf /mnt 7 1500 simple" "umount: " | diff <(cd "$osb_d/ordinary" && "$osb_d/calls" 7 1500 simple 2>&1 | sed 's/Größe 語/Gr??e ?/g') - | sed -n '/^[0-9]/d; s/^> //; 1,8p')"
cp "$osb_d/changed.img" "$osb_d/after.img"
assert_eq "after umount everything is on the disk, and nothing is wrong with it" "the same
all is well" "$("$osb_d/ntfs" same "$osb_d/after.img" x "$osb_d/ordinary" 2>&1; "$osb_d/ntfs" check "$osb_d/after.img" 2>&1)"
# And an ext4, which can do all that an ordinary disk can. The calls take rights away as well, which
# does not keep root out there. So it has to be root here, too.
osb_root=no
[ "$(id -u)" != 0 ] || osb_root=""
if [ "$osb_root" = no ] && [ -n "${CI:-}" ] && sudo -n true 2>/dev/null; then osb_root="sudo -n"; fi
osb_said=$(osb_printed "uforeign calls vdh /mnt 8 1500" "umount: ")
cp "$osb_d/changed4.img" "$osb_d/after4.img"
if [ "$osb_root" = no ]; then
    echo "  (random calls on an ext4 are not compared with an ordinary disk: that needs root)"
else
    mkdir "$osb_d/ordinary4"
    assert_eq "random calls give the same on an ext4 as on an ordinary disk" "umount: , 0 left" \
        "$(diff <($osb_root sh -c "cd '$osb_d/ordinary4' && '$osb_d/calls' 8 1500" 2>&1 | sed 's/Größe 語/Gr??e ?/g') <(printf '%s\n' "$osb_said") | sed -n '/^[0-9]/d; s/^> //; 1,8p')"
    assert_eq "and the files are the same afterwards" "the same" "$($osb_root "$osb_d/ext" same "$osb_d/after4.img" x "$osb_d/ordinary4" 2>&1)"
    $osb_root rm -rf "$osb_d/ordinary4"
fi
assert_eq "and nothing is wrong with it either" "well" \
    "$(! command -v e2fsck >/dev/null || e2fsck -fn "$osb_d/after4.img" >"$osb_d/e2fsck.out" 2>&1 && echo well || head -8 "$osb_d/e2fsck.out")"

osb_type "omg-mount /dev/sdg /mnt"
osb_type "uforeign there /mnt"
osb_wait '^\[TERM\] /mnt has [1-9]'
assert_eq "one on a USB stick" "0" "$?"
osb_monitor "device_del st1"
osb_wait '^\[OMG-OS\] USB .* unplugged'
osb_type "uforeign files /mnt"
osb_wait '^\[TERM\] files: '
assert_eq "without the stick there are errors and nothing else" "0" "$?"
osb_type "umount /mnt"
osb_type "uforeign there /mnt"
osb_wait '^\[TERM\] /mnt has 0$'
assert_eq "and it can be let go" "0" "$?"

assert_eq "a filesystem that a program looks after is as on Linux" "$(cat tests/fixtures/os/ufuse.out)" "$(osb_printed "ufuse" "fuse done")"
assert_eq "programs that hang, die or lie" "$(cat tests/fixtures/os/ufuse.alone)" "$(osb_printed "ufuse alone" "fuse done")"
assert_eq "nonsense for answers" "the memory is there again
remove the directory = 0
fuse done" "$(osb_printed "ufuse mad 1 15" "fuse done")"
assert_eq "files of a program can be changed as on Linux" "$(cat tests/fixtures/os/ufwrite.out)" "$(osb_printed "ufwrite" "write done")"
assert_eq "and it can end, or stand still, while they are" "everybody has ended = 20
break done" "$(osb_printed "ufwrite break" "break done" | tail -2)"
osb_stop
}

osb_part() { "osb_part_$1"; }
OSB_PARTS="${OS_BOOT:-main programs spawn storm maps threads turns calls clock screen first terminal files machines sata nvme virtio vscsi usb oldusb sticks uasp liar fat large foreign gpt install choose update beside crypt cryptupdate power acpi rest network cores uefi sound usbsound oldsound usbfiles pci phones webcam usbprint braille panic broken}"
# OS_BOOT_PART=1/2: only what the first of two computers does.
[ -z "${OS_BOOT_PART:-}" ] || OSB_PARTS=$(part_of "$OS_BOOT_PART" os-boot/ $OSB_PARTS)
OSB_PARTS=$(longest_first os-boot/ $OSB_PARTS)
# One after the other, when the others are done: what counts turns, and sound and pictures over USB,
# which QEMU's controllers do not wait with when the computer has too much to do.
OSB_ALONE=" turns usbsound oldsound webcam "
OSB_BESIDE=""
for osb_p in $OSB_PARTS; do case "$OSB_ALONE" in *" $osb_p "*) ;; *) OSB_BESIDE="$OSB_BESIDE $osb_p" ;; esac; done
[ -z "$OSB_BESIDE" ] || side_by_side osb_part $OSB_BESIDE
for osb_p in $OSB_PARTS; do case "$OSB_ALONE" in *" $osb_p "*) osb_part "$osb_p" ;; esac; done
[ -z "$OSB_BESIDE" ] || show_times "part of it" "$SIDE_TIMES"
# A part that needs another kernel makes a directory for it. In the common one it would give
# that kernel to all parts that build after it.
assert_eq "no part has changed the source that all of them build from" "" \
    "$(diff -rq tools/os/kernel "$OSB_W/kernel"; diff -rq tools/os/efi "$OSB_W/efi")"
assert_eq "no line was waited for in vain" "" "$(cat "$OSB_W/in-vain" 2>/dev/null)"

trap - PIPE
fi
