#!/bin/bash
# tests/usb.sh: files of cameras and phones on USB (tools/usb).
#
# The devices do not exist: tests/usb/stand_in.omg is a camera or a phone and the program
# that speaks with it in one, and can be odd in many ways, or fail at random. That the same
# works through the kernel is tested in tests/os-boot.sh (part phones). Needs Linux and
# machine code.

set -u
source "$(dirname "$0")/lib.sh" 2>/dev/null || source "tests/lib.sh"
require_native_toolchain

section "USB: files of cameras and phones, pictures of webcams"

if [ "$(omg_default_target)" != "linux-x64" ]; then
    echo "  (skipped: that needs Linux on x86-64)"
    return 0 2>/dev/null || exit 0
fi

WORK="$TMPDIR_TEST/usb"
mkdir -p "$WORK"
assert_eq "a phone removes its own picture even after another file arrives" "ok" \
    "$("$OMG_NATIVE" tests/usb/lively.omg 2>&1)"
for prog in files_test stand_in; do
    "$OMG_NATIVE" --build "tests/usb/$prog.omg" "$WORK/$prog" >/dev/null 2>&1 || fail "$prog.omg builds"
done
"$OMG_NATIVE" --build --raw tools/usb/raw/talk.omg "$WORK/omg-usb-talk" >/dev/null 2>&1 || fail "talk.omg builds"
# one record: 0 bytes, number 0, and what went wrong
assert_eq "what is no USB device, or is not there" "0 0 -19 rc 1 0 0 -2 rc 1" \
    "$(for path in /dev/null /dev/bus/usb/none; do "$WORK/omg-usb-talk" $path </dev/null | od -An -td4; echo "rc ${PIPESTATUS[0]}"; done | xargs)"

# usb_try <file> <arguments of files_test>...
usb_try() {
    local out="$WORK/$1.txt"
    shift
    timeout 60 "$WORK/files_test" "$@" none "$WORK/stand_in" > "$out" 2>&1
    echo "rc $?" >> "$out"
}
usb_all_done() {
    while [ "$(jobs -rp | wc -l)" -ge "$1" ]; do wait_for_one; done
}
usb_said() { grep 'WRONG\|rror\|^rc [1-9]' "$WORK/$1.txt" | head -5; }

usb_kinds=(camera camera:apart:stalls camera:endless camera:slow camera:mute camera:lively
    phone phone:apart:slow phone:endless:half phone:stalls phone:mute phone:old phone:old:plain
    phone:garbled phone:locked phone:lively)
for kind in "${usb_kinds[@]}"; do
    usb_try "$kind" "$kind" &
    usb_all_done 4
done
wait
for kind in "${usb_kinds[@]}"; do assert_eq "every question to a $kind" "" "$(usb_said "$kind")"; done

# How talk.omg puts the pictures of a webcam together: the same lines, with the kernel, a
# camera and a program that is sometimes slow all made up by films.omg around them. A part of
# more than 4 MiB comes in several transfers; in "parts" that is so from 4 KiB on.
usb_films() {
    sed -e '/^proc ioctl(/d' -e '/^proc main(/,/^}/d' "${@:2}" \
        -e 's/__syscall(SYS_WRITE, 1, s.out, s.left, 0, 0, 0)/written(1, s.out, s.left)/' tools/usb/raw/talk.omg > "$WORK/$1.omg"
    cat tests/usb/films.omg >> "$WORK/$1.omg"
    "$OMG_NATIVE" --build --raw "$WORK/$1.omg" "$WORK/$1" >/dev/null 2>&1 || fail "films.omg builds ($1)"
}
usb_films films
usb_films parts -e 's/^\(alloc PAYLOAD_MOST *:= \)1 << 22$/\14096/' -e 's/^\(alloc PAYLOAD_PART *:= \)1 << 20$/\12048/'
for seed in 1 100000; do
    for what in films parts; do timeout 100 "$WORK/$what" 400 "$seed" > "$WORK/$what-$seed.txt" 2>&1 & done
done
wait
assert_eq "pictures of webcams arrive whole or not at all (800 films)" "faults 0 faults 0" "$(tail -q -n 1 "$WORK"/films-*.txt | xargs)"
assert_eq "also when their parts are longer than a transfer" "2 faults 0 faults 0" \
    "$(grep -c '^alloc PAYLOAD_\(MOST *:= 4096\|PART *:= 2048\)$' "$WORK/parts.omg") $(tail -q -n 1 "$WORK"/parts-*.txt | xargs)"

section "USB: devices that misbehave"

usb_odd=(sulks vague modest swaps hasty proud twins clings tired vast large ahead)
for what in "${usb_odd[@]}"; do
    usb_try "odd-$what" odd "$what" &
    usb_all_done 6
done
wait
for what in "${usb_odd[@]}"; do assert_eq "one that is \"$what\"" "" "$(usb_said "odd-$what")"; done

section "USB: three programs at once that do things at random"

for seed in $(seq 1 8); do
    for kind in phone phone:plain:apart phone:lively:half "phone:rough=$seed" "phone:garbled:stalls:rough=$seed" "phone:rough=$seed:gone=$((seed * 60))" "phone:anew=$((seed * 70))" "phone:plain:clings:rough=$seed" phone:proud; do
        usb_try "$kind-$seed" random "$seed" 150 "$kind" &
        usb_all_done 4
    done
done
wait
for kind in phone phone:plain:apart phone:lively:half phone:proud; do
    assert_eq "a $kind has what was written to it (8 runs)" "" "$(for seed in $(seq 1 8); do usb_said "$kind-$seed"; done)"
done
assert_eq "also when transfers fail (24 runs)" "" \
    "$(for seed in $(seq 1 8); do for kind in phone phone:garbled:stalls phone:plain:clings; do usb_said "$kind:rough=$seed-$seed"; done; done)"
assert_eq "one that is pulled out is an error for everybody (8 runs)" "" \
    "$(for seed in $(seq 1 8); do usb_said "phone:rough=$seed:gone=$((seed * 60))-$seed"; done)"
assert_eq "and so is one that starts again: the numbers of its files are others then (8 runs)" "it has forgotten that we are there" \
    "$(for seed in $(seq 1 8); do usb_said "phone:anew=$((seed * 70))-$seed"; grep forgotten "$WORK/phone:anew=$((seed * 70))-$seed.txt"; done | sort -u)"
