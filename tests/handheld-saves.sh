#!/bin/bash
# How the RG35XXSP saves games (tools/rg35xxsp/omg_bare_saves.h), with a folder
# as the card, how it sleeps (omg_bare_rest.h), with a folder as /sys, and how it mixes
# pictures (omg_bare_mix.h). What the card holds after each single write is not tried here:
# that takes the emulated handheld (tools/rg35xxsp/card/qemu).

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

cd "$REPO_ROOT"

HS_W="$TMPDIR_TEST/handheld-saves"
mkdir -p "$HS_W/card/save/omgos"

section "Saves on the handheld"

if [ "$(uname -s)" != Linux ] || ! command -v cc >/dev/null 2>&1; then
    echo "  (skipped: it takes Linux and a C compiler)"
    end_suite
fi
if ! hs_out=$(cc -O2 -Wall -Wextra -Werror -DBARE_CARD="\"$HS_W/card\"" -Itools/rg35xxsp \
    -Wl,--wrap=openat,--wrap=renameat,--wrap=fstatat,--wrap=unlinkat -o "$HS_W/saves" tests/fixtures/handheld/saves.c -lpthread 2>&1); then
    fail "it builds" "$hs_out"
    end_suite
fi
pass "it builds"

hs_out=$(timeout 120 "$HS_W/saves" 2>&1)
hs_code=$?
hs_lines=0
while IFS= read -r line; do
    case "$line" in
        "ok "*) pass "${line#ok }"; hs_lines=$((hs_lines + 1)) ;;
        *) fail "$line" "" ;;
    esac
done <<< "$hs_out"
if [ "$hs_code" -eq 0 ] && [ "$hs_lines" -eq 28 ]; then
    pass "all of it ran"
else
    fail "all of it ran" "code $hs_code after $hs_lines checks"
fi

# What it does while the lid is closed.
mkdir -p "$HS_W/sys/devices/system/cpu/cpu0/cpufreq" "$HS_W/sys/class/leds/green:power" "$HS_W/sys/class/power_supply/battery"
if hs_out=$(cc -O2 -Wall -Wextra -Werror -DBARE_SYS="\"$HS_W/sys\"" -Itools/rg35xxsp -o "$HS_W/rest" tests/fixtures/handheld/rest.c 2>&1); then
    hs_out=$(timeout 60 "$HS_W/rest" 2>&1)
    hs_code=$?
    hs_lines=0
    while IFS= read -r line; do
        case "$line" in
            "ok "*) pass "asleep: ${line#ok }"; hs_lines=$((hs_lines + 1)) ;;
            *) fail "asleep: $line" "" ;;
        esac
    done <<< "$hs_out"
    if [ "$hs_code" -eq 0 ] && [ "$hs_lines" -eq 16 ]; then
        pass "asleep: all of it ran"
    else
        fail "asleep: all of it ran" "code $hs_code after $hs_lines checks"
    fi
else
    fail "asleep: it builds" "$hs_out"
fi

# How it mixes pictures, beside the module that the desktop has for that.
if hs_out=$(cc -O2 -Wall -Wextra -Werror -Itools/rg35xxsp -o "$HS_W/mix" tests/fixtures/handheld/mix.c 2>&1); then
    hs_out=$("$HS_W/mix")
    assert_eq "120 mixed pictures are those of tools/gb/blend.omg" "$("$OMG_NATIVE" tests/fixtures/handheld/mix.omg)" "$hs_out"
    assert_contains "and some dots of them were mixed" " mixed ones" "$(grep -v '^0 mixed' <<< "$hs_out")"
else
    fail "mixing pictures: it builds" "$hs_out"
fi

# The program itself. Its self test goes on to a window and to sound, which there
# may not be here: only the lines before that count.
hs_out=$(cd "$HS_W" && timeout 120 "$REPO_ROOT/bin/omg" "$REPO_ROOT/tools/rg35xxsp/omgos_sp.omg" --smoke-test "$HS_W/smoke" 2>&1)
for hs_line in "carry_on: OK" "leaving in a save: OK (SAVES ONCE" "leaving in a save: OK (SAVES ALWAYS" "finding games: OK (5" "settings: OK" "going back: OK" "beside a game: OK"; do
    case "$hs_out" in
        *"$hs_line"*) pass "the program: $hs_line" ;;
        *) fail "the program: $hs_line" "$(tail -n 5 <<< "$hs_out")" ;;
    esac
done

end_suite
