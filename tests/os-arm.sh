#!/bin/bash
# OMG OS's kernel on 64-bit ARM (tools/os/kernel/arm), started in QEMU's machine
# `virt` with a Cortex-A53, the processor of the handheld RG35XXSP.
#
#   1. The files of tools/os/kernel and those of tools/os/kernel/arm are joined and
#      written as C. This needs nothing but omg, and finds most of what a change of
#      the shared files breaks here.
#   2. The numbers of the system calls are those that Linux's headers have.
#   3. Machines with one, two and four cores each run the programs of tests/os-arm and
#      many of those that tests/os-boot.sh runs on x86-64: what they print has to be
#      what they print on this Linux, which is one for x86-64.
#      What programs say that look at the registers of ARM (a debugger, filters for
#      system calls, core files) is compared with what Linux for ARM said.
#   4. The kernel stops, and says why, when its first program ends or is not there.
#   5. A keyboard and a stick on USB (tests/os-arm/usb.c), with the drivers that x86-64
#      has: the stick is written to, pulled out while a file is open, and plugged in again.
#
# What only the handheld has (its screen, sound, buttons, cards, power chip and the
# switch at its USB-C socket) needs the model of it in tools/rg35xxsp/card/qemu, which is not part of QEMU.
#
# 2 needs aarch64-linux-gnu-gcc, the others also clang, ld.lld, llvm-objcopy and
# qemu-system-aarch64, and 5 mtools. What needs something that is not installed is skipped, unless
# OMG_OS_REQUIRE_QEMU=1 (which CI sets), when that is a failure.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

OSA_W="$TMPDIR_TEST/os-arm"
OSA_CC=aarch64-linux-gnu-gcc
mkdir -p "$OSA_W/c" "$OSA_W/arm" "$OSA_W/linux"

section "OMG OS on 64-bit ARM: one kernel from both"

if [ "$(uname -sm)" != "Linux x86_64" ]; then
    echo "  (skipped: the programs are compared with Linux on x86-64)"
    end_suite
fi
if ! osa_out=$(OMG="$OMG_NATIVE" tools/os/kernel/arm/build.sh "$OSA_W/kernel" c 2>&1); then
    fail "the kernel is joined and written as C" "$osa_out"
    end_suite
fi
pass "the kernel is joined and written as C"

# osa_needs <program>...: whether all of them are here. What is missing ends the suite.
osa_needs() {
    local p missing=
    for p in "$@"; do command -v "$p" > /dev/null || missing="$missing $p"; done
    [ -n "$missing" ] || return 0
    if [ "${OMG_OS_REQUIRE_QEMU:-}" = 1 ]; then
        fail "all that this suite needs is installed" "not found:$missing"
    else
        echo "  (the rest skipped: not found:$missing)"
    fi
    return 1
}

osa_needs cc "$OSA_CC" || end_suite

# The names and numbers that the headers of a compiler have. Some are defined as
# another name, which the second run of the preprocessor resolves.
osa_numbers() {
    { echo '#include <sys/syscall.h>'
      "$1" -E -dM -include sys/syscall.h -x c /dev/null | sed -n 's/^#define __NR_\([a-z0-9_]*\) .*/call "\1" __NR_\1/p'
    } | "$1" -E -P -x c - | sed -n 's/^call "\(.*\)" \([0-9]*\)$/\1 \2/p' | sort
}
osa_numbers cc > "$OSA_W/x86-64"
osa_numbers "$OSA_CC" > "$OSA_W/arm64"

# calls_put(first, "three hexadecimal digits for each"). fff: there is none.
osa_table=$(sed -n 's/^ *calls_put(\([0-9]*\), "\([0-9a-f]*\)")$/\1 \2/p' tools/os/kernel/arm/calls.omg |
    while read -r osa_n osa_digits; do
        while [ -n "$osa_digits" ]; do
            echo "$osa_n $((16#${osa_digits:0:3}))"
            osa_digits=${osa_digits:3} osa_n=$((osa_n + 1))
        done
    done | grep -v ' 4095$' | sort -n)
osa_want=$(join "$OSA_W/arm64" "$OSA_W/x86-64" | awk '$2 < 295 { print $2, $3 }' | sort -n)
assert_eq "system calls have the numbers of Linux's headers" "$osa_want" "$osa_table"

osa_needs clang ld.lld llvm-objcopy qemu-system-aarch64 || end_suite

# === The Machines ===========================================================

# These say the same on Linux and on OMG OS. The others of tests/fixtures/os have
# machine code for x86-64 in them, or ask for what is not here.
OSA_ALIKE=(uareas uasync ucopy ucores ucpu uepoll ufds ufifo ulimits ulinks ulocal ulocks umap unames unotify urest userve uused ufull useals usplice umore utty ulend uattrs uatimes uhandles upath uopen2 ulandlock)

# These look at what is different on ARM: the registers of programs. What they print was
# recorded on Linux 7.3.5 for ARM in the same machine of QEMU (NAME.expected).
OSA_RECORDED=(trace filters cores)

{
    echo '#define ARM_CALLS \'
    { join "$OSA_W/x86-64" "$OSA_W/arm64"; join -v1 "$OSA_W/x86-64" "$OSA_W/arm64" | sed 's/$/ -1/'; } |
        awk '{ printf "    [%s] = %s, \\\n", $2, $3 }'
    echo
} > "$OSA_W/c/numbers.h"

# A raw program of tests/fixtures/os, for Linux here and for ARM. raw_rt.h knows 17
# system calls of ARM; calls.h, which takes the place of that, all of them.
osa_raw() {
    local p=$1 c="$OSA_W/c/$1"
    { cat tests/fixtures/os/rawlib.omg; tail -n +2 "tests/fixtures/os/$p.omg"; } > "$c.omg"
    "$OMG_NATIVE" --build --raw "$c.omg" "$OSA_W/linux/$p" &&
        "$OMG_NATIVE" --emit-c --raw "$c.omg" "$c.all.c" &&
        awk '/^HELPER W i__syscall\(/ && !n++ { print "#include \"calls.h\""; cut = 1 }
             !cut { print } /^}/ { cut = 0 }' "$c.all.c" > "$c.c" &&
        grep -q '^#include "calls.h"' "$c.c" &&
        "$OSA_CC" -O2 -fno-tree-loop-distribute-patterns -mno-outline-atomics -ffreestanding -fno-builtin \
            -fno-strict-aliasing -fno-stack-protector -nostdlib -static -w -Itests/os-arm \
            -include "$OSA_W/c/numbers.h" -o "$OSA_W/arm/$p" "$c.c" -lgcc
}

osa_build() {
    case $1 in
        kernel) OMG="$OMG_NATIVE" tools/os/kernel/arm/build.sh "$OSA_W/kernel" ;;
        first) "$OSA_CC" -Wall -O2 -static -o "$OSA_W/arm/first" tests/os-arm/first.c -lm -lpthread ;;
        run) "$OSA_CC" -Wall -O2 -static -o "$OSA_W/run" tests/os-arm/run.c ;;
        trace | filters | cores | usb) "$OSA_CC" -Wall -O2 -static -o "$OSA_W/arm/$1" "tests/os-arm/$1.c" -lpthread ;;
        *) osa_raw "$1" ;;
    esac > "$OSA_W/c/$1.build" 2>&1 || echo "$1: $(grep -v '^built' "$OSA_W/c/$1.build" | head -n 5)" >> "$OSA_W/failed"
}

: > "$OSA_W/failed"
osa_n=0
for osa_p in kernel first run usb "${OSA_RECORDED[@]}" "${OSA_ALIKE[@]}"; do
    osa_build "$osa_p" &
    osa_n=$((osa_n + 1))
    [ $((osa_n % $(test_jobs))) -ne 0 ] || wait
done
wait
if [ -s "$OSA_W/failed" ]; then
    fail "the kernel and its programs are built" "$(cat "$OSA_W/failed")"
    end_suite
fi
pass "the kernel and its programs are built"

: > "$OSA_W/empty"
osa_files=("bin/init=$OSA_W/run" "tmp/.keep=$OSA_W/empty")
for osa_p in first "${OSA_RECORDED[@]}" "${OSA_ALIKE[@]}"; do osa_files+=("t/$osa_p=$OSA_W/arm/$osa_p"); done
osa_image() { "$OMG_NATIVE" tools/os/kernel/arm/root.omg "$OSA_W/$1.img" 32 "${@:2}"; }

# osa_boot <name> <image> <the last line it has to print> [qemu options...]. It may take
# long, but it must not be silent for a minute.
osa_boot() {
    local name=$1 image=$2 last=$3 log="$OSA_W/$1.log" quiet=0 size=0 now pid
    shift 3
    : > "$log"
    qemu-system-aarch64 -M virt -cpu cortex-a53 -m 512 -display none -no-reboot -serial "file:$log" \
        -kernel "$OSA_W/kernel/Image" -initrd "$OSA_W/$image.img" -append console=serial "$@" \
        < "${OSA_MONITOR:-/dev/null}" > "$OSA_W/$name.qemu" 2>&1 &
    pid=$!
    while [ $quiet -lt 240 ] && kill -0 $pid 2> /dev/null && ! grep -q "$last" "$log"; do
        sleep 0.25
        now=$(wc -c < "$log")
        if [ "$now" = "$size" ]; then quiet=$((quiet + 1)); else quiet=0 size=$now; fi
    done
    kill $pid 2> /dev/null
    wait $pid 2> /dev/null
    return 0
}

# What a program printed there, without what the kernel says when it stops one.
osa_shown() {
    tr -d '\r' < "$OSA_W/$1.log" | sed -n 's/^\[TERM\] //p' | sed -n "/^=== $2\$/,/^=== $2 ended/p" |
        sed "/^=== $2\$/d; /^Stopped: /d; s/^=== $2 ended with 0\$/ended/"
}

osa_image programs "${osa_files[@]}"
osa_image ends "bin/init=$OSA_W/arm/first" "tmp/.keep=$OSA_W/empty"
osa_image none "tmp/.keep=$OSA_W/empty"
osa_image usb "bin/init=$OSA_W/arm/usb" "tmp/.keep=$OSA_W/empty"

# A machine with controllers for USB, and somebody who plugs in what the program asks for.
osa_usb() {
    local log="$OSA_W/usb.log" stick="$OSA_W/stick.img" asked=0 now key what
    truncate -s 64M "$stick"
    LC_ALL=C awk 'BEGIN { for (k = 0; k < 3000000; k += 1) printf "%c", (k * 7 + int(k / 251)) % 256 }' > "$OSA_W/big.bin"
    MTOOLS_SKIP_CHECK=1 mformat -i "$stick" -F -v STICK :: && mcopy -i "$stick" "$OSA_W/big.bin" ::
    mkfifo "$OSA_W/monitor"
    : > "$log"
    (OSA_MONITOR="$OSA_W/monitor" osa_boot usb usb '^\[TERM\] === all done' -smp 2 -nic none \
        -device usb-ehci,id=ehci -device pci-ohci,id=ohci -device usb-kbd,bus=ohci.0 -monitor stdio) &
    exec 8> "$OSA_W/monitor"
    while kill -0 $! 2> /dev/null; do
        sleep 0.25
        now=$(grep -c '^\[TERM\] ready: ' "$log")
        [ "$now" -gt $asked ] || continue
        asked=$((asked + 1))
        what=$(sed -n 's/^\[TERM\] ready: \([a-z]*\).*/\1/p' "$log" | sed -n "${asked}p")
        case $what in
            keys)
                for ((now = 0; now < 80; now++)); do grep -q 'USB Keyboard .*, keyboard' "$log" && break; sleep 0.25; done
                sleep 0.5
                for key in z up shift-a; do echo "sendkey $key 50" >&8; sleep 0.4; done ;;
            plug)
                echo "drive_add 0 if=none,id=disk$asked,file=$stick,format=raw" >&8
                echo "device_add usb-storage,id=stick,bus=ehci.0,drive=disk$asked" >&8 ;;
            pull) echo "device_del stick" >&8 ;;
        esac
    done
    exec 8>&-
    wait
}

# In a session of its own: uasync sends signals to its whole group.
# What root alone can do was done on Linux before.
osa_here() {
    if [[ " ulend uattrs uatimes uhandles upath uopen2 ulandlock " == *" $1 "* ]]; then
        { cat "tests/fixtures/os/$1.expected" && echo "ended"; } > "$OSA_W/linux/$1.out"
        return
    fi
    mkdir -p "$OSA_W/linux/in/$1"
    cd "$OSA_W/linux/in/$1" || return
    timeout 30 setsid -w "$OSA_W/linux/$1" > "$OSA_W/linux/$1.out" 2>&1
    osa_n=$?
    if [ $osa_n -eq 0 ]; then echo "ended"; else echo "ended with $osa_n"; fi >> "$OSA_W/linux/$1.out"
}
for osa_p in "${OSA_ALIKE[@]}"; do (osa_here "$osa_p"); done

(osa_boot one programs '^\[TERM\] === all done') &
(osa_boot two programs '^\[TERM\] === all done' -smp 2) &
wait
(osa_boot four programs '^\[TERM\] === all done' -smp 4) &
(osa_boot ends ends '^\[PANIC\]') &
(osa_boot none none '^\[PANIC\]') &
wait
if command -v mformat > /dev/null; then osa_usb 2> "$OSA_W/usb.said"; fi

for osa_m in one:1 two:2 four:4; do
    osa_n=${osa_m#*:} osa_m=${osa_m%:*}
    section "OMG OS on 64-bit ARM: programs, cores: $osa_n"
    assert_contains "it starts with all cores" "[OMG-OS] Processor cores: $osa_n of $osa_n" "$(cat "$OSA_W/$osa_m.log")"
    osa_out=$(osa_shown "$osa_m" first)
    assert_eq "a C program finds all as on Linux" "" "$(grep -v '^ok ' <<< "$osa_out" | grep -v '^the end$\|^ended$')"
    assert_contains "and gets to its end" "the end" "$osa_out"
    for osa_p in "${OSA_ALIKE[@]}"; do
        assert_eq "$osa_p prints the same as on Linux" "$(cat "$OSA_W/linux/$osa_p.out")" "$(osa_shown "$osa_m" "$osa_p")"
    done
    for osa_p in "${OSA_RECORDED[@]}"; do
        assert_eq "$osa_p prints the same as on Linux for ARM" "$(cat "tests/os-arm/$osa_p.expected")" "$(osa_shown "$osa_m" "$osa_p")"
    done
    assert_eq "no fault was the kernel's" "" "$(grep '^\[PANIC\]\|^\[FAULT\]\|^BUG' "$OSA_W/$osa_m.log")"
done

section "OMG OS on 64-bit ARM: when it cannot go on"
assert_contains "it says so when its first program has ended" "/bin/init has ended" "$(grep '^\[PANIC\]' "$OSA_W/ends.log")"
assert_contains "and when there is none" "there is no /bin/init" "$(grep '^\[PANIC\]' "$OSA_W/none.log")"

section "OMG OS on 64-bit ARM: USB"
if ! command -v mformat > /dev/null && [ "${OMG_OS_REQUIRE_QEMU:-}" != 1 ]; then
    echo "  (skipped: mtools is not installed)"
    end_suite
fi
osa_out=$(tr -d '\r' < "$OSA_W/usb.log" | sed -n 's/^\[TERM\] //p' | grep -v '^ready: ')
assert_eq "a keyboard types" "key 44 down,key 44 up,key 103 down,key 103 up,key 42 down,key 30 down" "$(grep '^key ' <<< "$osa_out" | paste -sd,)"
assert_eq "a stick is read, written, pulled out and plugged in again" "no stick at first: 1
the stick is there: 1
read: 3000000
written: 1
read again: 2000000
open: 1
the stick is gone: 1
reading on fails: 1
the stick is back: 1
what was written is there: 2000000
=== all done" "$(grep -v '^key ' <<< "$osa_out")"
MTOOLS_SKIP_CHECK=1 mcopy -n -i "$OSA_W/stick.img" ::new.bin "$OSA_W/new.bin" 2> /dev/null
assert_eq "and another computer finds on it what was written" "$(head -c 2000000 "$OSA_W/big.bin" | cksum)" "$(cksum < "$OSA_W/new.bin")"
