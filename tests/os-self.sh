#!/bin/bash
# OMG OS builds itself, in QEMU.
#
# A machine starts from a disk with the toolchain and the sources on it. There omg
# compiles its own source, and what comes out builds the kernel and a disk to start from.
# Both have to be what Linux builds from the same source, byte for byte, and the disk has
# to start: its kernel tests itself. Before that, two of the tests in tests/process run
# there.
#
# Needs qemu-system-x86_64, or is skipped, unless OMG_OS_REQUIRE_QEMU=1, when that is a
# failure. Takes about a minute without KVM.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

OSF_W="$TMPDIR_TEST/os-self"
OSF_QEMU="${QEMU:-qemu-system-x86_64}"
OSF_TIMEOUT="${OMG_OS_BOOT_TIMEOUT:-90}"
mkdir -p "$OSF_W/empty"
: > "$OSF_W/empty/here"

section "OMG OS builds itself"

if ! command -v "$OSF_QEMU" > /dev/null || [ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ]; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "qemu-system-x86_64 is installed" "OMG_OS_REQUIRE_QEMU is set and there is no $OSF_QEMU"
    else
        echo "  (skipped: that needs qemu-system-x86_64 on Linux)"
    fi
    end_suite
fi

echo "$REPO_ROOT" > "$OSF_W/where"
cat > "$OSF_W/list.toml" <<'EOF'
[programs]
"bin/init" = "tools/init/init.omg"
"bin/sh" = "tools/shell/shell.omg"
"bin/cat" = "tools/unix/cat.omg"
"bin/mkdir" = "tools/unix/mkdir.omg"
"bin/mv" = "tools/unix/mv.omg"
"bin/poweroff" = "tools/unix/poweroff.omg"
"bin/tail" = "tools/unix/tail.omg"
[files]
"bin/omg" = "bin/omg"
"bin/std" = "bin/std"
"bin/x64" = "bin/x64"
EOF
osf_add=()
for part in bin src std tools/browser tools/desktop tools/draw/unicode.omg tools/draw/unicode_data.omg tools/lang tools/lib tools/os tools/unix; do
    osf_add+=(--add "$REPO_ROOT/$part=repo/$part")
done
osf_said=$("$OMG_NATIVE" tools/os/build_system.omg --omg "$OMG_NATIVE" --list "$OSF_W/list.toml" --size 160 "${osf_add[@]}" \
    --add "$OSF_W/empty=work" --add "$REPO_ROOT/tests/process=check/process" --add "$OSF_W/where=check/where" --add tests/os-self/inside.sh=check/inside.sh \
    --add tests/os-self/self.toml=etc/services/self.toml "$OSF_W/os" 2>&1)
assert_eq "a disk with the toolchain and the sources is built" "0" "$?"
[ -e "$OSF_W/os.img" ] || { echo "$osf_said" | tail -n 20; end_suite; }

# osf_run <disk> <line>: start a machine from a disk and wait until it has said that, or
# has switched itself off. That takes a minute here, and took more than six in CI, on a
# slow computer with seven other suites beside it.
osf_run() {
    local log="$OSF_W/$1.log" pid i
    : > "$log"
    "$OSF_QEMU" -m 1024M -display none -vga std -drive "if=none,id=os,format=raw,file=$OSF_W/$1.img" -device nvme,serial=os,drive=os \
        -serial "file:$log" -monitor none > "$OSF_W/$1.qemu" 2>&1 &
    pid=$!
    for ((i = 0; i < OSF_TIMEOUT * 100; i++)); do
        kill -0 "$pid" 2> /dev/null || break
        [ -n "$2" ] && grep -a -q "$2" "$log" && break
        sleep 0.1
    done
    kill "$pid" 2> /dev/null
    wait "$pid" 2> /dev/null
}

# What Linux makes of the same source, in the meantime
"$OMG_NATIVE" --build "$REPO_ROOT/src/omg.omg" "$OSF_W/here" > /dev/null &
"$REPO_ROOT/bin/omg" "$REPO_ROOT/tools/os/build_os.omg" "$OSF_W/next-here" > /dev/null &
osf_run os ""
wait

assert_contains "programs that were started apart have memory together on OMG OS" "test: segments: all passed" \
    "$(tr -d '\r' < "$OSF_W/os.log" | tail -n 40)"
assert_contains "a program there can give up its rights" "test: confine: all passed" "$(tr -d '\r' < "$OSF_W/os.log" | tail -n 40)"
for line in "the compiler is built" "the disk is built"; do
    assert_contains "$line on OMG OS" "test: $line" "$(tr -d '\r' < "$OSF_W/os.log" | tail -n 30)"
done
osf_image() { "$OMG_NATIVE" tools/os/image.omg "$@"; }
osf_image get "$OSF_W/os.img" "${REPO_ROOT#/}/bin/omg" "$OSF_W/there" > /dev/null
osf_image get "$OSF_W/os.img" work/next.img "$OSF_W/next.img" > /dev/null
assert_eq "the compiler is the one that Linux builds, byte for byte" "the same" \
    "$(cmp "$OSF_W/there" "$OSF_W/here" 2>&1 && echo "the same")"
assert_eq "and so is the disk" "the same" "$(cmp "$OSF_W/next.img" "$OSF_W/next-here.img" 2>&1 && echo "the same")"
assert_contains "nothing is wrong with the disk that did it" ", 0 problems" "$(osf_image check "$OSF_W/os.img" 2>&1)"
assert_contains "nothing is wrong with the new disk" ", 0 problems" "$(osf_image check "$OSF_W/next.img" 2>&1)"
[ -e "$OSF_W/next.img" ] || end_suite
osf_run next "Console ready"
assert_contains "a machine starts from it, and its kernel finds nothing wrong with itself" "fail=0" \
    "$(tr -d '\r' < "$OSF_W/next.log" | grep -a "RESULT PASS")"
