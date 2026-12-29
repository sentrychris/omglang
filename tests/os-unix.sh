#!/bin/bash
# The commands of OMG OS (tools/unix) on OMG OS itself, in QEMU.
#
# tests/unix.sh compares what they print on Linux with what GNU's print, by
# the scripts in tests/unix/. Here the same scripts run inside the machine,
# in its shell, and are compared with the same files: so it is also a test
# of the shell, and of what the kernel says about files, programs, time and
# the environment.
#
# Where another answer is right on OMG OS, tests/os-unix/NAME.differs has
# it, as diff prints it: programs with the rights of their file's owner do
# not exist there, and a directory has no size and nothing counts its links.
#
# Other programs run there as well: `typing` types at the shell
# (tests/shell/typing.omg), `swap` puts links in the way of commands
# (tests/unix/swap.omg), and `vi` is the table of commands and the session on
# a terminal of tests/vi.
#
#   OS_UNIX="sed awk" tests/run.sh os-unix      only these
#
# sed.sh takes over two minutes in QEMU, so it runs only when it is asked for.
# OS_UNIX_KEEP=1 writes the differences anew: look at them before you keep
# them.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

OSU_W="$TMPDIR_TEST/os-unix"
OSU_QEMU="${QEMU:-qemu-system-x86_64}"
OSU_TIMEOUT="${OMG_OS_BOOT_TIMEOUT:-240}"
mkdir -p "$OSU_W"

section "The commands of OMG OS on OMG OS"

if [ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ] || ! command -v "$OSU_QEMU" > /dev/null 2>&1; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "qemu-system-x86_64 is installed" "OMG_OS_REQUIRE_QEMU is set and $OSU_QEMU was not found"
    else
        echo "  (skipped: that needs qemu-system-x86_64 on Linux)"
    fi
    end_suite
fi

osu_image() {
    "$OMG_NATIVE" tools/os/image.omg "$@"
}

# osu_while_it_talks LOG COMMAND...: run COMMAND, and stop it when nothing new
# has come to LOG for OSU_TIMEOUT seconds. How long all of it takes depends on
# the processor and on what runs beside it, so that says nothing.
osu_while_it_talks() {
    local log="$1" pid size=-1 now quiet=0
    shift
    "$@" &
    pid=$!
    while kill -0 "$pid" 2>/dev/null; do
        sleep 1
        now=$(wc -c < "$log" 2>/dev/null || echo 0)
        if [ "$now" = "$size" ]; then quiet=$((quiet + 1)); else size="$now" quiet=0; fi
        if [ "$quiet" -ge "$OSU_TIMEOUT" ]; then kill "$pid"; break; fi
    done
    wait "$pid"
}

# osu_script NAME: where it is. Most are those of the suite unix, some ask OMG OS
# something that no other system would answer like that.
osu_script() {
    if [ -e "tests/os-unix/$1.sh" ]; then echo "tests/os-unix/$1"; else echo "tests/unix/$1"; fi
}

# osu_machine DIRECTORY SCRIPT...: a disk with these scripts, and a machine
# that runs them and switches itself off
osu_machine() {
    local at="$1" name add=()
    shift
    mkdir -p "$at"
    for name in "$@"; do
        if [ "$name" = typing ]; then
            "$OMG_NATIVE" --build tests/shell/typing.omg "$at/typing" > "$at/build" 2>&1 || return 1
            add+=(--add "$at/typing=check/typing")
            continue
        fi
        if [ "$name" = swap ]; then
            "$OMG_NATIVE" --build tests/unix/swap.omg "$at/swap" > "$at/build" 2>&1 || return 1
            add+=(--add "$at/swap=check/swap")
            continue
        fi
        if [ "$name" = vi ]; then
            "$OMG_NATIVE" --build tests/vi/screens.omg "$at/screens" > "$at/build" 2>&1 || return 1
            "$OMG_NATIVE" --build tests/vi/commands.omg "$at/commands" > "$at/build" 2>&1 || return 1
            add+=(--add "$at/screens=check/vi/screens" --add "$at/commands=check/vi/commands" --add tests/vi/commands.txt=check/vi/commands.txt)
            continue
        fi
        add+=(--add "$(osu_script "$name").sh=check/scripts/$name.sh")
        if [ "$name" = unpack ]; then add+=(--add tests/archives/packed=check/archives/packed --add tests/archives/given=check/archives/given); fi
        if [ "$name" = pdf ]; then add+=(--add tests/pdf/files=check/pdf/files); fi
    done
    "$OMG_NATIVE" tools/os/build_system.omg --omg "$OMG_NATIVE" --list tests/os-unix/system.toml --size 128 \
        --add tests/os-unix/inside.sh=check/inside.sh --add tests/os-unix/check.toml=etc/services/check.toml \
        "${add[@]}" "$at/os" > "$at/build" 2>&1 || return 1
    osu_while_it_talks "$at.log" "$OSU_QEMU" -m 256M -display none -monitor none -no-reboot -serial "file:$at.log" \
        -drive "if=none,id=os,format=raw,file=$at/os.img" -device nvme,serial=os,drive=os < /dev/null > "$at/qemu" 2>&1
}

# Two machines beside each other, with about the same work.
osu_one=(awk calc curl dates deep diff edit git host lines list names patch pdf ping ss sums typing unpack vi)
osu_two=(bytes calls extras find modes nc net network pages raw signals sort space swap system text traceroute wget xargs)
if [ -n "${OS_UNIX:-}" ]; then
    read -ra osu_one <<< "$OS_UNIX"
    osu_two=()
fi
osu_machine "$OSU_W/one" "${osu_one[@]}" &
if [ "${#osu_two[@]}" -gt 0 ]; then osu_machine "$OSU_W/two" "${osu_two[@]}" & fi
wait

for osu_at in one two; do
    [ -d "$OSU_W/$osu_at" ] || continue
    if [ "$osu_at" = one ]; then osu_names=("${osu_one[@]}"); else osu_names=("${osu_two[@]}"); fi
    assert_contains "machine $osu_at runs its scripts and switches itself off" "all services have stopped" "$(tail -n 5 "$OSU_W/$osu_at.log" 2>&1)"
    assert_eq "no fault was the kernel's" "" "$(grep '^\[FAULT\]\|^\[PANIC\]\|BUG:' "$OSU_W/$osu_at.log")"
    for osu_name in "${osu_names[@]}"; do
        osu_said="$OSU_W/$osu_name.said"
        osu_image get "$OSU_W/$osu_at/os.img" "check/said/$osu_name" "$osu_said" > /dev/null 2>&1 || : > "$osu_said"
        if [ "$osu_name" = typing ]; then
            assert_contains "typing at the shell ($(tail -n 1 "$osu_said"))" " passed, 0 failed" "$(cat "$osu_said")"
            continue
        fi
        if [ "$osu_name" = swap ]; then
            assert_eq "somebody swaps a folder for a link while rm, find, chmod and cp work" "everything as wanted" "$(cat "$osu_said")"
            continue
        fi
        if [ "$osu_name" = vi ]; then
            assert_eq "vi: what commands do, and a session on a terminal" $'125 commands\neverything as wanted' "$(cat "$osu_said")"
            continue
        fi
        diff -a "$(osu_script "$osu_name").expected" "$osu_said" > "$OSU_W/$osu_name.differs"
        osu_known="tests/os-unix/$osu_name.differs"
        if [ -n "${OS_UNIX_KEEP:-}" ]; then
            if [ -s "$OSU_W/$osu_name.differs" ]; then cp "$OSU_W/$osu_name.differs" "$osu_known"; else rm -f "$osu_known"; fi
        fi
        [ -e "$osu_known" ] || osu_known=/dev/null
        if cmp -s "$osu_known" "$OSU_W/$osu_name.differs"; then
            pass "$osu_name.sh: $(grep -a -c '^= ' "$osu_said") calls"
        else
            fail "$osu_name.sh" "$(diff -a "$osu_known" "$OSU_W/$osu_name.differs" | head -n 20)"
        fi
    done
done
