#!/bin/bash
# tests/camera.sh: webcams on USB (tools/camera).
#
# The cameras do not exist: tests/camera/stand_in.omg is one, and the program that speaks
# with it (tools/usb/raw/talk.omg) in one. tests/fixtures/os/usb_webcam.omg says what the
# moods are. That the same works through the kernel is tested in tests/os-boot.sh (part
# webcam). Needs Linux and machine code.

set -u
source "$(dirname "$0")/lib.sh" 2>/dev/null || source "tests/lib.sh"
require_native_toolchain

section "Webcams (tools/camera)"

if [ "$(omg_default_target)" != "linux-x64" ]; then
    echo "  (skipped: that needs Linux on x86-64)"
    return 0 2>/dev/null || exit 0
fi

cd "$REPO_ROOT"
WORK="$TMPDIR_TEST/camera"
mkdir -p "$WORK"
for prog in camera_test stand_in; do
    build_for_test "tests/camera/$prog.omg" "$WORK/$prog" > "$WORK/$prog.build" 2>&1 || fail "$prog.omg builds" "$(tail -n 20 "$WORK/$prog.build")" &
done
wait

# cam_try <kind>
cam_try() { timeout 60 "$WORK/camera_test" "$WORK/stand_in" "$1" > "$WORK/$1.txt" 2>&1; }

cam_kinds=(webcam webcam:jpeg webcam:plain webcam:bulk webcam:old webcam:new webcam:strict webcam:narrow
    webcam:infrared webcam:infrared:jpeg webcam:bulk:new:jpeg)
cam_odd=(webcam:stays webcam:noend webcam:jpeg:noend webcam:bumpy webcam:jpeg:bumpy webcam:halts=12 webcam:bulk:halts=12 webcam:full=2)
cam_ends=(webcam:full=5 webcam:busy webcam:silent webcam:dies=3 webcam:gone=3 webcam:gone=14)
for kind in "${cam_kinds[@]}" "${cam_odd[@]}" "${cam_ends[@]}"; do
    while [ "$(jobs -rp | wc -l)" -ge 6 ]; do wait -n; done
    cam_try "$kind" &
done
wait
for kind in "${cam_kinds[@]}"; do
    assert_eq "$kind: its sizes, its pictures, what can be set" "$kind: ok" "$(cat "$WORK/$kind.txt")"
done

section "Webcams that misbehave"

for kind in "${cam_odd[@]}"; do
    assert_eq "$kind: pictures all the same" "$kind: ok" "$(cat "$WORK/$kind.txt")"
done
cam_said() { sed '$d' "$WORK/$1.txt" | sort -u; tail -n 1 "$WORK/$1.txt"; }
for kind in "${cam_ends[@]}"; do cam_said "$kind"; done > "$WORK/ends.txt"
[ -z "${CAMERA_KEEP:-}" ] || cp "$WORK/ends.txt" tests/camera/ends.expected
assert_eq "what is said when there is no room, or it is taken away" "$(cat tests/camera/ends.expected)" "$(cat "$WORK/ends.txt")"

section "What a webcam says and sends, by itself"

for seed in 1 2; do "$WORK/camera_test" --damaged $seed 5000 > "$WORK/damaged-$seed.txt" 2>&1 & done
wait
assert_eq "10,000 descriptors and pictures with something wrong in them" "0 faults, many cameras could be used" \
    "$(cat "$WORK"/damaged-?.txt | sort -u)"
assert_eq "the pixels of each kind of picture" \
    "yuy2 65990d14 uyvy 4008b33 nv12 9c1610e7 i420 8260fb28 yv12 4deb07d5 grey 2cd0b5be" \
    "$("$WORK/camera_test" --pixels | xargs)"
