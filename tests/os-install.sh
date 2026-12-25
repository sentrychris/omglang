#!/bin/bash
# Installing OMG OS from its desktop, in QEMU.
#
# A machine starts from a disk with the whole system and has an empty one beside it. Ada
# is its first user. She opens the launcher, starts the installer, says her password,
# chooses the empty disk, gives the new computer a name and a place, and types that the
# disk may be erased. Then a machine with that disk alone starts, and asks who uses it.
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
truncate -s 700M "$OSI_W/new.img"
mkfifo "$OSI_W/monitor"

# osi_start <name> <disk...>: a machine with these disks
osi_start() {
    local disk disks=()
    OSI_LOG="$OSI_W/$1.log"
    shift
    for disk in "$@"; do disks+=(-drive "format=raw,file=$OSI_W/$disk"); done
    : > "$OSI_LOG"
    "$OSI_QEMU" -M q35 -m 256M -display none -vga std "${disks[@]}" \
        -serial "file:$OSI_LOG" -monitor stdio < "$OSI_W/monitor" > "$OSI_W/qemu.out" 2>&1 &
    OSI_PID=$!
    exec 9> "$OSI_W/monitor"
}

osi_quit() {
    kill -0 "$OSI_PID" 2> /dev/null && echo quit 2> /dev/null >&9
    exec 9>&-
    wait "$OSI_PID" 2> /dev/null
}

# osi_keys <key...>: press keys, by QEMU's names for them
osi_keys() {
    local key
    for key in "$@"; do
        echo "sendkey $key 20" 2> /dev/null >&9
        sleep 0.05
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
    fail "$2" "$(tail -n 25 "$OSI_LOG" | tr -d '\r')"
    osi_quit
    end_suite
}

osi_start install os.img new.img
osi_check login "a machine starts with an empty disk beside its own"
osi_keys a d a tab tab e n g i n e tab e n g i n e ret
osi_check desktop "Ada is its first user"
osi_keys meta_l
osi_check launcher "she opens the launcher"
osi_keys i n s t a l l ret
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
osi_quit

assert_contains "nothing is wrong with the new disk" "0 problems" "$("$OSI_W/image" check "$OSI_W/new.img" 2>&1)"
assert_eq "nothing of Ada's is on it, nor a password" "bin -> /system/now/bin etc/ system/ usr -> /system/now/usr hostname localtime timezone" \
    "$({ "$OSI_W/image" ls "$OSI_W/new.img"; "$OSI_W/image" ls "$OSI_W/new.img" /etc; } | sed 's/  .*//' | tr '\n' ' ' | sed 's/ $//')"
"$OSI_W/image" get "$OSI_W/new.img" etc/hostname "$OSI_W/hostname" > /dev/null 2>&1
assert_eq "the new computer has its name" "attic" "$(cat "$OSI_W/hostname" 2> /dev/null)"

for file in "${OSI_TELL[@]}"; do
    "$OSI_W/image" put "$OSI_W/new.img" "${file%=*}" "${file#*=}" > /dev/null
done
osi_start installed new.img
osi_check login "it starts alone, and asks who uses it"
osi_keys a d a tab tab e n g i n e tab e n g i n e ret
osi_check desktop "whoever that is gets a desktop"
osi_quit
