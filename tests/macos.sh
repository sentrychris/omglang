#!/bin/bash
# Machine code for macOS on Apple's processors, on Linux: the language's tests, those
# of programs that start others, and omg itself, in a stand-in for macOS
# (tests/macos/machrun.c). It needs a C compiler for 64-bit ARM, and on other
# processors qemu-aarch64. On a Mac check the signature and exercise the
# profiler against real system libraries.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain
cd "$REPO_ROOT"

section "Machine code for macOS"

MAC_W="$TMPDIR_TEST/macos"
mkdir -p "$MAC_W"
mac_build() { "$OMG_NATIVE" --build "$1" "$2" --target macos-arm64; }

# Use the real profiler on a Mac. In the stand-in only the profiled
# process needs the emulator, so start it from the host's profile.watch.
mac_profile() {
    local code out kind=-shared
    if [ "$(uname -s)" = Darwin ]; then kind=-dynamiclib; fi
    if ! "$mac_cc" "$kind" -fPIC tests/macos/profile.S -o "$MAC_W/lib.dylib" > "$MAC_W/log" 2>&1; then
        fail "the library that borrows x20 builds" "$(cat "$MAC_W/log")"
        return
    fi
    cat > "$MAC_W/work.omg" <<'EOF'
;;;omg
proc busy(n) {
    alloc total := 0
    for i in 0..n { total += i % 2 }
    return total
}
proc caller() { return 1 + busy(8000000) }
if caller() != 4000001 { exit(1) }
alloc lib := ffi_open(args[1])
emit ffi_call(ffi_sym(lib, "profile_work"), "i64:", [])
ffi_close(lib)
EOF
    if [ "$(uname -s)" = Darwin ]; then
        out=$("$OMG_NATIVE" --profile --stacks "$MAC_W/stacks" "$MAC_W/work.omg" "$MAC_W/lib.dylib" 2> "$MAC_W/log")
        code=$?
    else
        {
            echo '#!/bin/bash'
            printf 'exec '
            printf '%q ' "${MAC_RUN[@]}" "$MAC_W/bin/omg" "$MAC_W/bin/omg"
            echo '"$@"'
        } > "$MAC_W/child"
        chmod +x "$MAC_W/child"
        cat > "$MAC_W/watch.omg" <<EOF
;;;omg
import "$REPO_ROOT/src/profile.omg" as prof
exit(prof.watch([args[1], "--profiled", args[2], args[3]], args[4]))
EOF
        out=$("$OMG_NATIVE" "$MAC_W/watch.omg" "$MAC_W/child" "$MAC_W/work.omg" "$MAC_W/lib.dylib" "$MAC_W/stacks" 2> "$MAC_W/log")
        code=$?
    fi
    [ "$code" = 0 ] || cat "$MAC_W/log"
    assert_eq "sampling a library that uses x20 leaves the program running" "0 42" "$code $out"
    assert_contains "the library was sampled" "(a library or the system)" "$(cat "$MAC_W/stacks" 2>/dev/null)"
    assert_contains "calls in the program still have their callers" "caller;busy" "$(cat "$MAC_W/stacks" 2>/dev/null)"
}

mac_build examples/hello_world.omg "$MAC_W/hello" > "$MAC_W/log" 2>&1
assert_eq "omg writes a program for macOS" "cffaedfe" "$(file_magic "$MAC_W/hello")"

if [ "$(uname -s)" = Darwin ]; then
    assert_eq "macOS finds its signature right" "" "$(codesign --verify --strict "$MAC_W/hello" 2>&1)"
    cp "$MAC_W/hello" "$MAC_W/again"
    mac_build examples/hello_world.omg "$MAC_W/again" > "$MAC_W/log" 2>&1
    [ "$(uname -m)" != arm64 ] || assert_eq "one that is written over another runs" "Hello, World!" "$("$MAC_W/again" 2>&1)"
    if [ "$(omg_default_target)" = macos-arm64 ]; then
        if command -v cc >/dev/null; then
            mac_cc=cc
            mac_profile
        fi
        mac_profiles=3
        if [ "${GITHUB_ACTIONS:-}" = true ]; then mac_profiles=1000; fi
        mac_profiles=${OMG_MAC_PROFILES:-$mac_profiles}
        if OMG_NATIVE="$OMG_NATIVE" bash tests/macos/profile-stress.sh "$mac_profiles"; then
            pass "$mac_profiles profiles each of a program that sleeps and one that writes"
        else
            fail "repeated profiles on macOS" "see the failed iteration above"
        fi
    fi
    return 0 2>/dev/null || exit 0
fi

MAC_RUN=()
case "$(uname -s)-$(uname -m)" in
    Linux-aarch64) mac_cc=cc ;;
    Linux-*)
        mac_cc=aarch64-linux-gnu-gcc
        if command -v qemu-aarch64 >/dev/null; then MAC_RUN=(qemu-aarch64 -L /usr/aarch64-linux-gnu); else mac_cc="qemu-aarch64"; fi ;;
    *) mac_cc=none ;;
esac
if [ "$mac_cc" = none ]; then
    echo "  (running it skipped: the stand-in for macOS is a program for Linux)"
    return 0 2>/dev/null || exit 0
fi
if ! command -v $mac_cc >/dev/null 2>&1; then
    echo "  (running it skipped: no $mac_cc here)"
    return 0 2>/dev/null || exit 0
fi
# Kernels are built with the compiler alone, without a C library for ARM.
if ! printf '#include <stdio.h>\nint main(void) { return puts("") < 0; }\n' | $mac_cc -x c -o "$MAC_W/library" - >/dev/null 2>&1; then
    echo "  (running it skipped: $mac_cc has no C library here; Debian's package is libc6-dev-arm64-cross)"
    return 0 2>/dev/null || exit 0
fi
if ! $mac_cc -O1 -w -o "$MAC_W/machrun" tests/macos/machrun.c -ldl -lutil > "$MAC_W/log" 2>&1; then
    fail "the stand-in for macOS builds" "$(cat "$MAC_W/log")"
    return 0 2>/dev/null || exit 0
fi
MAC_RUN+=("$MAC_W/machrun")
# mac FILE ARGUMENTS: a program for macOS.
mac() { "${MAC_RUN[@]}" "$1" "$@"; }

section "Machine code for macOS, in a stand-in: the language's tests"
CONF_DIR="$MAC_W/conformance"
mkdir -p "$CONF_DIR"
source tests/conformance/check.sh
conf_run() {
    if mac_build "$2" "$CONF_DIR/program" > "$CONF_DIR/err" 2>&1; then
        mac "$CONF_DIR/program" > "$CONF_DIR/out" 2> "$CONF_DIR/err"
        CONF_RC=$?
    else
        CONF_RC=9
    fi
}
conformance_backend macos "macOS"

section "Machine code for macOS, in a stand-in: programs that start others"
for mac_name in process_test exec_test signals_test terminal_test address_test udp_test local_test std_test workers_test shared_test segments_test; do
    if ! mac_build "tests/process/$mac_name.omg" "$MAC_W/$mac_name" > "$MAC_W/log" 2>&1; then
        fail "$mac_name builds for macOS" "$(cat "$MAC_W/log")"
        continue
    fi
    mac_dir=$(cd "$(mktemp -d "${TMPDIR:-/tmp}/omgp.XXXXXX")" && pwd -P)
    mac_command=("${MAC_RUN[@]}" "$MAC_W/$mac_name" "$MAC_W/$mac_name")
    (umask 000; OMG_TEST_SET=yes within 180 "${mac_command[@]}" "$mac_dir" "${mac_command[@]}" "$mac_dir") > "$MAC_W/said" 2>&1
    if [ "$(tail -n 1 "$MAC_W/said")" = "all passed" ]; then
        pass "$mac_name: $(grep -c '^ok: ' "$MAC_W/said") checks (macOS)"
    else
        fail "$mac_name (macOS)" "$(grep -v '^ok: ' "$MAC_W/said")"
    fi
    rm -rf "$mac_dir"
done

section "Machine code for macOS, in a stand-in: omg itself"
mkdir -p "$MAC_W/bin"
cp -r "${OMG_NATIVE%/*}/x64" "${OMG_NATIVE%/*}/std" "$MAC_W/bin/"
mac_build src/omg.omg "$MAC_W/bin/omg" > "$MAC_W/log" 2>&1
mac_smoke="$(cat tests/smoke/regressions.expected)"
assert_eq "it runs a program" "$mac_smoke" "$(mac "$MAC_W/bin/omg" tests/smoke/regressions.omg 2>&1)"
assert_eq "and on the VM" "$mac_smoke" "$(mac "$MAC_W/bin/omg" --vm tests/smoke/regressions.omg 2>&1)"
mac_profile
mkdir -p "$MAC_W/there"
for mac_target in macos-arm64 linux-x64; do
    "$OMG_NATIVE" --build tests/smoke/regressions.omg "$MAC_W/regressions" --target $mac_target > "$MAC_W/log" 2>&1
    mac "$MAC_W/bin/omg" --build tests/smoke/regressions.omg "$MAC_W/there/regressions" --target $mac_target >> "$MAC_W/log" 2>&1
    if cmp -s "$MAC_W/regressions" "$MAC_W/there/regressions"; then
        pass "and writes what omg writes here for $mac_target"
    else
        fail "and writes what omg writes here for $mac_target" "$(cat "$MAC_W/log")"
    fi
done
