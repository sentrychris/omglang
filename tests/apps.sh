#!/bin/bash
# The newest programs in tools/: OMG-DOOM, OMG-Craft, OMG-GPT and Pulse.
#
# Each has its own test program, <app>_test.omg, written with std/test. This
# suite builds the four and runs them, then drives OMG-DOOM's command line.
#
# 1. The four are built at the same time. Where `omg --build` goes through a C
#    compiler (macOS) one of them takes about a minute to compile.
# 2. They are run built, not on the VM: there OMG-Craft's needs minutes. The VM
#    is covered by one OMG-DOOM frame, which must match the built program's.
# 3. The Windows-only parts (OMG-Craft's OpenGL render, OMG-GPT's window) skip
#    themselves elsewhere. On Windows a skip is a failure.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

APPS_W="$TMPDIR_TEST/apps"
mkdir -p "$APPS_W"

section "Apps: OMG-DOOM, OMG-Craft, OMG-GPT and Pulse (tools/)"

# The name of a built test has to keep `_test` in it: an app that finds itself
# running under any other name takes that for being started, and opens a window.
APPS="doom/omgdoom_test omgcraft/omgcraft_test omggpt/omggpt_test pulse/pulse_test"
apps_pids=""
for app in $APPS doom/omgdoom; do
    "$OMG_NATIVE" --build "tools/$app.omg" "$APPS_W/$(basename "$app")" \
        > "$APPS_W/$(basename "$app").build" 2>&1 &
    apps_pids="$apps_pids $!"
done
"$OMG_NATIVE" --vm tools/doom/omgdoom.omg --screenshot "$APPS_W/vm.ppm" --level 1 --fire \
    > "$APPS_W/vm.out" 2>&1 &
apps_pids="$apps_pids $!"
wait $apps_pids

# `run_app_test <name>`: the program must exit 0 and end with its own
# "PASS [app]: N/N checks passed" line. Leaves its output in $app_out.
run_app_test() {
    local name="$1" rc summary
    app_out=""
    if ! is_executable "$APPS_W/$name"; then
        fail "$name builds" "$(tail -n 5 "$APPS_W/$name.build")"
        return
    fi
    # TEMP/TMPDIR: where the tests put the files they write.
    app_out=$(TEMP="$APPS_W" TMPDIR="$APPS_W" "$APPS_W/$name" 2>&1)
    rc=$?
    app_out=$(printf '%s' "$app_out" | tr -d '\r')
    summary=$(printf '%s\n' "$app_out" | sed -n 's/^PASS \[.*\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
    if [ "$rc" = 0 ] && [ -n "$summary" ]; then
        pass "$name: $summary checks"
    else
        fail "$name" "exit code $rc
$(printf '%s\n' "$app_out" | tail -n 11)"
    fi
}

for app in $APPS; do
    run_app_test "$(basename "$app")"
    case "$app" in
        omgcraft/*)
            if [ -n "$OMG_WINDOWS" ]; then
                assert_contains "omgcraft_test rendered through OpenGL" "rendering through OpenGL" "$app_out"
            fi
            ;;
        omggpt/*)
            if [ -n "$OMG_WINDOWS" ]; then
                case "$app_out" in
                    *skipping*) fail "omggpt_test rendered its window" "$app_out" ;;
                    *) pass "omggpt_test rendered its window" ;;
                esac
            fi
            ;;
    esac
done

# === OMG-DOOM from the command line ===========================================
if is_executable "$APPS_W/omgdoom"; then
    doom_out=$("$APPS_W/omgdoom" --screenshot "$APPS_W/built.ppm" --level 1 --fire 2>&1 | tr -d '\r')
    assert_contains "omgdoom --screenshot reports the frame" "(640x400, level=1, fire=true)" "$doom_out"
    assert_eq "omgdoom --screenshot writes a 640x400 PPM" "768015" \
        "$(wc -c < "$APPS_W/built.ppm" 2>/dev/null | tr -d ' ')"
    if cmp -s "$APPS_W/vm.ppm" "$APPS_W/built.ppm"; then
        pass "omgdoom draws the same frame on the VM and built"
    else
        fail "omgdoom draws the same frame on the VM and built" "$(tail -n 5 "$APPS_W/vm.out")"
    fi

    "$APPS_W/omgdoom" --screenshot "$APPS_W/level3.ppm" --level 3 > /dev/null 2>&1
    if [ -s "$APPS_W/level3.ppm" ] && ! cmp -s "$APPS_W/built.ppm" "$APPS_W/level3.ppm"; then
        pass "omgdoom --level picks another level"
    else
        fail "omgdoom --level picks another level"
    fi

    assert_contains "omgdoom --bench plays and reports" "BENCH: 30 frames in" \
        "$("$APPS_W/omgdoom" --bench 30 2>&1)"
    assert_exit_code "omgdoom --screenshot without a file name is an error" 1 "$APPS_W/omgdoom" --screenshot
else
    fail "omgdoom builds" "$(tail -n 5 "$APPS_W/omgdoom.build")"
fi
