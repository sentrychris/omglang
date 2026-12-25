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
#   2. The desktop is on the screen: a screen dump is not blank.
#   3. A matrix of other machines boots to a passing self-test: little
#      memory, more memory than the kernel uses, a CPU with every feature,
#      and one with no sound card and no disk that the kernel can use. One
#      with a very slow disk still saves a file.
#   4. SATA disks: the same self-test and a file that survives a reboot, the
#      right disk among several with the others left untouched, and a disk
#      that reports errors.
#   5. A fault in the kernel itself stops the machine and says why, on COM1
#      and on the screen.
#   6. The test can fail: a kernel that is broken on purpose is reported.
#
# Everything is read from COM1. The kernel prints one line per self-test
# check and a verdict, `[SELFTEST] RESULT PASS ok=11 fail=0 skip=0`, and with
# console=serial on its command line (QEMU's -fw_cfg) it also prints what
# OMG Terminal shows, as `[TERM] ...`.
#
# Skipped where qemu-system-x86_64 is not installed, unless
# OMG_OS_REQUIRE_QEMU=1 (which CI sets), when that is a failure.
# OMG_OS_BOOT_TIMEOUT is how long to wait for one boot, in seconds. KVM is
# not used, so that every machine runs the same emulated CPU.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

OSB_W="$TMPDIR_TEST/os-boot"
OSB_QEMU="${QEMU:-qemu-system-x86_64}"
OSB_TIMEOUT="${OMG_OS_BOOT_TIMEOUT:-60}"
mkdir -p "$OSB_W"

# osb_start <name> <image> [qemu options...]: start a machine. Its serial
# output goes to <name>.log, and fd 9 is its monitor. The image is the first
# disk of the board; with "-" for it, the options say what disks there are.
osb_start() {
    local name="$1" img="$2"
    shift 2
    [ "$img" = "-" ] || set -- -drive "format=raw,file=$img" "$@"
    OSB_LOG="$OSB_W/$name.log"
    rm -f "$OSB_LOG" "$OSB_W/$name.mon"
    : > "$OSB_LOG"
    mkfifo "$OSB_W/$name.mon"
    "$OSB_QEMU" -m 128M -display none -vga std \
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
            '/') key=slash ;;
            '(') key=shift-9 ;;
            ')') key=shift-0 ;;
            '+') key=shift-equal ;;
            '*') key=shift-8 ;;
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
    return 0
}

osb_result() {
    grep '^\[SELFTEST\] RESULT' "$1" | tail -n 1 | tr -d '\r'
}

# What to show when a boot goes wrong.
osb_tail() {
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

section "OMG-OS: boot in QEMU, self-test, shell, reboot, shutdown"
trap '' PIPE

rm -rf "$OSB_W/kernel"
cp -r tools/os/kernel "$OSB_W/kernel"
osb_build=$("$OMG_NATIVE" --build tools/os/build_os.omg "$OSB_W/build_os" 2>&1 \
    && "$OSB_W/build_os" "$OSB_W/omgos" 2>&1)
assert_contains "the disk image builds" "OMG-OS Image Build Complete" "$osb_build"

osb_audio=(-audiodev none,id=snd0 -device sb16,audiodev=snd0)

cp "$OSB_W/omgos.img" "$OSB_W/main.img"
osb_start main "$OSB_W/main.img" "${osb_audio[@]}" \
    -fw_cfg "name=opt/omgos/cmdline,string=console=serial selftest=full"

if osb_wait '^\[OMG-OS\] Desktop ready'; then
    pass "boots from the BIOS to the desktop"
else
    fail "boots from the BIOS to the desktop" "$(osb_tail "$OSB_LOG")"
fi

osb_verdict=$(osb_result "$OSB_LOG")
case "$osb_verdict" in
    *"RESULT PASS "*" fail=0 skip=0") pass "kernel self-test: ${osb_verdict#*RESULT }" ;;
    *) fail "kernel self-test passes with nothing skipped" \
        "$osb_verdict $(grep '^\[SELFTEST\] \(FAIL\|skip\)' "$OSB_LOG" | tr -d '\r')" ;;
esac

osb_monitor "screendump $OSB_W/main.ppm"

osb_type "eval emit 6*7"
osb_wait '^\[TERM\] 42$'
assert_eq "a command typed on the keyboard runs in the shell" "0" "$?"

osb_type "write keep.txt still here"
osb_wait '^\[TERM\] Saved' && osb_type "cat keep.txt" && osb_wait '^\[TERM\] still here$'
assert_eq "the shell writes a file and reads it back" "0" "$?"

# bounce.omg is longer than 4 KiB, which is all the editor used to hold: it
# saved the rest away. Add one character, save, and go back to the terminal.
osb_type "edit bounce.omg"
osb_wait '^\[TERM\] omg@bare:/$ edit bounce.omg$'
for osb_k in x ctrl-s ctrl-tab ctrl-tab; do
    osb_monitor "sendkey $osb_k 20"
    sleep 0.2
done
osb_type "ls"
osb_wait '^\[TERM\]   bounce.omg  *4316 B$'
assert_eq "the editor saves the whole of a file" "0" "$?"

osb_type "reboot"
osb_wait '^\[OMG-OS\] Desktop ready' 2
assert_eq "reboot starts the machine again" "0" "$?"

osb_type "cat keep.txt"
osb_wait '^\[TERM\] still here$' 2
assert_eq "the file is still there after the reboot" "0" "$?"

osb_type "shutdown"
for ((osb_i = 0; osb_i < OSB_TIMEOUT * 10; osb_i++)); do
    kill -0 "$OSB_PID" 2>/dev/null || break
    sleep 0.1
done
if kill -0 "$OSB_PID" 2>/dev/null; then
    fail "shutdown powers the machine off" "$(osb_tail "$OSB_LOG")"
    osb_stop
else
    exec 9>&-
    wait "$OSB_PID"
    assert_eq "shutdown powers the machine off" "0" "$?"
fi

# A triple fault restarts the machine without a word on COM1, so the count of
# boots is what shows one.
assert_eq "it started twice, and never by accident" "2" \
    "$(grep -c '^\[OMG-OS\] Booting' "$OSB_LOG")"
assert_eq "only the self-test's own tasks were stopped, six in each boot" "12 0" \
    "$(grep -c '^\[FAULT\] .* in task selftest-bad ' "$OSB_LOG") $(grep '^\[FAULT\] .* in task ' "$OSB_LOG" | grep -vc 'in task selftest-bad ')"
assert_eq "the kernel did not panic" "" "$(grep '^\[PANIC\]' "$OSB_LOG")"

# The screen dump is a binary PPM. A blank or garbled screen has few colours;
# the wallpaper alone is a gradient with hundreds. A panic draws a big box in
# one dark red (PANIC_RED in fault.omg).
cat > "$OSB_W/screen.omg" <<'EOS'
;;;omg
proc main() {
    alloc h := file_open(args[1], "rb")
    alloc b := file_read(h, file_size(args[1]))
    file_close(h)
    alloc head := bytes_to_string(b[:15])
    if head != "P6\n1024 768\n255" {
        emit "bad header"
        return none
    }
    alloc seen := {}
    alloc red := 0
    alloc i := 16
    loop i + 2 < length(b) {
        alloc rgb := (b[i] << 16) | (b[i + 1] << 8) | b[i + 2]
        seen[rgb] := true
        if rgb == 0x5A1020 {
            red += 1
        }
        i += 3 * 7
    }
    if red > 5000 {
        emit "panic box"
        return none
    }
    if length(dict_keys(seen)) >= 100 {
        emit "drawn"
    } else {
        emit f"only {length(dict_keys(seen))} colours"
    }
    return none
}
main()
EOS
osb_screen() {
    "$OMG_NATIVE" "$OSB_W/screen.omg" "$1" 2>&1 | tr -d '\r'
}
assert_eq "the desktop is drawn at 1024x768" "drawn" "$(osb_screen "$OSB_W/main.ppm")"

# === Other machines =========================================================
section "OMG-OS: boot on other machines"

# osb_try <name> <what> <image> [qemu options...]: boot, wait for the desktop,
# and leave the verdict in <name>.res. Runs in the background, a few at once.
osb_try() {
    local name="$1" what="$2" img="$3"
    shift 3
    osb_start "$name" "$img" -snapshot "$@"
    osb_wait '^\[OMG-OS\] Desktop ready'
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

osb_img="$OSB_W/omgos.img"
(osb_try mem32 "32 MiB of memory" "$osb_img" -m 32M "${osb_audio[@]}") &
(osb_try mem5g "5 GiB of memory" "$osb_img" -m 5G "${osb_audio[@]}") &
wait
(osb_try cpumax "a CPU with every feature QEMU has" "$osb_img" -cpu max "${osb_audio[@]}") &
(osb_try nodisk "a Q35 board, no sound card, a disk the kernel has no driver for" - -M q35 \
    -drive "if=virtio,format=raw,file=$osb_img") &
wait
for osb_m in mem32 mem5g cpumax nodisk; do
    osb_check "$osb_m"
done
assert_contains "without a disk it says so" "OMGFS mounted (0 files, disk_ok=0)" "$(cat "$OSB_W/nodisk.log")"

# Four writes a second, so that each takes longer than a driver would wait that
# counts turns instead of looking at the clock.
osb_start slow "$osb_img" -snapshot -fw_cfg "name=opt/omgos/cmdline,string=console=serial"
osb_monitor "block_set_io_throttle ide0-hd0 0 0 0 0 0 4"
osb_wait '^\[OMG-OS\] Desktop ready'
osb_type "write slow.txt patience"
osb_wait '^\[TERM\] Saved' && osb_type "cat slow.txt" && osb_wait '^\[TERM\] patience$'
assert_eq "a disk that takes its time is waited for" "0" "$?"
osb_stop

# === SATA ===================================================================
section "OMG-OS: SATA disks (AHCI)"

osb_full=(-fw_cfg "name=opt/omgos/cmdline,string=console=serial selftest=full")

cp "$osb_img" "$OSB_W/sata.img"
osb_start sata "$OSB_W/sata.img" -M q35 "${osb_audio[@]}" "${osb_full[@]}"
osb_wait '^\[OMG-OS\] Desktop ready'
osb_verdict=$(osb_result "$OSB_LOG")
case "$osb_verdict" in
    *"RESULT PASS "*" fail=0 skip=0") pass "Q35 board, self-test with nothing skipped: ${osb_verdict#*RESULT }" ;;
    *) fail "Q35 board, self-test with nothing skipped" "$osb_verdict $(osb_tail "$OSB_LOG")" ;;
esac
assert_contains "the kernel names the disk" \
    "Disk 0: SATA port 0, QEMU HARDDISK, 16 MiB, has the files" "$(cat "$OSB_LOG")"
osb_type "lsdisk"
osb_wait '^\[TERM\] SATA port 0, QEMU HARDDISK, 16 MiB, has the files$'
assert_eq "and lsdisk shows it" "0" "$?"
osb_type "write sata.txt on a sata disk"
osb_wait '^\[TERM\] Saved' && osb_type "reboot" && osb_wait '^\[OMG-OS\] Desktop ready' 2
assert_eq "a file is saved and the machine starts again" "0" "$?"
osb_type "cat sata.txt"
osb_wait '^\[TERM\] on a sata disk$'
assert_eq "the file is still there after the reboot" "0" "$?"
osb_stop
assert_eq "no command failed" "" "$(grep 'WARN: SATA' "$OSB_LOG")"

# The disk with the files is found behind others, and those are left alone: the
# empty disk must be as empty afterwards.
head -c 16777216 /dev/zero > "$OSB_W/zero.img"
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
assert_contains "and it is the one that is used" "SATA port 3, QEMU HARDDISK, 16 MiB, has the files" \
    "$(cat "$OSB_W/sata-ports.log")"
osb_check sata-card
assert_contains "and it is the one that is used" "SATA port 2, QEMU HARDDISK, 16 MiB, has the files" \
    "$(cat "$OSB_W/sata-card.log")"
osb_check sata-far
cmp -s "$OSB_W/zero.img" "$OSB_W/empty1.img" && cmp -s "$OSB_W/zero.img" "$OSB_W/empty2.img"
assert_eq "nothing was written to the empty disks" "0" "$?"

# Another version of the system on the first disk: one byte of its kernel differs.
cp "$osb_img" "$OSB_W/other.img"
printf '\000' | dd of="$OSB_W/other.img" bs=1 seek=100000 conv=notrunc 2>/dev/null
cmp -s "$osb_img" "$OSB_W/other.img" && printf '\001' | dd of="$OSB_W/other.img" bs=1 seek=100000 conv=notrunc 2>/dev/null
cp "$OSB_W/other.img" "$OSB_W/other1.img"
osb_try sata-two "two disks with the system on them, started from the second" - -M q35 "${osb_full[@]}" \
    -drive "if=none,id=old,format=raw,snapshot=off,file=$OSB_W/other1.img" -device ide-hd,drive=old,bus=ide.0 \
    -drive "if=none,id=os,format=raw,file=$osb_img" -device ide-hd,drive=os,bus=ide.1,bootindex=0
osb_check sata-two
assert_contains "the one it started from is used" "SATA port 1, QEMU HARDDISK, 16 MiB, has the files" \
    "$(cat "$OSB_W/sata-two.log")"
cmp -s "$OSB_W/other.img" "$OSB_W/other1.img"
assert_eq "and the other one is not written to" "0" "$?"

# A disk that fails, by QEMU's blkdebug: first one read and one write that go
# wrong once (sector 2049 is the directory of OMGFS), then every write, then one
# flush of the cache.
osb_blkdebug() {
    printf 'if=none,id=os,format=raw,rerror=report,werror=report,snapshot=off,file.driver=blkdebug,file.config=%s,file.image.filename=%s' \
        "$OSB_W/$1.cfg" "$OSB_W/$1.img"
}
cp "$osb_img" "$OSB_W/sata-once.img"
cp "$osb_img" "$OSB_W/sata-flush.img"
cp "$osb_img" "$OSB_W/sata-bad.img"
cat > "$OSB_W/sata-flush.cfg" <<'EOS'
[inject-error]
event = "flush_to_disk"
errno = "5"
once = "on"
EOS
cat > "$OSB_W/sata-once.cfg" <<'EOS'
[inject-error]
event = "read_aio"
errno = "5"
once = "on"
sector = "2049"
[inject-error]
event = "write_aio"
errno = "5"
once = "on"
sector = "2049"
EOS
cat > "$OSB_W/sata-bad.cfg" <<'EOS'
[inject-error]
event = "pwritev"
iotype = "write"
errno = "5"
once = "off"
EOS
(osb_try sata-once "a read and a write that fail once are tried again" - -M q35 "${osb_full[@]}" \
    -drive "$(osb_blkdebug sata-once)" -device ide-hd,drive=os,bus=ide.0) &
wait
osb_check sata-once
assert_eq "and both are reported" "2" "$(grep -c 'WARN: SATA port 0: command .* at sector 2049 failed' "$OSB_W/sata-once.log")"

osb_start sata-bad - -M q35 -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
    -drive "$(osb_blkdebug sata-bad)" -device ide-hd,drive=os,bus=ide.0
osb_wait '^\[OMG-OS\] Desktop ready'
osb_type "write lost.txt gone"
osb_wait '^\[TERM\] Error writing'
assert_eq "a disk that refuses to write is not reported as saved" "0" "$?"
osb_stop

osb_start sata-flush - -M q35 -fw_cfg "name=opt/omgos/cmdline,string=console=serial" \
    -drive "$(osb_blkdebug sata-flush)" -device ide-hd,drive=os,bus=ide.0
osb_wait '^\[OMG-OS\] Desktop ready'
osb_type "write once.txt x"
osb_wait '^\[TERM\] Error writing'
assert_eq "nor is a write whose flush fails" "0" "$?"
osb_type "write once.txt x"
osb_wait '^\[TERM\] Saved'
assert_eq "and the next one works again" "0" "$?"
osb_stop

# === Network cards ==========================================================
section "OMG-OS: every network card it has a driver for"

# The full self-test sends 300 frames through the card and back, and checks
# that it interrupts. The run above did so with QEMU's default card.
osb_nic() {
    osb_try "$1" "$2" "$osb_img" "${osb_audio[@]}" -nic "$3" \
        -fw_cfg "name=opt/omgos/cmdline,string=selftest=full"
}
osb_nics="nic82545 nic82544 nic82574 nonic"
(osb_nic nic82545 "Intel 82545EM" user,model=e1000-82545em) &
(osb_nic nic82544 "Intel 82544GC" user,model=e1000-82544gc) &
wait
(osb_nic nic82574 "Intel 82574L" user,model=e1000e) &
(osb_nic nonic "no card at all" none) &
wait
for osb_m in $osb_nics; do
    osb_check "$osb_m"
    case "$osb_m" in
        nonic) osb_want="skip net-loopback" ;;
        *) osb_want="ok   net-loopback" ;;
    esac
    assert_contains "  $osb_want" "[SELFTEST] $osb_want" "$(cat "$OSB_W/$osb_m.log")"
done

# === A fault the kernel cannot survive ======================================
section "OMG-OS: a kernel panic"

osb_start panic "$osb_img" -snapshot -fw_cfg "name=opt/omgos/cmdline,string=fault=panic"
for ((osb_i = 0; osb_i < OSB_TIMEOUT * 10; osb_i++)); do
    grep -q 'the machine has stopped' "$OSB_LOG" && break
    sleep 0.1
done
osb_monitor "screendump $OSB_W/panic.ppm"
sleep 0.5
osb_stop
assert_contains "COM1 says what happened and where" \
    "[PANIC] page fault: write to 0x0 (not mapped) in task kernel/wm (pid 0) at rip 0x" "$(cat "$OSB_LOG")"
assert_eq "and so does the screen" "panic box" "$(osb_screen "$OSB_W/panic.ppm")"

# === The test itself ========================================================
section "OMG-OS: a broken kernel is caught"

# The scheduler never switches tasks away on a timer tick, and ring 0 ignores
# read-only pages.
sed 's/sched_quantum < 2/sched_quantum < 1000000/' \
    tools/os/kernel/mem_sched.omg > "$OSB_W/kernel/mem_sched.omg"
sed 's/cpu_read_cr0() | CR0_WP/cpu_read_cr0()/' \
    tools/os/kernel/vmm.omg > "$OSB_W/kernel/vmm.omg"
osb_build=$("$OSB_W/build_os" "$OSB_W/broken" 2>&1)
osb_start broken "$OSB_W/broken.img" -snapshot \
    -fw_cfg "name=opt/omgos/cmdline,string=selftest=full"
osb_wait '^\[SELFTEST\] RESULT'
osb_stop
assert_contains "without preemption the self-test says so" "FAIL preempt" "$(cat "$OSB_LOG")"
assert_contains "without write protection too" "FAIL fault-write-code" "$(cat "$OSB_LOG")"
assert_contains "and the verdict is FAIL" "RESULT FAIL" "$(osb_result "$OSB_LOG")"

trap - PIPE
fi
