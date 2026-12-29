#!/bin/bash
# USB sticks in the desktop of OMG OS, in QEMU.
#
# A machine with the whole system has two sticks in it. One is encrypted: the desktop
# offers to open it, Ada types its password, and its files are there. She makes a backup of
# her own on it, in the window for that. The other one is
# empty: she erases it, wants a password for it, writes something and ejects it. A third one
# has files of Windows, which are there by themselves, for her alone. So has a disk of the
# computer, which the file manager shows after her password. Then she logs out, and the first
# one is closed, although a program still uses it, and so are the others. What is on the
# sticks after that is judged by cryptsetup, fsck.fat, mtools, fsck.exfat and sleuthkit.
#
# When the same machine starts again it has a stick and a disk of Windows that can be changed.
# Ada allows that in the file manager, for each of them, writes something and ejects the stick.
# She logs out, and what she wrote to the disk is on it. In the end the machine is switched off
# right after something else was written. tests/foreign/ntfs_check.omg judges both.
#
# What is refused, and what happens when something goes wrong, is tested in sticks.sh. Needs
# qemu-system-x86_64, or is skipped, unless OMG_OS_REQUIRE_QEMU=1, when that is a failure.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/os/exfat.sh"
require_native_toolchain

cd "$REPO_ROOT"

OSK_W="$TMPDIR_TEST/os-sticks"
OSK_QEMU="${QEMU:-qemu-system-x86_64}"
# A password is made into a key with up to a million rounds of SHA-256. That takes half a
# minute here, and minutes on a slow computer with other machines beside this one.
OSK_TIMEOUT="${OMG_OS_BOOT_TIMEOUT:-600}"
OSK_KEY=363770-230505-096371-652674-567006-579150-291038-408111
mkdir -p "$OSK_W"
PATH="$PATH:/usr/sbin:/sbin"

section "OMG OS: USB sticks in the desktop"

osk_all=yes
for tool in "$OSK_QEMU" cryptsetup fsck.fat mtype fsck.exfat icat python3; do
    if command -v "$tool" > /dev/null && [ -z "$OMG_WINDOWS" ]; then continue; fi
    osk_all=no
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "$tool is installed" "OMG_OS_REQUIRE_QEMU is set and there is no $tool"
    else
        echo "  (skipped: that needs $tool on Linux)"
    fi
done
[ "$osk_all" = yes ] || return 0
trap '' PIPE

build_for_test tests/sticks/sticks_test.omg "$OSK_W/sticks_test" > /dev/null 2>&1
"$OMG_NATIVE" --build tests/os-system/as.omg "$OSK_W/as" > /dev/null
osk_said=$("$OMG_NATIVE" tools/os/build_system.omg --omg "$OMG_NATIVE" --add "$OSK_W/as=check/as" \
    --add tests/os-system/inside.sh=check/inside.sh --add tests/os-system/check.toml=etc/services/check.toml \
    --add tests/os-system/desktop.toml=etc/services/desktop.toml \
    --add tests/sticks/inside.sh=check/sticks.sh --add tests/sticks/writing.sh=check/writing.sh --add tests/sticks/inside.toml=etc/services/sticks.toml "$OSK_W/os" 2>&1)
assert_eq "the disk with the system is built" "0" "$?"
[ -e "$OSK_W/os.img" ] || { echo "$osk_said" | tail -n 20; return 0; }
"$OMG_NATIVE" --build tools/os/image.omg "$OSK_W/image" > /dev/null
"$OSK_W/sticks_test" make "$OSK_W" locked
truncate -s 64M "$OSK_W/empty.img"
gzip -dc tests/foreign/disks/ntfs.img.gz > "$OSK_W/windows.img"
cp "$OSK_W/windows.img" "$OSK_W/windows.was"
# Windows has encrypted the disk of the computer, and one more stick.
"$OMG_NATIVE" --build tests/foreign/lock.omg "$OSK_W/lock" > /dev/null
for osk_p in asleep exfat; do gzip -dc "tests/foreign/disks/$osk_p.img.gz" > "$OSK_W/$osk_p.img"; done
"$OSK_W/lock" "$OSK_W/asleep.img" "$OSK_W/inside.img" 32773 512 "recovery=$OSK_KEY" password=engine &
"$OSK_W/lock" "$OSK_W/exfat.img" "$OSK_W/togo.img" 32772 512 togo password=secret
wait $!
cp "$OSK_W/inside.img" "$OSK_W/inside.was"
cp "$OSK_W/togo.img" "$OSK_W/togo.was"
mkfifo "$OSK_W/monitor"

OSK_LOG="$OSK_W/os-sticks.log"
: > "$OSK_LOG"

# osk_stick <image> <port>, osk_disk <image>: what the machine has
osk_stick() { OSK_HAS+=(-drive "if=none,id=stick$2,format=raw,file=$OSK_W/$1.img" -device "usb-storage,bus=usb.0,port=$2,drive=stick$2,removable=on"); }
osk_disk() { OSK_HAS+=(-drive "if=none,id=disk,format=raw,file=$OSK_W/$1.img" -device virtio-blk-pci,drive=disk); }
osk_start() {
    "$OSK_QEMU" -M q35 -m 512M -smp 2 -display none -vga std -drive "format=raw,file=$OSK_W/os.img" -device qemu-xhci,id=usb "${OSK_HAS[@]}" \
        -serial "file:$OSK_LOG" -monitor stdio < "$OSK_W/monitor" > "$OSK_W/qemu.out" 2>&1 &
    OSK_PID=$!
    exec 9> "$OSK_W/monitor"
}

osk_quit() {
    kill -0 "$OSK_PID" 2> /dev/null && echo quit 2> /dev/null >&9
    exec 9>&-
    wait "$OSK_PID" 2> /dev/null
    kernel_mistakes "$OSK_LOG"
}

# osk_keys <key...>: press keys, by QEMU's names for them
osk_keys() {
    local key
    for key in "$@"; do
        echo "sendkey $key 20" 2> /dev/null >&9
        sleep 0.2
    done
}

# osk_plug <image> <name> <port>: put a stick in
osk_plug() {
    echo "drive_add 0 if=none,id=$2,format=raw,file=$OSK_W/$1.img" 2> /dev/null >&9
    echo "device_add usb-storage,bus=usb.0,port=$3,drive=$2,removable=on" 2> /dev/null >&9
}

# osk_check <word> <what>: wait until the scripts inside say it
osk_check() {
    local i
    for ((i = 0; i < OSK_TIMEOUT * 10; i++)); do
        if grep -q "test: $1" "$OSK_LOG"; then
            pass "$2"
            return 0
        fi
        kill -0 "$OSK_PID" 2> /dev/null || break
        sleep 0.1
    done
    fail "$2" "$(tail -n 80 "$OSK_LOG" | tr -d '\r')"
    return 1
}

# Every step needs the one before it.
osk_steps() {
    osk_check login "a machine starts with three sticks in it" || return
    osk_keys a d a tab tab e n g i n e tab e n g i n e ret
    osk_check desktop "Ada is its first user" || return
    osk_check "sticks: a message" "the desktop offers to open the encrypted stick" || return
    osk_check "sticks: files of Windows, hello for Ada and nobody else" "one from Windows shows its files, to her alone" || return
    osk_keys meta_l-m shift-tab spc
    osk_check "sticks: a question" "it asks for the password" || return
    osk_keys w r o n g ret
    osk_check "sticks: refused" "a wrong one is refused" || return
    osk_keys o p e n spc s e s a m e ret
    osk_check "sticks: its files" "the right one shows its files, and they are Ada's" || return
    osk_keys shift-tab shift-tab end ret
    osk_check "sticks: a question about the disk" "the disk of a Windows in the computer needs her password" || return
    osk_keys e n g i n e ret
    osk_check "sticks: a question of Windows" "and what opens it, because Windows has encrypted it" || return
    osk_keys tab spc shift-tab
    osk_keys $(sed 's/-/ minus /g; s/[0-9]/& /g' <<< "$OSK_KEY") ret
    osk_check "sticks: files of the disk, for Ada and nobody else" "and then shows its files to her, and that Windows is only asleep" || return
    osk_keys ret
    sleep 1
    osk_plug togo five 4
    osk_check "sticks: another message" "a stick that Windows has encrypted is plugged in" || return
    osk_keys meta_l-m shift-tab spc
    osk_check "sticks: another question" "which wants to be opened, too" || return
    osk_keys s e c r e t ret
    osk_check "sticks: files of the other one, for Ada and nobody else" "its files are for her alone, too" || return
    osk_keys meta_l
    osk_check "sticks: the launcher" "she opens the launcher" || return
    osk_keys b a c k u p s ret
    osk_check "sticks: the window for backups" "and the window for backups" || return
    osk_keys tab spc
    osk_check "sticks: a backup" "which keeps her files on the encrypted stick" || return
    osk_keys ret
    osk_check "sticks: by itself" "and will do so by itself" || return
    osk_keys meta_l
    sleep 2
    osk_keys u s b spc s t i c k s ret
    osk_check "sticks: all sticks" "and the window for sticks" || return
    osk_keys end up up
    osk_check "sticks: chosen" "she takes the empty one" || return
    osk_keys tab tab spc
    osk_check "sticks: erase" "it asks before it erases one" || return
    osk_keys ctrl-a s e c r e t tab down tab spc tab e n g i n e e n g i n e tab e n g i n e e n g i n e tab tab spc
    osk_check "sticks: ready" "a new encrypted stick, with exFAT" || return
    osk_check "sticks: written, and 2 versions" "takes files, and a backup that the desktop makes by itself" || return
    osk_keys ret
    sleep 1
    osk_keys tab tab tab tab spc
    osk_check "sticks: ejected, and 4 with 1 left" "she ejects it" || return
    osk_check "sticks: in use" "a program has a file of the other one open" || return
    osk_check "sticks: another password" "which gets another password all the same" || return
    osk_keys ret
    sleep 1
    osk_keys meta_l
    sleep 1
    osk_keys shift-tab spc down down ret
    osk_check "sticks: closed, and 0 left" "she logs out, and all are closed all the same" || return
}
OSK_HAS=()
osk_stick locked 1
osk_stick empty 2
osk_stick windows 3
osk_disk inside
osk_start
osk_steps
osk_quit

# osk_open <image> <password>: what is in its partition comes to $OSK_W/plain
osk_open() {
    # Partition 1 begins at 1 MiB.
    dd if="$OSK_W/$1" of="$OSK_W/part" bs=1M skip=1 count=20 2> /dev/null
    assert_eq "$1: cryptsetup knows its password" "0" \
        "$(printf '%s' "$2" | cryptsetup open --test-passphrase --key-file - "$OSK_W/part" 2>&1; echo "${PIPESTATUS[1]}")"
    "$OSK_W/sticks_test" plain "$OSK_W/$1" "$2" "$OSK_W/plain"
}
cmp "$OSK_W/windows.img" "$OSK_W/windows.was" > /dev/null
assert_eq "windows.img: not a byte was written to it" "0" "$?"
cmp "$OSK_W/inside.img" "$OSK_W/inside.was" > /dev/null
assert_eq "nor to the disk in the computer" "0" "$?"
cmp "$OSK_W/togo.img" "$OSK_W/togo.was" > /dev/null
assert_eq "nor to the other stick" "0" "$?"
osk_open locked.img "close sesame"
assert_eq "locked.img: fsck.fat finds nothing wrong" "0" "$(fsck.fat -n "$OSK_W/plain" > /dev/null 2>&1; echo $?)"
assert_eq "locked.img: what Ada wrote is in there" "LOCKED: from Ada" \
    "$(mlabel -s -i "$OSK_W/plain" :: 2>&1 | sed 's/ *Volume label is \([A-Z]*\).*/\1/'): $(mtype -i "$OSK_W/plain" ::ada.txt 2>&1)"
mkdir "$OSK_W/files"
mcopy -s -i "$OSK_W/plain" ::Backups "$OSK_W/files/"
assert_eq "locked.img: so is her backup" "Dear bank" \
    "$(python3 "$OSK_W"/files/Backups/*/recover.py "$OSK_W/back" > /dev/null 2>&1; cat "$OSK_W/back/home/ada/letters/bank.txt" 2>&1)"
osk_open empty.img engineengine
assert_contains "empty.img: fsck.exfat finds nothing wrong" ": clean. " "$(fsck.exfat -n "$OSK_W/plain" 2>&1)"
assert_eq "empty.img: nor is the map of clusters" "" "$(exfat_look_at_map "$OSK_W/plain")"
exfat_take_out "$OSK_W/plain" "$OSK_W/files"
assert_eq "empty.img: what Ada wrote is in there" "secret: a secret" \
    "$(tune.exfat -l "$OSK_W/plain" 2> /dev/null | sed -n 's/^label: //p'): $(cat "$OSK_W/files/ada.txt" 2>&1)"

# --- and now they are changed -------------------------------------------------------------

build_for_test tests/foreign/ntfs_test.omg "$OSK_W/ntfs" > /dev/null 2>&1
gzip -dc tests/foreign/disks/ext4.img.gz > "$OSK_W/changed.img"
"$OSK_W/lock" "$OSK_W/windows.was" "$OSK_W/built-in.img" 32772 512 password=secret
OSK_LOG="$OSK_W/os-sticks-again.log"
: > "$OSK_LOG"
OSK_HAS=()
osk_stick changed 1
osk_disk built-in
osk_start

# osk_judge <image> <name> <text> [password]: nothing is wrong with it, and this file is there
osk_judge() {
    if [ -n "${4:-}" ]; then
        assert_eq "$1.img: nothing is wrong with it" "all is well" "$("$OSK_W/ntfs" check "$OSK_W/$1.img#$4" 2>&1 | head -n 5)"
    elif command -v e2fsck > /dev/null; then
        assert_eq "$1.img: nothing is wrong with it" "0" "$(e2fsck -fn "$OSK_W/$1.img" > "$OSK_W/e2fsck.out" 2>&1; echo $?)"
    fi
    assert_eq "$1.img: what was written is in there" "$3" "$(echo "${4:-}" | "$OSK_W/mount" --input --get "$OSK_W/$1.img" "$2" "$OSK_W/got" 2>&1; cat "$OSK_W/got")"
}
osk_again() {
    osk_check login "the machine starts again, with a stick of Linux and a disk of Windows" || return
    osk_keys e n g i n e ret
    osk_check "writing: a stick to be read" "the stick can only be read at first" || return
    osk_keys meta_l
    osk_check "writing: the launcher" "Ada opens the launcher" || return
    osk_keys f i l e s ret
    osk_check "writing: files" "and the file manager" || return
    osk_keys shift-tab shift-tab end up shift-f10
    osk_check "writing: a menu" "a stick of another system has one more line in its menu" || return
    osk_keys down ret
    osk_check "writing: a question" "it asks first" || return
    osk_keys ret
    osk_check "writing: written, by Ada and nobody else" "then she can write to it" || return
    osk_keys shift-tab shift-tab end up shift-f10
    osk_check "writing: another menu" "there is nothing more to allow" || return
    osk_keys down ret
    osk_check "writing: ejected" "she ejects it" || return
    cp "$OSK_W/changed.img" "$OSK_W/ejected.img"
    osk_keys ret
    sleep 1
    osk_keys end ret
    osk_check "writing: her password" "the disk of the computer needs her password" || return
    osk_keys e n g i n e ret
    osk_check "writing: that of the disk" "and Windows has encrypted it" || return
    osk_keys s e c r e t ret
    osk_check "writing: a disk to be read" "it can only be read, too" || return
    osk_keys shift-tab shift-tab end shift-f10
    osk_check "writing: a menu for the disk" "it has the same line" || return
    osk_keys down ret
    osk_check "writing: a question about the disk" "and the same question" || return
    osk_keys ret
    osk_check "writing: her password again" "and it needs her password once more" || return
    osk_keys e n g i n e ret
    osk_check "writing: and that of the disk" "and that of the disk, which nobody has kept" || return
    osk_keys s e c r e t ret
    osk_check "writing: written to the disk, by Ada and nobody else" "then she can write to it, too" || return
    osk_keys meta_l
    sleep 1
    osk_keys shift-tab spc down down ret
    osk_check "writing: closed" "she logs out, and it is closed" || return
    cp "$OSK_W/built-in.img" "$OSK_W/logged-out.img"
    osk_check "writing: to the end" "something is written right before the machine is switched off" || return
    for ((osk_i = 0; osk_i < 600; osk_i++)); do kill -0 "$OSK_PID" 2> /dev/null || break; sleep 0.1; done
    if kill -0 "$OSK_PID" 2> /dev/null; then fail "it goes off" "$(tail -n 20 "$OSK_LOG" | tr -d '\r')"; else pass "it goes off"; fi
}
osk_again
osk_quit
"$OMG_NATIVE" --build tools/os/foreign/mount.omg "$OSK_W/mount" > /dev/null
osk_judge ejected /ada.txt "from Ada"
osk_judge logged-out "/a/from Ada.txt" "before she left" secret
osk_judge built-in /last.txt "at the last moment" secret
