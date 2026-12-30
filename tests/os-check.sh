#!/bin/bash
# fsck on OMG OS, in QEMU: the disk that the machine runs from is checked while others write to
# it, taken from them, and given back. Then the same with a disk that is damaged in several
# ways (os-check/hurt.omg), and another one beside it: both are repaired from inside, and what
# is on them afterwards is looked at from outside.
#
# The repair itself is tested on thousands of small disks in os.sh. Needs qemu-system-x86_64,
# or is skipped, unless OMG_OS_REQUIRE_QEMU=1, when that is a failure.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

OSC_W="$TMPDIR_TEST/os-check"
OSC_QEMU="${QEMU:-qemu-system-x86_64}"
OSC_TIMEOUT="${OMG_OS_BOOT_TIMEOUT:-150}"
mkdir -p "$OSC_W/data"

section "OMG OS: checking and repairing a disk"

if ! command -v "$OSC_QEMU" > /dev/null || [ -n "$OMG_WINDOWS" ]; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "$OSC_QEMU is installed" "OMG_OS_REQUIRE_QEMU is set and there is no $OSC_QEMU"
    else
        echo "  (skipped: that needs $OSC_QEMU on Linux)"
    fi
    return 0
fi

cp -r std "$OSC_W/data/std"
head -c 3000000 /dev/urandom > "$OSC_W/data/photo"
echo "as it was" > "$OSC_W/data/small"
mkdir "$OSC_W/data/many"
for ((i = 0; i < 400; i++)); do echo "this is file $i" > "$OSC_W/data/many/$i"; done
build_for_test tests/os-check/hurt.omg "$OSC_W/hurt" > /dev/null 2>&1
osc_built=$("$OMG_NATIVE" tools/os/build_system.omg --omg "$OMG_NATIVE" --list tests/os-check/system.toml --size 96 \
    --add tests/os-check/inside.sh=check/inside.sh --add tests/os-check/check.toml=etc/services/check.toml \
    --add "$OSC_W/data=data" "$OSC_W/whole" 2>&1)
[ -e "$OSC_W/whole.img" ] || { fail "the disk with the system is built" "$(tail -n 20 <<< "$osc_built")"; return 0; }
cp "$OSC_W/whole.img" "$OSC_W/hurt.img"
cp "$OSC_W/whole.img" "$OSC_W/bits.img"
cp "$OSC_W/whole.img" "$OSC_W/newest.img"
for name in whole hurt bits newest; do
    echo "$name" > "$OSC_W/which"
    "$OMG_NATIVE" tools/os/image.omg put "$OSC_W/$name.img" "$OSC_W/which" check/which
done
cp "$OSC_W/hurt.img" "$OSC_W/other.img"
osc_look() { "$OMG_NATIVE" tools/os/image.omg check "$OSC_W/$1.img" 2>&1 | tail -n 1; }

# osc_start <name> [options...]: a machine that runs from that disk
osc_start() {
    local name=$1
    shift
    OSC_LOG="$OSC_W/$name.log"
    : > "$OSC_LOG"
    "$OSC_QEMU" -M q35 -m 256M -smp 2 -display none -nic none -drive "format=raw,file=$OSC_W/$name.img" "$@" \
        -serial "file:$OSC_LOG" > "$OSC_W/$name.qemu" 2>&1 &
    OSC_PID=$!
}

# osc_said <what>: wait until the script inside says how that went, and print it
osc_said() {
    local quiet=0 size=0 now
    while [ "$quiet" -lt $((OSC_TIMEOUT * 10)) ]; do
        if whole_lines "$OSC_LOG" | grep -q "test: $1: .*"; then
            sed -n "s/.*test: $1: *//p" "$OSC_LOG" | head -n 1 | tr -d '\r'
            return 0
        fi
        kill -0 "$OSC_PID" 2> /dev/null || break
        sleep 0.1
        now=$(wc -c < "$OSC_LOG")
        if [ "$now" = "$size" ]; then quiet=$((quiet + 1)); else quiet=0; size=$now; fi
    done
    echo "nothing was said: $(tail -n 5 "$OSC_LOG" | tr -d '\r')"
    return 1
}
osc_is() { assert_eq "$3" "$2" "$(osc_said "$1")"; }
osc_has() { assert_contains "$3" "$2" "$(osc_said "$1")"; }

osc_end() {
    wait "$OSC_PID"
    assert_contains "the machine switches itself off" "all services have stopped" "$(tail -n 5 "$OSC_LOG")"
    osc_no_fault
}
osc_no_fault() {
    assert_eq "no fault was the kernel's" "" "$(grep '^\[FAULT\]\|^\[PANIC\]\|BUG:' "$OSC_LOG")"
}

osc_start whole
osc_is "which" "sda1  90 MiB  OMG OS, which this computer is running from| (0)" "it knows which disks it can check"
osc_is "nothing to tell" "(0)" "and the desktop has nothing to tell of the disk"
osc_has "whole" "which this computer is running from|Everything is whole: " "the disk of the running system is checked while others write to it"
osc_has "whole" "(0)" "and nothing is wrong"
osc_has "quick" "What is in the files was not read.| (0)" "names and lists only"
osc_has "whole again" "Everything is whole: " "once more"
osc_has "two" "fsck: somebody is checking this disk already| (8)" "one at a time"
osc_has "in use" "it is in use| (1)" "a disk with files that are open for writing is not taken away"
osc_is "by force" "(0)" "but by force it is"
osc_is "nobody writes" "1" "then a program cannot write to its file any more"
osc_has "touch" "(1)" "nor make a new one"
osc_is "it is there" "one" "what was written before is there"
osc_is "again" "(0)" "it is given back"
osc_is "touch again" "(0)" "and there are new files again"
osc_is "it goes on" "one three" "the program goes on with the file that it had open"
osc_has "nothing there" "(1)" "a directory with nothing mounted cannot be taken"
osc_has "whole at the end" "Everything is whole: " "after all that nothing is wrong"
osc_end
assert_contains "nor from outside" " 0 problems" "$(osc_look whole)"

osc_lost=$("$OSC_W/hurt" "$OSC_W/hurt.img" mark tree contents)
"$OSC_W/hurt" "$OSC_W/other.img" older tree contents bits > /dev/null
"$OSC_W/hurt" "$OSC_W/bits.img" bits
"$OSC_W/hurt" "$OSC_W/newest.img" mark newest
osc_start hurt -drive "format=raw,file=$OSC_W/other.img"
osc_is "the kernel says" "1" "the kernel says at the start how a disk that was damaged is checked"
osc_is "tell the desktop" "sda1 check /| (0)" "and says so to the desktop as well"
osc_has "another disk" "|    /data/photo  (4 KiB of 2,930)|" "another disk is checked"
osc_has "another disk" "These names lead to nothing any more. A repair removes them:|    /data/many/" "with the names of files that are lost"
osc_has "another disk, at the end" "To repair the rest: admin fsck --mend sdb1| (4)" "and it says how to repair it"
osc_has "mend another disk" "Repaired: " "it is repaired"
osc_has "another disk is whole" "Nothing on the disk says what was in the damaged parts." "and only the contents are damaged then"
osc_is "mount it" "(0)" "it can be used"
osc_is "read it" "as it was| (0)" "and files are as before"
osc_is "tell of both" "sda1 check /|sdb1 check /mnt| (0)" "the desktop hears of both disks"
osc_has "while it is mounted" "(4)" "it can be checked while it is in use"
osc_has "hurt" "    /data/photo  (4 KiB of 2,930)|" "the damaged file is found on the disk with the system"
osc_has "hurt" "What the disk knew about these had to be taken from older places on it." "and what is known about $osc_lost is found in an older place"
osc_has "no" "fsck: nothing was changed" "it asks before it repairs anything"
osc_has "in the log" "fsck repaired this disk" "the computer starts again after that, and has a log of it"
osc_has "after that" "/data/photo  (4 KiB of 2,930)|Nothing on the disk says" "only the contents are damaged then"
osc_has "read what is damaged" "cat: /data/photo: " "whoever reads them gets an error"
osc_is "still something to tell" "sda1 check /| (0)" "until then the desktop hears of it"
osc_has "without it" "Everything is whole: " "without that file everything is whole"
osc_has "without it, at the end" "The system does not say any more that this disk should be checked." "and the disk does not say any more that it should be checked"
osc_is "nothing to tell any more" "(0)" "and the desktop hears nothing more"
osc_has "and again" "directories.| (0)" "nor the next time"
osc_end
assert_contains "from outside nothing is wrong with it" " 0 problems" "$(osc_look hurt)"
assert_eq "nor with the other one, but for contents that are lost" "/data/photo is damaged in its block" \
    "$("$OMG_NATIVE" tools/os/image.omg check "$OSC_W/other.img" 2>&1 | grep -v 'problems$\|^OMG OS has met\|^/data/many/' | sort -u | sed 's/ [0-9]*$//')"

osc_start bits
osc_has "nothing can be written" "(1)" "when nobody knows which blocks are free, nothing can be written"
osc_has "touch" "(0)" "it is repaired all the same, and starts again"
osc_has "now it is whole" "Everything is whole: " "and is whole"
osc_end
assert_contains "from outside as well" " 0 problems" "$(osc_look bits)"

osc_start newest
osc_is "nothing can be written" "touch: cannot touch '/data/new': Read-only file system| (1)" "when only an older state is whole, nothing is written"
osc_is "tell the desktop" "sda1 refuses /| (0)" "and the desktop hears of that"
wait "$OSC_PID"
osc_no_fault
