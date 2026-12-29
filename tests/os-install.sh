#!/bin/bash
# Installing OMG OS from its desktop, in QEMU.
#
# A machine starts from a disk with the whole system and has an empty one beside it. Ada
# is its first user. She opens the launcher, starts the installer, says her password,
# chooses the empty disk, gives the new computer a name and a place, and types that the
# disk may be erased. Then a machine with that disk alone starts, and asks who uses it.
# Before that she does it once more, for the free space of a disk with another system.
#
# What is refused, and what happens when something goes wrong, is tested in os.sh,
# os-boot.sh and installer.sh. Needs qemu-system-x86_64, or is skipped, unless
# OMG_OS_REQUIRE_QEMU=1, when that is a failure.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

OSI_W="$TMPDIR_TEST/os-install"
OSI_QEMU="${QEMU:-qemu-system-x86_64}"
OSI_TIMEOUT="${OMG_OS_BOOT_TIMEOUT:-180}"
mkdir -p "$OSI_W"

section "OMG OS: installed from the desktop"

if ! command -v "$OSI_QEMU" > /dev/null || [ -n "$OMG_WINDOWS" ]; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "qemu-system-x86_64 is installed" "OMG_OS_REQUIRE_QEMU is set and there is no $OSI_QEMU"
    else
        echo "  (skipped: that needs qemu-system-x86_64 on Linux)"
    fi
    end_suite
fi
trap '' PIPE

# These say how far it got. They are not part of the system, so the new disk gets them
# by hand.
OSI_TELL=(tests/os-system/inside.sh=check/inside.sh tests/os-system/check.toml=etc/services/check.toml
    tests/os-system/desktop.toml=etc/services/desktop.toml
    tests/installer/inside.sh=check/installing.sh tests/installer/inside.toml=etc/services/installing.toml)

"$OMG_NATIVE" --build tools/os/image.omg "$OSI_W/image" > /dev/null
osi_said=$("$OMG_NATIVE" tools/os/build_system.omg --omg "$OMG_NATIVE" $(printf -- '--add %s ' "${OSI_TELL[@]}") "$OSI_W/os" 2>&1)
assert_eq "the disk with the system is built" "0" "$?"
[ -e "$OSI_W/os.img" ] || { echo "$osi_said" | tail -n 20; end_suite; }
truncate -s 2G "$OSI_W/new.img"
mkfifo "$OSI_W/monitor"

# A disk with a stand-in for another system, before and behind its free space. OMG OS
# goes there only on a computer that has started from UEFI.
# The free space has to be more than twice as large as the system, or the installer offers
# to erase the disk only.
osi_ovmf="${OMG_OS_OVMF:-}"
for osi_f in /usr/share/ovmf/OVMF.fd /usr/share/qemu/OVMF.fd \
    /usr/share/edk2/ovmf/OVMF.fd /usr/share/edk2/x64/OVMF.fd; do
    [ -z "$osi_ovmf" ] && [ -f "$osi_f" ] && osi_ovmf="$osi_f"
done
if [ -n "$osi_ovmf" ] && command -v sfdisk > /dev/null; then
    truncate -s 2400M "$OSI_W/shared.img"
    printf '%s\n' 'label: gpt' 'start=2048,size=16384,type=U' 'start=4894720,size=16384,type=L' |
        sfdisk -q "$OSI_W/shared.img"
    for osi_at in 2048 4894720; do
        head -c $((16384 * 512)) /dev/urandom | dd of="$OSI_W/shared.img" bs=512 seek=$osi_at conv=notrunc status=none
    done
    cp --sparse=always "$OSI_W/shared.img" "$OSI_W/before.img"
else
    echo "  (nothing is installed beside another system: that needs OVMF.fd and sfdisk)"
    osi_ovmf=""
fi

# osi_start <name> <disk...>: a machine with these disks, with UEFI if OSI_BIOS says so
osi_start() {
    local disk disks=(${OSI_BIOS:+-bios "$OSI_BIOS"})
    OSI_LOG="$OSI_W/$1.log"
    shift
    for disk in "$@"; do disks+=(-drive "format=raw,file=$OSI_W/$disk"); done
    : > "$OSI_LOG"
    # No network: these machines would ask the time of servers in the world.
    "$OSI_QEMU" -M q35 -m 256M -display none -vga std -nic none "${disks[@]}" \
        -serial "file:$OSI_LOG" -monitor stdio < "$OSI_W/monitor" > "$OSI_W/qemu.out" 2>&1 &
    OSI_PID=$!
    exec 9> "$OSI_W/monitor"
}

osi_quit() {
    kill -0 "$OSI_PID" 2> /dev/null && echo quit 2> /dev/null >&9
    exec 9>&-
    wait "$OSI_PID" 2> /dev/null
    kernel_mistakes "$OSI_LOG"
}

# osi_keys <key...>: press keys, by QEMU's names for them
osi_keys() {
    local key
    for key in "$@"; do
        echo "sendkey $key 20" 2> /dev/null >&9
        sleep 0.2
    done
}

# osi_check <word> <what>: wait until the scripts inside say it. They say how far they are,
# so what counts is how long they have said nothing: a slow disk makes the installer slow,
# which is no fault. If it does not come, the rest is pointless.
osi_check() {
    local i=0 said=0 now
    while ((i < OSI_TIMEOUT * 10)); do
        if grep -q "test: $1" "$OSI_LOG"; then
            pass "$2"
            return 0
        fi
        kill -0 "$OSI_PID" 2> /dev/null || break
        now=$(grep -c "test: " "$OSI_LOG")
        [ "$now" = "$said" ] || i=0
        said=$now
        i=$((i + 1))
        sleep 0.1
    done
    fail "$2" "$(tail -n 80 "$OSI_LOG" | tr -d '\r')"
    osi_quit
    end_suite
}

OSI_BIOS="$osi_ovmf" osi_start install os.img new.img ${osi_ovmf:+shared.img}
osi_check login "a machine starts with an empty disk beside its own"
osi_keys a d a tab tab e n g i n e tab e n g i n e ret
osi_check desktop "Ada is its first user"
osi_keys meta_l i n s
osi_check launcher "she opens the launcher"
osi_keys t a l l ret
osi_check "installer: the password" "the installer wants her password"
osi_keys e n g i n e ret
osi_check "installer: the disks" "and shows the disks"
osi_keys down down ret
osi_check "installer: the computer" "she chooses the empty one"
osi_keys ctrl-a a t t i c tab b e r l i n ret tab ret
osi_check "installer: encryption" "gives the computer a name and a place"
osi_keys tab tab spc
osi_check "installer: the last question" "wants no password for the disk"
osi_keys e r a s e spc s d b tab tab spc
# 200 MB are read and written, which takes 25 seconds, or minutes beside other machines.
osi_check "installer: installed" "and says that the disk may be erased"
if [ -n "$osi_ovmf" ]; then
    osi_keys alt-f4
    osi_check "installer: closed" "she closes it"
    osi_keys meta_l
    osi_check "launcher again" "opens the launcher again"
    osi_keys i n s t a l l ret
    osi_check "installer again: the password" "and the installer"
    osi_keys e n g i n e ret
    osi_check "installer again: the disks" "which shows a disk with another system"
    osi_keys down down down ret
    osi_check "installer again: the computer" "she chooses that, and leaves it at keeping what is there"
    osi_keys ret
    osi_check "installer again: encryption" "takes the name that it suggests"
    osi_keys tab tab spc
    osi_check "installer again: the last question" "and is asked other words"
    osi_keys a d d spc t o spc s d c tab tab spc
    osi_check "installer again: installed" "so OMG OS is installed in the free space"
fi
osi_quit

assert_contains "nothing is wrong with the new disk" "0 problems" "$("$OSI_W/image" check "$OSI_W/new.img" 2>&1)"
assert_eq "nothing of Ada's is on it, nor a password" "bin -> /system/now/bin etc/ system/ usr -> /system/now/usr hostname localtime login/ timezone" \
    "$({ "$OSI_W/image" ls "$OSI_W/new.img"; "$OSI_W/image" ls "$OSI_W/new.img" /etc; } | sed 's/  .*//' | tr '\n' ' ' | sed 's/ $//')"
"$OSI_W/image" get "$OSI_W/new.img" etc/hostname "$OSI_W/hostname" > /dev/null 2>&1
assert_eq "the new computer has its name" "attic" "$(cat "$OSI_W/hostname" 2> /dev/null)"
"$OSI_W/image" get "$OSI_W/new.img" etc/login/omg/desktop.toml "$OSI_W/look" > /dev/null 2>&1
assert_eq "its login screen has the language and the keyboard of the installer, and that is all it was told" 'language = "en" layout = "us"' \
    "$(tr '\n' ' ' < "$OSI_W/look" 2> /dev/null | sed 's/ $//')"

if [ -n "$osi_ovmf" ]; then
    assert_contains "nothing is wrong with the one in the free space" "0 problems" "$("$OSI_W/image" check "$OSI_W/shared.img" 2>&1)"
    for osi_at in 2048 4894720; do
        assert_eq "the other system's partition at $osi_at is as it was" "same" \
            "$(cmp -n $((16384 * 512)) -i $((osi_at * 512)) "$OSI_W/shared.img" "$OSI_W/before.img" 2>&1 && echo same)"
    done
    assert_eq "and stays in the table" "$(sfdisk -d "$OSI_W/before.img" | grep '^/' | sed 's/.*: *//')" \
        "$(sfdisk -d "$OSI_W/shared.img" | grep '^/' | sed 's/.*: *//' | head -n 2)"
fi

for file in "${OSI_TELL[@]}"; do
    "$OSI_W/image" put "$OSI_W/new.img" "${file%=*}" "${file#*=}" > /dev/null
done
osi_start installed new.img
osi_check login "it starts alone, and asks who uses it"
osi_keys a d a tab tab e n g i n e tab e n g i n e ret
osi_check desktop "whoever that is gets a desktop"
osi_quit
