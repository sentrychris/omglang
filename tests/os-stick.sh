#!/bin/bash
# OMG OS from a USB stick, to try it on a computer (tools/os/stick), in QEMU.
#
# The most important promise first: a system that was started like that never writes to the
# computer. A program with all rights tries every way there is (fixtures/os/guest-writes.omg),
# in two machines with disks on every kind of controller. Afterwards each of their disks has
# to be what it was, byte for byte, and so has a second stick, and of the stick itself all
# that does not belong to its volume. The clock on the board may not have been set either.
#
# Then: the report after a kernel that stopped, a machine whose firmware has left on what it
# can, a damaged file on the stick, and the whole system with its desktop, whose report has
# to be on the stick.
#
# Needs qemu-system-x86_64, OVMF and mtools, or is skipped, unless OMG_OS_REQUIRE_QEMU=1,
# when that is a failure. Takes about two minutes without KVM.
#
#   OMG_STICK_PARTS   some of: tools writes stops handover damaged desktop

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

OST_W="$TMPDIR_TEST/os-stick"
OST_QEMU="${QEMU:-qemu-system-x86_64}"
OST_TIMEOUT="${OMG_OS_BOOT_TIMEOUT:-90}"
mkdir -p "$OST_W"

section "OMG OS from a stick, for a try"

# The firmware with a place of its own for its variables: without one, OVMF writes them into
# a file on the first FAT volume that it finds, and that would be on a disk of the computer.
ost_ovmf=""
ost_vars=""
for ost_f in /usr/share/OVMF/OVMF_CODE_4M.fd /usr/share/OVMF/OVMF_CODE.fd /usr/share/edk2/ovmf/OVMF_CODE.fd /usr/share/edk2/x64/OVMF_CODE.4m.fd; do
    ost_vars="${ost_f/_CODE/_VARS}"
    [ -f "$ost_f" ] && [ -f "$ost_vars" ] && ost_ovmf="$ost_f" && break
done
ost_missing=""
command -v "$OST_QEMU" >/dev/null || ost_missing="$OST_QEMU"
command -v mcopy >/dev/null || ost_missing="$ost_missing mtools"
command -v mkfs.vfat >/dev/null || ost_missing="$ost_missing dosfstools"
command -v unzip >/dev/null || ost_missing="$ost_missing unzip"
command -v sfdisk >/dev/null || ost_missing="$ost_missing fdisk"
[ -n "$ost_ovmf" ] || ost_missing="$ost_missing ovmf"

ost_has() {
    case " ${OMG_STICK_PARTS:-tools writes stops handover damaged desktop} " in *" $1 "*) return 0 ;; esac
    return 1
}

# --- what makes the stick -----------------------------------------------------------------

# omg-report runs on OMG OS, whose programs are those of Linux: other systems have no
# /dev/kmsg to wait for, and do not tell a program to end like that.
if ost_has tools && [ "$(uname -s)" = Linux ]; then
    out=$("$OMG_NATIVE" tests/stick/stick_test.omg "$OST_W" 2>&1 | tr -d '\r')
    if printf '%s\n' "$out" | grep -q '^PASS \[stick\]'; then
        pass "packing, and the report from a computer made of files: $(printf '%s\n' "$out" | sed -n 's/^PASS \[stick\]: \(.*\)$/\1/p')"
    else
        fail "packing, and the report from a computer made of files" "$(printf '%s\n' "$out" | tail -n 20)"
    fi
fi

if [ -n "$ost_missing" ]; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "all that this needs is installed" "OMG_OS_REQUIRE_QEMU is set, and missing:$ost_missing"
    else
        echo "  (the rest is skipped, not installed:$ost_missing)"
    fi
    end_suite
fi

ost_accel=(-accel "tcg,thread=multi")
[ -w /dev/kvm ] && ost_accel=(-accel kvm)

# --- machines -------------------------------------------------------------------------------

# ost_start NAME [arguments]: a machine whose stick is NAME.stick
ost_start() {
    OST_N="$1"
    OST_LOG="$OST_P/$1.log"
    shift
    rm -f "$OST_LOG" "$OST_P/$OST_N.mon"
    : > "$OST_LOG"
    mkfifo "$OST_P/$OST_N.mon"
    cp "$ost_vars" "$OST_P/$OST_N.vars"
    "$OST_QEMU" "${ost_accel[@]}" -m 1024 -smp 2 -cpu max -display none -vga std \
        -serial "file:$OST_LOG" -monitor stdio -nic none \
        -device qemu-xhci,id=usb,p2=8,p3=8 -device usb-kbd,bus=usb.0 -device usb-mouse,bus=usb.0 \
        -drive "if=none,id=stick,format=raw,file=$OST_P/$OST_N.stick" -device usb-storage,bus=usb.0,drive=stick,bootindex=1 \
        -drive "if=pflash,format=raw,unit=0,readonly=on,file=$ost_ovmf" -drive "if=pflash,format=raw,unit=1,file=$OST_P/$OST_N.vars" \
        "$@" < "$OST_P/$OST_N.mon" > "$OST_P/$OST_N.out" 2>&1 &
    OST_PID=$!
    exec 9> "$OST_P/$OST_N.mon"
}
ost_tell() { echo "$1" 2>/dev/null >&9; }

# ost_wait PATTERN [COUNT] [FILE]
ost_wait() {
    local i
    for ((i = 0; i < OST_TIMEOUT * 10; i++)); do
        [ "$(grep -ac -- "$1" "$OST_LOG")" -ge "${2:-1}" ] && return 0
        kill -0 "$OST_PID" 2>/dev/null || return 1
        sleep 0.1
    done
    return 1
}
# The small menu waits for 10 seconds: choose the first.
ost_choose() {
    ost_wait "By itself it does" "$1" || return 1
    ost_tell "sendkey 1"
}
ost_stop() {
    kill -0 "$OST_PID" 2>/dev/null && ost_tell quit
    exec 9>&-
    wait "$OST_PID" 2>/dev/null
    kernel_mistakes "$OST_LOG"
}
ost_tail() { tail -n 25 "$OST_LOG" | tr -d '\r' | cut -c1-200; }
ost_read() { mtype -i "$OST_P/$1.stick@@1M" "::$2" 2>/dev/null | tr -d '\r'; }

ost_omg() { "$OMG_NATIVE" "$@" > "$OST_W/build.log" 2>&1; }
export MTOOLS_SKIP_CHECK=1
trap '' PIPE

# The small system: the kernel, and the program that tries to write everywhere.
if ost_has writes || ost_has stops || ost_has handover || ost_has damaged; then
    if ost_omg --build tests/fixtures/os/guest-writes.omg "$OST_W/init" --target linux-x64 &&
        ost_omg --build --raw tools/usb/raw/talk.omg "$OST_W/omg-usb-talk" --target linux-x64 &&
        ost_omg tools/os/build_os.omg --size 24 --guest "$OST_W/small.efi" --add "$OST_W/init=bin/init" \
            --add "$OST_W/omg-usb-talk=bin/omg-usb-talk" "$OST_W/small" &&
        ost_omg tools/os/stick/build.omg --system "$OST_W/small.img" "$OST_W/small.efi" "$OST_W/small-stick"; then
        pass "a small system for a stick"
    else
        fail "a small system for a stick" "$(tail -n 15 "$OST_W/build.log")"
        end_suite
    fi
fi

# --- it does not write to the computer ----------------------------------------------------------

# ost_disk FILE LABEL: a disk with one FAT volume that has a file
ost_disk() {
    truncate -s 64M "$1"
    printf 'label: %s\nstart=2048, size=122880, type=%s\n' "$3" "$4" | sfdisk -q "$1" || return 1
    truncate -s 60M "$1.part"
    mkfs.vfat -F 16 -n "$2" "$1.part" > /dev/null || return 1
    echo "of the computer" > "$1.txt"
    mcopy -i "$1.part" "$1.txt" ::/OLD.TXT || return 1
    dd if="$1.part" of="$1" bs=1M seek=1 conv=notrunc status=none
    rm "$1.part" "$1.txt"
}

# ost_beside FILE: a stick of another kind. Its volume is a partition for UEFI, and there is a
# second one, which is not ours.
ost_beside() {
    local mib=$(($(stat -c %s "$1") / 1048576 + 1))
    truncate -s "$((mib + 21))M" "$1"
    sfdisk -q --part-type "$1" 1 ef
    printf 'start=%s, size=40960, type=c\n' $((mib * 2048)) | sfdisk -q --append "$1"
    truncate -s 20M "$1.part"
    mkfs.vfat -F 16 -n PRIVATE "$1.part" > /dev/null
    dd if="$1.part" of="$1" bs=1M seek="$mib" conv=notrunc status=none
    rm "$1.part"
    echo "$mib"
}

ost_writes() {
    local n="$1" d name before="$OST_P/$1.before" said beside=""
    shift
    cp "$OST_W/small-stick.img" "$OST_P/$n.stick"
    if [ "$n" = old ]; then
        beside=$(ost_beside "$OST_P/$n.stick")
        dd if="$OST_P/$n.stick" bs=1M skip="$beside" status=none | sha256sum > "$before.beside"
    fi
    # The first disk has a whole OMG OS on it, which must not be taken for the stick's.
    cp "$OST_W/small.img" "$OST_P/$n.one"
    ost_disk "$OST_P/$n.two" DATA gpt EBD0A0A2-B9E5-4433-87C0-68B6B72699C7
    ost_disk "$OST_P/$n.three" MORE dos c
    ost_disk "$OST_P/$n.four" OTHERSTICK dos c
    # A stick of the newer kind (UASP), which has no driver: a program could speak with it.
    head -c 4M "$ost_ovmf" > "$OST_P/$n.five"
    truncate -s 4M "$OST_P/$n.five"
    (cd "$OST_P" && sha256sum "$n.one" "$n.two" "$n.three" "$n.four" "$n.five") > "$before"
    dd if="$OST_P/$n.stick" bs=1M count=1 status=none | sha256sum > "$before.front"
    ost_start "$n" -rtc base=2001-02-03T04:05:06,clock=vm "$@" \
        -drive "if=none,id=two,format=raw,file=$OST_P/$n.two" -device nvme,serial=1,drive=two \
        -drive "if=none,id=three,format=raw,file=$OST_P/$n.three" -device virtio-blk-pci,drive=three \
        -drive "if=none,id=four,format=raw,file=$OST_P/$n.four" -device usb-storage,bus=usb.0,drive=four,removable=on \
        -drive "if=none,id=five,format=raw,file=$OST_P/$n.five" -device usb-uas,bus=usb.0,id=uasp -device scsi-hd,bus=uasp.0,drive=five
    ost_choose 1
    if ost_wait "^guest: done"; then
        pass "$n: a program with all rights has tried to write everywhere"
    else
        fail "$n: a program with all rights has tried to write everywhere" "$(ost_tail)"
    fi
    ost_tell "system_reset"
    ost_wait "By itself it does" 2
    ost_stop
    tr -d '\r' < "$OST_LOG" | sed '/^guest: done/q' | grep -a '^guest: ' > "$OST_P/$n.said"
    said="$OST_P/$n.said"
    assert_eq "$n: only the clock in memory and the stick could be changed" "a file on the stick
the time of day" "$(sed -n 's/^guest: WROTE //p' "$said" | sort)"
    for name in "/dev/sda " "the end of /dev/sda " "/dev/sda1 " "/dev/nvme0n1 " "/dev/nvme0n1p1 " "/dev/vda " "/dev/vda1 " "/dev/sdb " "/dev/sdc " \
        "a file in /media/OTHERSTICK" "/media/OTHERSTICK/OLD.TXT" "USB " "the firmware in /dev/mem" "the clock in" "an IDE disk in" "the configuration of" "register " "port " "a variable of the firmware"; do
        grep -q "^guest: refused $name" "$said" || fail "$n: it has tried '$name'" "$(cat "$said")"
    done
    assert_eq "$n: /sys says which disks can be written to: none but the stick" "1 1 1 1 0" \
        "$(for d in sda nvme0n1 vda "$(ost_other "$said")" "$(ost_ours "$said")"; do sed -n "s/^guest: \/sys says for $d: //p" "$said"; done | tr '\n' ' ' | sed 's/ $//')"
    d=$(cd "$OST_P" && sha256sum -c "$before" 2>&1 | grep -v ': OK$')
    assert_eq "$n: the five other disks are the same, byte for byte" "" "$d"
    assert_eq "$n: so is what lies before the volume on the stick" "$(cat "$before.front")" "$(dd if="$OST_P/$n.stick" bs=1M count=1 status=none | sha256sum)"
    for d in /EFI/BOOT/BOOTX64.EFI /OMGOS/SYSTEM.BIN; do
        assert_eq "$n: and $d there" "$(mtype -i "$OST_W/small-stick.img@@1M" "::$d" | sha256sum)" "$(mtype -i "$OST_P/$n.stick@@1M" "::$d" | sha256sum)"
    done
    if [ -n "$beside" ]; then
        assert_eq "$n: and a second volume on it" "$(cat "$before.beside")" "$(dd if="$OST_P/$n.stick" bs=1M skip="$beside" status=none | sha256sum)"
        assert_contains "$n: which can only be read, as it says" "guest: mounted /dev/$(ost_ours "$said")2 vfat ro" "$(cat "$said")"
    fi
    assert_eq "$n: what somebody has called a stick is not in the log" "" "$(grep -a '^\[OMG-OS\].*\(PRIVATE\|OTHERSTICK\)' "$OST_LOG")"
    assert_eq "$n: what it wrote on the stick is there" "from the guest" "$(ost_read "$n" /REPORT/HELLO.TXT)"
    assert_contains "$n: the clock on the board was not set" "says 2001-02-03 04:" "$(ost_read "$n" /REPORT/002/1-FIRMW.TXT | grep "^The clock of the computer")"
}
ost_ours() { sed -n 's/^guest: mounted \/dev\/\(sd.\)1 vfat rw$/\1/p' "$1"; }
ost_other() { [ "$(ost_ours "$1")" = sdb ] && echo sdc || echo sdb; }

# --- a kernel that stops ------------------------------------------------------------------------

# The first two tries stop. What the kernel said until then stays in memory while the machine
# starts again, and the loader puts it on the stick. It also offers to start with less, and
# after two of them not to start.
ost_stops() {
    local n=stops
    cp "$OST_W/small-stick.img" "$OST_P/$n.stick"
    printf 'fault=panic\r\npanic=4\r\n' > "$OST_P/options.txt"
    mcopy -i "$OST_P/$n.stick@@1M" "$OST_P/options.txt" ::/OMGOS/OPTIONS.TXT
    ost_start "$n" -M q35
    ost_wait "By itself it does" 1
    assert_contains "the first time it starts as usual, after 10 seconds" "By itself it does 1 after 10 seconds" "$(ost_tail)"
    ost_tell "sendkey 1"
    if ost_wait "the computer starts again in 4 seconds" 1; then
        sleep 1
        ost_tell "screendump $OST_P/stops.ppm"
    fi
    if ost_wait "By itself it does" 2; then
        pass "a kernel that stops starts the machine again"
    else
        fail "a kernel that stops starts the machine again" "$(ost_tail)"
    fi
    "$OMG_NATIVE" tests/stick/letters.omg "$OST_P/stops.ppm" > "$OST_P/letters.txt" 2>&1
    assert_contains "what the kernel said was on the screen" "[OMG-OS] Console ready (" "$(cat "$OST_P/letters.txt")"
    assert_contains "to the last line, and the box is not in front of it" "[PANIC]  called from" "$(cat "$OST_P/letters.txt")"
    assert_contains "then it offers to start with less" "By itself it does 2 after 10 seconds" "$(ost_tail)"
    assert_contains "why it stopped is on the stick" "[PANIC]" "$(ost_read "$n" /REPORT/001/LAST-LOG.TXT)"
    assert_contains "with all that came before" "with the options guest=001 fault=panic  panic=4" "$(ost_read "$n" /REPORT/001/LAST-LOG.TXT)"
    ost_tell "sendkey ret"
    ost_wait "By itself it does" 3
    assert_contains "after two such tries it does not start by itself" "By itself it does 3 after 60 seconds" "$(ost_tail)"
    assert_contains "the second had less" "with the options guest=002 cpus=1 disks=off net=off sound=off idle=hlt selftest=none fault=panic" "$(ost_read "$n" /REPORT/002/LAST-LOG.TXT)"
    ost_tell "sendkey 3"
    sleep 2
    ost_stop
    assert_contains "a try that somebody did not want says so" "NOT-RUN" "$(mdir -b -i "$OST_P/$n.stick@@1M" ::/REPORT/003)"
}

# A stick that is full when the log of the last try is to go there: it stays in memory until
# there is room.
ost_full() {
    local n=full free
    cp "$OST_W/small-stick.img" "$OST_P/$n.stick"
    printf 'fault=panic panic=5' > "$OST_P/$n.txt"
    mcopy -i "$OST_P/$n.stick@@1M" "$OST_P/$n.txt" ::/OMGOS/OPTIONS.TXT
    ost_start "$n" -M q35
    ost_choose 1
    ost_wait "the computer starts again in 5 seconds"
    free=$(mdir -i "$OST_P/$n.stick@@1M" ::/ | sed -n 's/ bytes free.*//p' | tr -d ' ')
    truncate -s "${free:-0}" "$OST_P/$n.fill"
    mcopy -i "$OST_P/$n.stick@@1M" "$OST_P/$n.fill" ::/FILL.BIN
    if ost_wait "By itself it does" 2; then
        assert_contains "a log that a full stick does not take is said to be" "log of try 1 is still in memory, but the stick" "$(cat "$OST_LOG")"
    else
        fail "it starts from a full stick" "$(ost_tail)"
    fi
    mdel -i "$OST_P/$n.stick@@1M" ::/FILL.BIN
    ost_tell system_reset
    ost_wait "By itself it does" 3
    ost_stop
    assert_contains "and when there is room it is there" "[PANIC]" "$(ost_read "$n" /REPORT/001/LAST-LOG.TXT)"
}

# A system that works, but whose desktop never comes: it cannot be seen that anything works.
# It needs a part of the forty seconds to come up at all, more of them on a busy computer.
ost_black() {
    local n=black
    cp "$OST_W/small-stick.img" "$OST_P/$n.stick"
    printf 'trial=40 selftest=none test=feeds' > "$OST_P/$n.txt"
    mcopy -i "$OST_P/$n.stick@@1M" "$OST_P/$n.txt" ::/OMGOS/OPTIONS.TXT
    ost_start "$n" -M q35
    ost_choose 1
    if ost_wait "The watchdog starts the machine again" && grep -q "guest: feeds the watchdog" "$OST_LOG"; then
        pass "a system without a desktop starts the computer again, whatever its services say"
    else
        fail "a system without a desktop starts the computer again, whatever its services say" "$(ost_tail)"
    fi
    ost_stop
}

# --- what firmware leaves behind -----------------------------------------------------------------

# With fault=handover the kernel first switches on all that a firmware could have left on
# (kernel/handover.omg). Without what it does about that, no disk would be found.
ost_handover() {
    local n="$1"
    shift
    cp "$OST_W/small-stick.img" "$OST_P/$n.stick"
    printf 'fault=handover' > "$OST_P/$n.txt"
    mcopy -i "$OST_P/$n.stick@@1M" "$OST_P/$n.txt" ::/OMGOS/OPTIONS.TXT
    ost_disk "$OST_P/$n.two" DATA gpt EBD0A0A2-B9E5-4433-87C0-68B6B72699C7
    ost_start "$n" "$@" -drive "if=none,id=two,format=raw,file=$OST_P/$n.two" -device nvme,serial=1,drive=two
    ost_choose 1
    if ost_wait "^guest: done"; then
        assert_contains "$n: the kernel finds nothing wrong with itself" "fail=0" "$(tr -d '\r' < "$OST_LOG" | grep -a "RESULT \|SELFTEST.*FAIL")"
        assert_contains "$n: a movement of the mouse is not taken for its answer" "mouse=1 wheel=1" "$(cat "$OST_LOG")"
        assert_contains "$n: its disk is there" "guest: refused /dev/nvme0n1p1" "$(cat "$OST_LOG")"
        assert_contains "$n: and the stick" "guest: WROTE a file on the stick" "$(cat "$OST_LOG")"
    else
        fail "$n: it starts" "$(ost_tail)"
    fi
    ost_stop
}

# --- a stick that was copied badly ------------------------------------------------------------------

ost_damaged() {
    local n=damaged i
    cp "$OST_W/small-stick.img" "$OST_P/$n.stick"
    mtype -i "$OST_P/$n.stick@@1M" ::/OMGOS/SYSTEM.BIN > "$OST_P/system.bin"
    printf 'x' | dd of="$OST_P/system.bin" bs=1 seek=1000000 conv=notrunc status=none
    mcopy -o -i "$OST_P/$n.stick@@1M" "$OST_P/system.bin" ::/OMGOS/SYSTEM.BIN
    ost_start "$n" -M q35
    ost_choose 1
    if ost_wait "SYSTEM.BIN has changed: copy it to the stick again"; then
        pass "a stick that was copied badly says so"
    else
        fail "a stick that was copied badly says so" "$(ost_tail)"
    fi
    # it is on the screen first, and then on the stick
    for ((i = 0; i < OST_TIMEOUT * 2; i++)); do
        ost_read "$n" /REPORT/001/1-FIRMW.TXT | grep -q "SYSTEM.BIN has changed" && break
        kill -0 "$OST_PID" 2>/dev/null || break
        sleep 0.5
    done
    ost_stop
    assert_contains "also in the report" "SYSTEM.BIN has changed" "$(ost_read "$n" /REPORT/001/1-FIRMW.TXT)"
}

# --- the whole system -----------------------------------------------------------------------------

# As somebody would do it: a stick that Windows has formatted, with what is in the ZIP file.
# The computer has a disk, which has a number of its own that must not get into the report.
ost_desktop() {
    local n=desktop i started=0
    truncate -s 4G "$OST_P/$n.stick"
    printf 'label: dos\nstart=2048, type=c\n' | sfdisk -q "$OST_P/$n.stick"
    mkfs.vfat -F 32 -s 64 -n "MY STICK" --offset 2048 "$OST_P/$n.stick" $((4 * 1024 * 1024 - 1024)) > /dev/null
    mkdir "$OST_P/files"
    unzip -q "$OST_W/whole.zip" -d "$OST_P/files"
    assert_eq "what is in the ZIP file" "EFI/BOOT/BOOTX64.EFI OMGOS/SYSTEM.BIN README.TXT" "$(cd "$OST_P/files" && find . -type f | sort | sed 's/^..//' | tr '\n' ' ' | sed 's/ $//')"
    mcopy -s -i "$OST_P/$n.stick@@1M" "$OST_P/files/"* ::/
    ost_disk "$OST_P/$n.two" "HIS DISK" gpt EBD0A0A2-B9E5-4433-87C0-68B6B72699C7
    sha256sum "$OST_P/$n.two" > "$OST_P/before"
    # Its clock is years slow, so it is set while the login waits for the window server.
    ost_start "$n" -M q35 -m 2048 -rtc base=2022-05-16T02:54:20 -drive "if=none,id=two,format=raw,file=$OST_P/$n.two" -device nvme,serial=NOBODYSBUSINESS,drive=two \
        -device intel-hda -audiodev none,id=quiet -device hda-duplex,audiodev=quiet
    ost_choose 1
    for ((i = 0; i < OST_TIMEOUT * 2; i++)); do
        [ -n "$(ost_read "$n" /REPORT/001/3-WORKS.TXT)" ] && started=1 && break
        kill -0 "$OST_PID" 2>/dev/null || break
        sleep 0.5
    done
    if [ "$started" = 1 ]; then
        pass "the desktop is there, and the report says so"
    else
        fail "the desktop is there, and the report says so" "$(ost_tail)"
    fi
    # The window "First try" is open by itself, and says so in the report. Keys that come
    # before it would leave the rest at the wrong places.
    for ((i = 0; i < OST_TIMEOUT * 2; i++)); do
        [ -n "$(ost_read "$n" /REPORT/001/5-ANSWERS.TXT)" ] && break
        kill -0 "$OST_PID" 2>/dev/null || break
        sleep 0.5
    done
    # Its second page, the first answer, a remark
    sleep 2
    for key in down tab spc tab h i; do
        ost_tell "sendkey $key"
        sleep 0.7
    done
    for ((i = 0; i < 60; i++)); do
        case "$(ost_read "$n" /REPORT/001/5-ANSWERS.TXT)" in *": It works"*hi*) break ;; esac
        kill -0 "$OST_PID" 2>/dev/null || break
        sleep 0.5
    done
    assert_contains "what somebody answers in the window is in the report" ": It works" "$(ost_read "$n" /REPORT/001/5-ANSWERS.TXT)"
    assert_contains "and what they add" "hi" "$(ost_read "$n" /REPORT/001/5-ANSWERS.TXT)"
    ost_tell system_powerdown
    for ((i = 0; i < 300; i++)); do
        kill -0 "$OST_PID" 2>/dev/null || break
        sleep 0.1
    done
    if kill -0 "$OST_PID" 2>/dev/null; then
        fail "the computer goes off with its button" "$(ost_tail)"
    else
        pass "the computer goes off with its button"
    fi
    ost_stop
    mcopy -s -i "$OST_P/$n.stick@@1M" ::/REPORT "$OST_P/report"
    assert_contains "the log is in the report, to its end" "[OMG-OS] The new system works" "$(cat "$OST_P/report/001/2-LOG.TXT")"
    assert_contains "and how it went" "told to end" "$(cat "$OST_P/report/001/6-LIFE.TXT")"
    assert_contains "and the disk that is there" "nvme0n1  QEMU NVMe Ctrl, 64 MiB, sectors of 512, never written to" "$(cat "$OST_P/report/001/4-FOUND.TXT")"
    assert_contains "and the sound card" "HD Audio" "$(cat "$OST_P/report/001/4-FOUND.TXT")"
    assert_eq "and what services said" "yes" "$([ -s "$OST_P/report/001/LOGS/INIT.TXT" ] && echo yes)"
    assert_contains "and that the clock was set" "the clock was before the time at which it was used last" "$(cat "$OST_P/report/001/LOGS/TIMED.TXT")"
    assert_eq "for which the login did not give up" "" "$(grep -a 'does not come up' "$OST_P/report/001/LOGS/DESKTOP.TXT")"
    assert_eq "but not whose computer it is" "" "$(grep -rlia 'NOBODYSBUSINESS\|HIS DISK\|OLD.TXT\|52:54:00:12' "$OST_P/report")"
    assert_eq "the disk of the computer is the same, byte for byte" "" "$(sha256sum -c "$OST_P/before" 2>&1 | grep -v ': OK$')"
    assert_eq "nothing of it needs to be repaired: the stick was put down well" "0" "$(dd if="$OST_P/$n.stick" of="$OST_P/volume" bs=1M skip=1 conv=sparse status=none; fsck.vfat -n "$OST_P/volume" > "$OST_P/fsck.log" 2>&1; echo $?)"
}

# -device with an IOMMU has to come before the devices that are behind it.
ost_part() {
    OST_P="$TMPDIR_TEST"
    case "$1" in
        new) ost_writes new -M q35,pit=off,i8042=off -drive "if=none,id=one,format=raw,file=$OST_P/new.one" -device ide-hd,bus=ide.0,drive=one ;;
        old) ost_writes old -M pc -drive "if=ide,format=raw,file=$OST_P/old.one" ;;
        stops) ost_stops ;;
        full) ost_full ;;
        black) ost_black ;;
        intel) ost_handover intel -M q35,kernel-irqchip=split -device intel-iommu,intremap=on ;;
        amd) ost_handover amd -M q35 -device amd-iommu ;;
        damaged) ost_damaged ;;
        desktop) ost_desktop ;;
    esac
}
ost_parts=()
ost_has writes && ost_parts+=(new old)
ost_has stops && ost_parts+=(stops full black)
ost_has handover && ost_parts+=(intel amd)
ost_has damaged && ost_parts+=(damaged)
if ost_has desktop; then
    if ost_omg tools/os/stick/build.omg "$OST_W/whole"; then
        pass "all of OMG OS for a stick, as a ZIP file and as an image"
        ost_parts=(desktop ${ost_parts[@]+"${ost_parts[@]}"})
    else
        fail "all of OMG OS for a stick, as a ZIP file and as an image" "$(tail -n 15 "$OST_W/build.log")"
    fi
fi
[ "${#ost_parts[@]}" = 0 ] || side_by_side ost_part "${ost_parts[@]}"

trap - PIPE
