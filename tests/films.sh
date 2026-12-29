#!/bin/bash
# The film player, tools/apps/films.
#
# tests/films/films_test.omg does most of it, without a window and without
# a loudspeaker (tests/films/README.md). Then the program itself, on the
# desktop's window server and with its sound server, which writes down what it
# hears.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

FI_W="$TMPDIR_TEST/films"
mkdir -p "$FI_W/files" "$FI_W/home" "$FI_W/run"

section "Film player (tools/apps/films)"

assert_eq "omg --check finds nothing wrong" "" "$(
    for f in tools/apps/films/films.omg tests/films/films_test.omg tests/films/crew_test.omg tests/films/painters_test.omg tests/films/places_test.omg; do "$OMG_NATIVE" --check "$f" 2>&1; done)"
if build_for_test tests/films/films_test.omg "$FI_W/films_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi
# Only the fonts that come with OMG, and nobody's own scale or theme.
fi_out=$(env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts HOME="$FI_W/home" "$FI_W/films_test" "$FI_W/files" $QUICK 2>&1 | tr -d '\r')
fi_summary=$(printf '%s\n' "$fi_out" | sed -n 's/^PASS \[films\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$fi_summary" ]; then
    pass "files, subtitles, playing, the window and random users: $fi_summary checks"
else
    fail "files, subtitles, playing, the window and random users" "$(printf '%s\n' "$fi_out" | tail -n 25 | cut -c 1-1500)"
fi

# One film decoded by several processes at once. Windows cannot copy programs, so
# there one does it.
section "Film player: on several processors"

"$OMG_NATIVE" --build tests/films/crew_test.omg "$FI_W/crew_test" >/dev/null 2>&1 || fail "crew_test builds"
fi_out=$("$FI_W/crew_test" "$FI_W/files" $([ -n "$QUICK" ] && echo 12 || echo 60) 2>&1 | tr -d '\r')
case "$fi_out" in
    "PASS [crew]"*) pass "jumps, damaged films, other sizes and killed helpers: the same pictures as from one" ;;
    *) fail "jumps, damaged films, other sizes and killed helpers: the same pictures as from one" "$(printf '%s\n' "$fi_out" | tail -n 25 | cut -c 1-1500)" ;;
esac
"$OMG_NATIVE" --build tests/films/painters_test.omg "$FI_W/painters_test" >/dev/null 2>&1 || fail "painters_test builds"
fi_out=$("$FI_W/painters_test" $([ -n "$QUICK" ] && echo 20 || echo 100) 2>&1 | tr -d '\r')
case "$fi_out" in
    "PASS [painters]"*) pass "pictures made larger, in parts and by helpers that are killed: the same as by one" ;;
    *) fail "pictures made larger, in parts and by helpers that are killed: the same as by one" "$(printf '%s\n' "$fi_out" | tail -n 25 | cut -c 1-1500)" ;;
esac
"$OMG_NATIVE" --build tests/films/places_test.omg "$FI_W/places_test" >/dev/null 2>&1 || fail "places_test builds"
fi_out=$("$FI_W/places_test" $([ -n "$QUICK" ] && echo 2 || echo 6) 2>&1 | tr -d '\r')
case "$fi_out" in
    "PASS [places]"*) pass "decoded pictures in memory that window and decoder see: the same as through a pipe" ;;
    *) fail "decoded pictures in memory that window and decoder see: the same as through a pipe" "$(printf '%s\n' "$fi_out" | tail -n 25 | cut -c 1-1500)" ;;
esac
fi_out=$(env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts OMG_FILMS_CREW=3 HOME="$FI_W/home" "$FI_W/films_test" "$FI_W/files" --engine 4 $([ -n "$QUICK" ] && echo 60 || echo 300) 2>&1 | tr -d '\r')
case "$fi_out" in
    "PASS [films]"*) pass "somebody who does anything to a film that three decode" ;;
    *) fail "somebody who does anything to a film that three decode" "$(printf '%s\n' "$fi_out" | tail -n 25 | cut -c 1-1500)" ;;
esac
fi_out=$(env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts OMG_FILMS_LARGE=1 HOME="$FI_W/home" "$FI_W/films_test" "$FI_W/files" --engine 9 $([ -n "$QUICK" ] && echo 60 || echo 300) 2>&1 | tr -d '\r')
case "$fi_out" in
    "PASS [films]"*) pass "the same with pictures that lie in shared memory" ;;
    *) fail "the same with pictures that lie in shared memory" "$(printf '%s\n' "$fi_out" | tail -n 25 | cut -c 1-1500)" ;;
esac

if [ "$(omg_default_target)" != linux-x64 ]; then
    echo "  (the program on a desktop is not run here: that needs Linux on x86-64)"
    return 0 2>/dev/null || exit 0
fi

section "Film player: on the desktop"

for prog in tools/apps/films/films.omg tools/desktop/sound/soundd.omg tools/desktop/server/server.omg; do
    "$OMG_NATIVE" --build "$prog" "$FI_W/$(basename "$prog" .omg)" >/dev/null 2>&1 || fail "$(basename "$prog") builds"
done
"$FI_W/soundd" --socket "$FI_W/sound" --out "$FI_W/heard.wav" > "$FI_W/sound.log" 2>&1 &
fi_sound=$!
for _ in $(seq 100); do
    grep -q listening "$FI_W/sound.log" 2>/dev/null && break
    sleep 0.02
done
# The last picture is C8C8C8. In the window it is in the middle, and later in
# the corner of the screen too, which the window did not cover. The player
# leaves full screen at the end, which can be later than the last picture.
cat > "$FI_W/films.script" <<END
run $FI_W/films $REPO_ROOT/tests/films/film.mkv
wait A small film - Films
until pixel 512 300 C8C8C8
until file $FI_W/said-films slider "Place in the film" = 0:03
until file $FI_W/said-films button "Play"
key f
until pixel 5 600 C8C8C8
key escape
until pixel 5 600 3B6EA5
key space
until file $FI_W/said-films button "Pause"
until pixel 512 300 C8C8C8
until file $FI_W/said-films slider "Place in the film" = 0:03
until file $FI_W/said-films button "Play"
key alt+f4
gone A small film - Films
run $FI_W/films $REPO_ROOT/tests/films/films_test.omg
wait Films
key q
gone Films
echo done
quit
END
assert_eq "a film from the beginning to the end, all of the screen, once more, and closed" "done" "$(
    env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts HOME="$FI_W/home" XDG_RUNTIME_DIR="$FI_W/run" PULSE_SERVER="unix:$FI_W/sound" \
        OMG_FILMS_STATE="$FI_W/state" OMG_OUTLINE="$FI_W/said" "$FI_W/server" --script "$FI_W/films.script" 2>&1 | grep -v '^DISPLAY=')"
assert_eq "no process is left" "" "$(pgrep -f -- "$FI_W/films ")"
kill $fi_sound
wait $fi_sound 2>/dev/null
# 24,000 samples that go up by one, at 8,000 a second: at 48,000 a second they
# are six times as many.
assert_eq "its sound comes out of the sound server, twice" "2 times all of it" "$("$FI_W/films_test" --heard "$FI_W/heard.wav" 2>&1)"
