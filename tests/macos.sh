#!/bin/bash
# Machine code for macOS, for Apple's processors and for Intel's, on Linux: the
# language's tests, those of programs that start others, and omg itself, in a
# stand-in for macOS (tests/macos/machrun.c). On x86-64 it runs programs for Intel's
# processors as they are and those for Apple's in qemu-aarch64, which needs a C
# compiler for 64-bit ARM; on 64-bit ARM only the latter. On a Mac all other suites
# run such programs, so there only the signature is looked at, which only macOS can
# do, what the other suites do not run (a program for the other processor), and the
# profiler with real libraries of the system.
#
# MAC_ONLY=macos-x64 or macos-arm64: only that.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain
cd "$REPO_ROOT"

section "Machine code for macOS"

MAC_W="$TMPDIR_TEST/macos"
MAC_D="$MAC_W"
mkdir -p "$MAC_W"
mac_build() { "$OMG_NATIVE" --build "$1" "$2" --target "$MAC_TARGET"; }

# Use the real profiler on a Mac. In the stand-in only the profiled
# process needs the emulator, so start it from the host's profile.watch.
mac_profile() {
    local code out kind=-shared
    if [ "$(uname -s)" = Darwin ]; then kind=-dynamiclib; fi
    if ! "$mac_cc" "$kind" -fPIC tests/macos/profile.S -o "$MAC_D/lib.dylib" > "$MAC_W/log" 2>&1; then
        fail "the library that borrows registers builds ($MAC_TARGET)" "$(cat "$MAC_W/log")"
        return
    fi
    cat > "$MAC_W/work.omg" <<'EOF'
;;;omg
proc busy(n) {
    alloc total := 0
    for i in 0..n { total += i % 2 }
    return total
}
proc caller() { return 1 + busy(80000000) }
if caller() != 40000001 { exit(1) }
alloc lib := ffi_open(args[1])
emit ffi_call(ffi_sym(lib, "profile_work"), "i64:", [])
ffi_close(lib)
EOF
    if [ "$(uname -s)" = Darwin ]; then
        out=$("$OMG_NATIVE" --profile --stacks "$MAC_D/stacks" "$MAC_W/work.omg" "$MAC_D/lib.dylib" 2> "$MAC_W/log")
        code=$?
    else
        {
            echo '#!/bin/bash'
            printf 'exec '
            printf '%q ' "${MAC_RUN[@]}" "$MAC_D/bin/omg" "$MAC_D/bin/omg"
            echo '"$@"'
        } > "$MAC_D/child"
        chmod +x "$MAC_D/child"
        cat > "$MAC_W/watch.omg" <<EOF
;;;omg
import "$REPO_ROOT/src/profile.omg" as prof
exit(prof.watch([args[1], "--profiled", args[2], args[3]], args[4]))
EOF
        out=$("$OMG_NATIVE" "$MAC_W/watch.omg" "$MAC_D/child" "$MAC_W/work.omg" "$MAC_D/lib.dylib" "$MAC_D/stacks" 2> "$MAC_W/log")
        code=$?
    fi
    [ "$code" = 0 ] || cat "$MAC_W/log"
    assert_eq "sampling a library that borrows registers leaves the program running ($MAC_TARGET)" "0 42" "$code $out"
    assert_contains "the library was sampled ($MAC_TARGET)" "(a library or the system)" "$(cat "$MAC_D/stacks" 2>/dev/null)"
    assert_contains "calls in the program still have their callers ($MAC_TARGET)" "caller;busy" "$(cat "$MAC_D/stacks" 2>/dev/null)"
}

# Windows and sound, with what stands for AppKit, IOSurface and AudioQueue in
# tests/macos/cocoa.h. It takes what a person does from window.events and writes
# down what it is asked to show and to play; window.expected and sound.expected
# have what the program says, and below it that.
mac_shows() {
    local name
    for name in window sound; do
        if ! mac_build "tests/macos/$name.omg" "$MAC_D/$name" > "$MAC_W/log" 2>&1; then
            fail "$name.omg builds for $MAC_TARGET" "$(cat "$MAC_W/log")"
            continue
        fi
        rm -f "$MAC_D/shown"
        MACHRUN_EVENTS=tests/macos/window.events MACHRUN_LOG="$MAC_D/shown" mac "$MAC_D/$name" > "$MAC_D/said" 2>&1
        assert_eq "$name.omg does what it says ($MAC_TARGET)" "$(cat "tests/macos/$name.expected")" \
            "$(cat "$MAC_D/said"; echo "=="; cat "$MAC_D/shown" 2>/dev/null)"
    done
    if mac_build tests/macos/sharp.omg "$MAC_D/sharp" > "$MAC_W/log" 2>&1; then
        rm -f "$MAC_D/shown"
        MACHRUN_SCALE=2 MACHRUN_EVENTS=tests/macos/sharp.events MACHRUN_LOG="$MAC_D/shown" mac "$MAC_D/sharp" > "$MAC_D/said" 2>&1
        assert_eq "sharp.omg does what it says ($MAC_TARGET)" "$(cat tests/macos/sharp.expected)" \
            "$(cat "$MAC_D/said"; echo "=="; cat "$MAC_D/shown" 2>/dev/null)"
        assert_contains "the scale of no screen is an error ($MAC_TARGET)" "SystemError: window_scale: " \
            "$(MACHRUN_NO_SCREEN=1 mac "$MAC_D/sharp" 2>&1)"
    else
        fail "sharp.omg builds for $MAC_TARGET" "$(cat "$MAC_W/log")"
    fi
    # The same as NAME.app, which has a signature of another kind.
    if "$OMG_NATIVE" --build --window --icon tests/icons/rgba.png tests/macos/sharp.omg "$MAC_D/Sharp.app" --target "$MAC_TARGET" > "$MAC_W/log" 2>&1; then
        rm -f "$MAC_D/shown"
        MACHRUN_SCALE=2 MACHRUN_EVENTS=tests/macos/sharp.events MACHRUN_LOG="$MAC_D/shown" mac "$MAC_D/Sharp.app/Contents/MacOS/Sharp" > "$MAC_D/said" 2>&1
        assert_eq "so does Sharp.app ($MAC_TARGET)" "$(cat tests/macos/sharp.expected)" \
            "$(cat "$MAC_D/said"; echo "=="; cat "$MAC_D/shown" 2>/dev/null)"
    else
        fail "Sharp.app builds for $MAC_TARGET" "$(cat "$MAC_W/log")"
    fi
    assert_contains "no screen is an error ($MAC_TARGET)" "SystemError: window_open: " \
        "$(MACHRUN_NO_SCREEN=1 mac "$MAC_D/window" 2>&1)"
    assert_contains "nor is a computer without sound something else ($MAC_TARGET)" "SystemError: audio_open: " \
        "$(MACHRUN_NO_SOUND=1 mac "$MAC_D/sound" 2>&1)"
}

# The certificates that the person and the administrator trust and refuse, with what stands
# for Security.framework in tests/macos/security.h.
mac_trusts() {
    if ! mac_build tests/macos/authorities.omg "$MAC_D/authorities" > "$MAC_W/log" 2>&1; then
        fail "authorities.omg builds for $MAC_TARGET" "$(cat "$MAC_W/log")"
        return
    fi
    assert_eq "what is set for certificates ($MAC_TARGET)" "$(cat tests/macos/authorities.expected)" \
        "$(MACHRUN_TRUST=tests/macos/trust.settings mac "$MAC_D/authorities" 2>&1)"
    echo "user fails" > "$MAC_D/no-trust"
    assert_eq "settings that cannot be read are an error ($MAC_TARGET)" "SystemError
SystemError" "$(MACHRUN_TRUST="$MAC_D/no-trust" mac "$MAC_D/authorities" 2>&1)"
}

for MAC_TARGET in macos-arm64 macos-x64; do
    mac_build examples/hello_world.omg "$MAC_W/hello-$MAC_TARGET" > "$MAC_W/log" 2>&1
    assert_eq "omg writes a program for $MAC_TARGET" "cffaedfe" "$(file_magic "$MAC_W/hello-$MAC_TARGET")"
done

if [ "$(uname -s)" = Darwin ]; then
    for MAC_TARGET in macos-arm64 macos-x64; do
        assert_eq "macOS finds its signature right ($MAC_TARGET)" "" "$(codesign --verify --strict "$MAC_W/hello-$MAC_TARGET" 2>&1)"
        # Apple's processors run programs for Intel's where Rosetta is installed.
        if [ "$MAC_TARGET" = macos-x64 ] && ! arch -x86_64 /usr/bin/true 2>/dev/null; then
            echo "  (running $MAC_TARGET skipped: no Rosetta here)"
            continue
        fi
        if [ "$MAC_TARGET" = macos-arm64 ] && [ "$(uname -m)" != arm64 ]; then continue; fi
        cp "$MAC_W/hello-$MAC_TARGET" "$MAC_W/again"
        mac_build examples/hello_world.omg "$MAC_W/again" > "$MAC_W/log" 2>&1
        assert_eq "one that is written over another runs ($MAC_TARGET)" "Hello, World!" "$("$MAC_W/again" 2>&1)"
        mac_build tests/smoke/regressions.omg "$MAC_W/again" > "$MAC_W/log" 2>&1
        assert_eq "so does a larger one ($MAC_TARGET)" "$(cat tests/smoke/regressions.expected)" "$("$MAC_W/again" 2>&1)"
    done
    MAC_TARGET=$(omg_default_target)
    if [ "$MAC_TARGET" != c ]; then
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

# mac FILE ARGUMENTS: a program for macOS.
mac() { "${MAC_RUN[@]}" "$1" "$@"; }

# Everything with programs for MAC_TARGET in a stand-in that `mac_cc` compiles and
# MAC_RUN starts.
mac_all() {
    [ "${MAC_ONLY:-$MAC_TARGET}" = "$MAC_TARGET" ] || return
    local name there command wanted target
    MAC_D="$MAC_W/$MAC_TARGET"
    mkdir -p "$MAC_D"
    if ! command -v "$mac_cc" >/dev/null 2>&1; then
        echo "  (running $MAC_TARGET skipped: no $mac_cc here)"
        return
    fi
    # Kernels are built with the compiler alone, without a C library for ARM.
    if ! printf '#include <stdio.h>\nint main(void) { return puts("") < 0; }\n' | "$mac_cc" -x c -o "$MAC_D/library" - >/dev/null 2>&1; then
        echo "  (running $MAC_TARGET skipped: $mac_cc has no C library here; Debian's package is libc6-dev-arm64-cross)"
        return
    fi
    if ! "$mac_cc" -O1 -w -o "$MAC_D/machrun" tests/macos/machrun.c -ldl -lutil > "$MAC_W/log" 2>&1; then
        fail "the stand-in for macOS builds ($MAC_TARGET)" "$(cat "$MAC_W/log")"
        return
    fi
    MAC_RUN+=("$MAC_D/machrun")

    section "Machine code for $MAC_TARGET, in a stand-in: the language's tests"
    CONF_DIR="$MAC_D/conformance"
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
    conformance_backend macos "$MAC_TARGET"

    section "Machine code for $MAC_TARGET, in a stand-in: programs that start others"
    for name in tasks_test process_test exec_test signals_test terminal_test address_test udp_test local_test std_test copies_test workers_test shared_test segments_test; do
        if ! mac_build "tests/process/$name.omg" "$MAC_D/$name" > "$MAC_W/log" 2>&1; then
            fail "$name builds for $MAC_TARGET" "$(cat "$MAC_W/log")"
            continue
        fi
        there=$(cd "$(mktemp -d "${TMPDIR:-/tmp}/omgp.XXXXXX")" && pwd -P)
        command=("${MAC_RUN[@]}" "$MAC_D/$name" "$MAC_D/$name")
        (umask 000; OMG_TEST_SET=yes within 180 "${command[@]}" "$there" "${command[@]}" "$there") > "$MAC_D/said" 2>&1
        if [ "$(tail -n 1 "$MAC_D/said")" = "all passed" ]; then
            pass "$name: $(grep -c '^ok: ' "$MAC_D/said") checks ($MAC_TARGET)"
        else
            fail "$name ($MAC_TARGET)" "$(grep -v '^ok: ' "$MAC_D/said")"
        fi
        rm -rf "$there"
    done

    section "Machine code for $MAC_TARGET, in a stand-in: windows and sound"
    mac_shows
    mac_trusts

    section "Machine code for $MAC_TARGET, in a stand-in: omg itself"
    mkdir -p "$MAC_D/bin" "$MAC_D/there"
    cp -r "${OMG_NATIVE%/*}/x64" "${OMG_NATIVE%/*}/std" "$MAC_D/bin/"
    mac_build src/omg.omg "$MAC_D/bin/omg" > "$MAC_W/log" 2>&1
    wanted="$(cat tests/smoke/regressions.expected)"
    assert_eq "it runs a program ($MAC_TARGET)" "$wanted" "$(mac "$MAC_D/bin/omg" tests/smoke/regressions.omg 2>&1)"
    assert_eq "and on the VM ($MAC_TARGET)" "$wanted" "$(mac "$MAC_D/bin/omg" --vm tests/smoke/regressions.omg 2>&1)"
    mac_profile
    for target in "$MAC_TARGET" linux-x64; do
        "$OMG_NATIVE" --build tests/smoke/regressions.omg "$MAC_D/regressions" --target "$target" > "$MAC_W/log" 2>&1
        mac "$MAC_D/bin/omg" --build tests/smoke/regressions.omg "$MAC_D/there/regressions" --target "$target" >> "$MAC_W/log" 2>&1
        if cmp -s "$MAC_D/regressions" "$MAC_D/there/regressions"; then
            pass "and writes what omg writes here for $target ($MAC_TARGET)"
        else
            fail "and writes what omg writes here for $target ($MAC_TARGET)" "$(cat "$MAC_W/log")"
        fi
    done
}

case "$(uname -s)-$(uname -m)" in
    Linux-aarch64)
        MAC_TARGET=macos-arm64 mac_cc=cc MAC_RUN=()
        mac_all ;;
    Linux-x86_64)
        MAC_TARGET=macos-x64 mac_cc=cc MAC_RUN=()
        mac_all
        MAC_TARGET=macos-arm64 mac_cc=aarch64-linux-gnu-gcc MAC_RUN=(qemu-aarch64 -L /usr/aarch64-linux-gnu)
        command -v qemu-aarch64 >/dev/null || mac_cc=qemu-aarch64
        mac_all ;;
    *) echo "  (running it skipped: the stand-in for macOS is a program for Linux)" ;;
esac
