#!/bin/bash
# The program that plays Game Boy games, tools/apps/gameboy.
#
# tests/gameboy/gameboy_test.omg does most of it, without a window and
# without a loudspeaker (tests/gameboy/README.md). Then the program itself
# on the desktop's window server, with the sound server and the file
# manager. The emulators have suites of their own, gb and gba.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

GP_W="$TMPDIR_TEST/gameboy"
mkdir -p "$GP_W/files" "$GP_W/games" "$GP_W/home"

section "Game Boy games in a window (tools/apps/gameboy)"

if build_for_test tests/gameboy/gameboy_test.omg "$GP_W/gameboy_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi
# Only the fonts that come with OMG, and nobody's own scale, theme or games.
gp_out=$(env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts HOME="$GP_W/home" "$GP_W/gameboy_test" "$GP_W/files" $QUICK 2>&1 | tr -d '\r')
gp_summary=$(printf '%s\n' "$gp_out" | sed -n 's/^PASS \[gameboy\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$gp_summary" ]; then
    pass "patches, saves, time and sound, the window and a random user: $gp_summary checks"
else
    fail "patches, saves, time and sound, the window and a random user" "$(printf '%s\n' "$gp_out" | tail -n 25)"
fi

if [ "$(omg_default_target)" != linux-x64 ]; then
    echo "  (the program itself is not run here: the window server needs Linux on x86-64)"
    return 0 2>/dev/null || exit 0
fi

section "Game Boy games: the program on the desktop"

gp_pids=""
for prog in tools/apps/gameboy/gameboy.omg tools/apps/files/files.omg tools/desktop/server/server.omg tools/desktop/sound/soundd.omg; do
    "$OMG_NATIVE" --build "$prog" "$GP_W/omg-$(basename "$prog" .omg)" >/dev/null 2>&1 &
    gp_pids="$gp_pids $!"
done
wait $gp_pids
"$GP_W/gameboy_test" "$GP_W/games" --games
"$GP_W/omg-soundd" --socket "$GP_W/sound" --out "$GP_W/heard.wav" > "$GP_W/sound.log" 2>&1 &
gp_sound=$!
for _ in $(seq 100); do
    grep -q listening "$GP_W/sound.log" 2>/dev/null && break
    sleep 0.02
done
sed -e "s|PROGRAM|$GP_W/omg-gameboy|" -e "s|FILES|$GP_W/omg-files|" -e "s|STATE|$GP_W/state|" -e "s|GAMES|$GP_W/games|" tests/gameboy/play.script > "$GP_W/play.script"
assert_eq "keys, the whole screen, a state, the list, and a game from the file manager" "keys: seen
3B6EA5
full: seen
list: seen
from the file manager: seen
Other - OMG Boy front" "$(
    env -u OMG_SCALE -u OMG_THEME -u DISPLAY OMG_FONTS="$REPO_ROOT/tools/draw/fonts" HOME="$GP_W/home" XDG_RUNTIME_DIR="$GP_W" PULSE_SERVER="unix:$GP_W/sound" \
        OMG_GAMEBOY_STATE="$GP_W/state" "$GP_W/omg-server" --size 1280x800 --script "$GP_W/play.script" 2>&1 |
        grep -v '^DISPLAY=' | sed -n -e 's/: [0-9]*x[0-9]* at [0-9,]* front$/ front/' -e '/ - Files: /!p')"
sed -e "s|PROGRAM|$GP_W/omg-gameboy|" -e "s|GAMES|$GP_W/games|" tests/gameboy/two.script > "$GP_W/two.script"
assert_eq "two players in two windows, joined by a cable" "two windows: seen
the first one heard by the second: seen
the keys of both in the first window: seen
without the second one: seen" "$(
    env -u OMG_SCALE -u OMG_THEME -u DISPLAY OMG_FONTS="$REPO_ROOT/tools/draw/fonts" HOME="$GP_W/home" XDG_RUNTIME_DIR="$GP_W" PULSE_SERVER="unix:$GP_W/sound" \
        OMG_GAMEBOY_STATE="$GP_W/state-two" "$GP_W/omg-server" --size 1500x800 --script "$GP_W/two.script" 2>&1 |
        grep -v '^DISPLAY=')"
kill $gp_sound
wait $gp_sound 2>/dev/null
# the button A went down twice, and a new memory has 255 in it
assert_eq "what the game has saved is beside it" "8192 1" "$(wc -c < "$GP_W/games/Puzzle.sav" | tr -d ' ') $(od -An -tu1 -j 2 -N 1 "$GP_W/games/Puzzle.sav" | tr -d ' ')"
assert_eq "where it was left, and the state" "1.png 1.state last.png last.state" "$(ls "$GP_W"/state/games/06b0e1fc-32768 | xargs)"
# on a busy machine it may stop for a moment, so only whether it was there
gp_heard=$("$GP_W/gameboy_test" "$GP_W" --heard "$GP_W/heard.wav")
case "$gp_heard" in
    [1-9]*" turns in a second") pass "its sound was heard" ;;
    *) fail "its sound was heard" "$gp_heard" ;;
esac
