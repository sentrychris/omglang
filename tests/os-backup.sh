#!/bin/bash
# omg-backup on OMG OS, in QEMU, with two USB sticks: one with FAT32 and one with exFAT.
#
# The one with exFAT is pulled out while a version is written, and is plugged in again. The
# other one has too little room. After that fsck looks at both, and recover.py, which is on
# them, gets the files out with Python on this computer.
#
# Everything else that can go wrong is tested in backup.sh. Needs qemu-system-x86_64, or
# is skipped, unless OMG_OS_REQUIRE_QEMU=1, when that is a failure.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/os/exfat.sh"
require_native_toolchain

cd "$REPO_ROOT"

OSA_W="$TMPDIR_TEST/os-backup"
OSA_QEMU="${QEMU:-qemu-system-x86_64}"
OSA_TIMEOUT="${OMG_OS_BOOT_TIMEOUT:-150}"
mkdir -p "$OSA_W/data"
PATH="$PATH:/usr/sbin:/sbin"

section "OMG OS: a backup on a USB stick"

osa_all=yes
for tool in "$OSA_QEMU" fsck.fat mcopy fsck.exfat icat python3; do
    if command -v "$tool" > /dev/null && [ -z "$OMG_WINDOWS" ]; then continue; fi
    osa_all=no
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "$tool is installed" "OMG_OS_REQUIRE_QEMU is set and there is no $tool"
    else
        echo "  (skipped: that needs $tool on Linux)"
    fi
done
[ "$osa_all" = yes ] || return 0
trap '' PIPE

# Texts that never change: the sizes that omg-backup tells are compared below.
mkdir -p "$OSA_W/data/texts"
for ((i = 1; i <= 24; i++)); do
    seq -f "line %g of text $i: the quick brown fox jumps over the lazy dog" 200 > "$OSA_W/data/texts/$i"
done
head -c 3000000 /dev/urandom > "$OSA_W/data/photo"
osa_files=$(find "$OSA_W/data" -type f | wc -l | tr -d ' ')
head -c 6000000 /dev/urandom > "$OSA_W/more"
build_for_test tests/sticks/sticks_test.omg "$OSA_W/sticks_test" > /dev/null 2>&1
osa_said=$("$OMG_NATIVE" tools/os/build_system.omg --omg "$OMG_NATIVE" --list tests/backup/os/system.toml \
    --add tests/backup/os/inside.sh=check/inside.sh --add tests/backup/os/check.toml=etc/services/check.toml \
    --add "$OSA_W/data=data" --add "$OSA_W/more=check/more" "$OSA_W/os" 2>&1)
assert_eq "the disk with the system is built" "0" "$?"
[ -e "$OSA_W/os.img" ] || { echo "$osa_said" | tail -n 20; return 0; }
for name in small little; do "$OSA_W/sticks_test" make "$OSA_W" $name; done
mkfifo "$OSA_W/monitor"

OSA_LOG="$OSA_W/os-backup.log"
: > "$OSA_LOG"
"$OSA_QEMU" -M q35 -m 512M -smp 2 -display none -no-reboot -drive "format=raw,file=$OSA_W/os.img" -device qemu-xhci,id=usb \
    -blockdev "driver=raw,node-name=small,file.driver=file,file.filename=$OSA_W/small.img" \
    -blockdev "driver=raw,node-name=little,file.driver=file,file.locking=off,file.filename=$OSA_W/little.img" \
    -blockdev "driver=raw,node-name=again,file.driver=file,file.locking=off,file.filename=$OSA_W/little.img" \
    -device usb-storage,bus=usb.0,drive=small -device usb-storage,bus=usb.0,drive=little,id=st1 \
    -serial "file:$OSA_LOG" -monitor stdio < "$OSA_W/monitor" > "$OSA_W/qemu.out" 2>&1 &
OSA_PID=$!
exec 9> "$OSA_W/monitor"

# osa_said <what>: wait until the script inside says how that went, and print it
osa_said() {
    local i
    for ((i = 0; i < OSA_TIMEOUT * 10; i++)); do
        if whole_lines "$OSA_LOG" | grep -q "test: $1"; then
            sed -n "s/.*test: $1:* *//p" "$OSA_LOG" | head -n 1 | tr -d '\r'
            return 0
        fi
        kill -0 "$OSA_PID" 2> /dev/null || break
        sleep 0.1
    done
    echo "nothing was said: $(tail -n 5 "$OSA_LOG" | tr -d '\r')"
    return 1
}
osa_check() { assert_eq "$3" "$2" "$(osa_said "$1")"; }

osa_check "SMALL first" "Version 1: $osa_files files, 3.3 MB. It takes 3.0 MB. (0)" "a version on a stick with FAT32"
osa_check "little first" "Version 1: $osa_files files, 3.3 MB. It takes 3.0 MB. (0)" "and on one with exFAT"
osa_said "pull it out" > /dev/null && echo "device_del st1" >&9
osa_check "pulled out" "omg-backup: the disk with the backup is gone. The versions that are on it are as they were (1)" \
    "the stick is pulled out while a version is written"
osa_said "plug it in" > /dev/null && echo "device_add usb-storage,bus=usb.0,drive=again" >&9
assert_contains "in again: the first version is whole" "and everything can be read. (0)" "$(osa_said "check after that")"
osa_check "versions after that" "1" "and there is no other one"
assert_contains "saved again" "Version 2: $((osa_files + 1)) files, 9.3 MB. It takes 6.0 MB. (0)" "$(osa_said "again")"
osa_check "give back" "$osa_files files are back, 6.3 MB. 1 was there already. (0)" "what was removed comes back"
osa_check "the same" "(0)" "and is the same"
assert_contains "the other stick gets full" "omg-backup: the disk is full. The versions that are there are as they were." "$(osa_said "full")"
assert_contains "its first version is whole" "and everything can be read. (0)" "$(osa_said "check when it is full")"
osa_check "give back when it is full" "1 file is back, 3.0 MB. (0)" "and can be given back"
assert_contains "with less to save there is room" "Version 2: $((osa_files + 1)) files, " "$(osa_said "with room again")"
wait "$OSA_PID"
exec 9>&-
assert_contains "the machine switches itself off" "all services have stopped" "$(tail -n 5 "$OSA_LOG")"
assert_eq "no fault was the kernel's" "" "$(grep '^\[FAULT\]\|^\[PANIC\]\|BUG:' "$OSA_LOG")"

# The partitions begin at 1 MiB.
for name in small little; do
    dd if="$OSA_W/$name.img" of="$OSA_W/$name.part" bs=1M skip=1 2> /dev/null
    mkdir "$OSA_W/$name"
done
assert_eq "fsck.fat finds nothing wrong" "0" "$(fsck.fat -n "$OSA_W/small.part" > "$OSA_W/fsck" 2>&1; echo $?)"
assert_contains "nor does fsck.exfat" ": clean. " "$(fsck.exfat -n "$OSA_W/little.part" 2>&1)"
# It was pulled out in the middle: some clusters may be marked for what never got its name.
assert_eq "no file has clusters that are not marked" "" "$(exfat_look_at_map "$OSA_W/little.part" lost)"
mcopy -s -i "$OSA_W/small.part" ::backup "$OSA_W/small/"
exfat_take_out "$OSA_W/little.part" "$OSA_W/little"
cp "$OSA_W/more" "$OSA_W/data/more"
for name in small little; do
    assert_contains "recover.py gets the files out of the one on $name" "The files are in " "$(python3 "$OSA_W/$name/backup/recover.py" "$OSA_W/$name/out" 2>&1)"
done
assert_eq "all of them, as they were" "" "$(diff -r "$OSA_W/data" "$OSA_W/little/out/data" 2>&1)"
