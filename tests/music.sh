#!/bin/bash
# The music player, tools/apps/music.
#
# tests/music/music_test.omg does most of it, without a window and without
# a loudspeaker (tests/music/README.md). Then the program itself: the
# process that plays, against the sound server, which writes down what it
# hears; and its window on a display.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

MU_W="$TMPDIR_TEST/music"
mkdir -p "$MU_W/files" "$MU_W/songs" "$MU_W/home/Music"

section "Music player (tools/apps/music)"

if build_for_test tests/music/music_test.omg "$MU_W/music_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi
# Only the fonts that come with OMG, and nobody's own scale, theme or music.
mu_out=$(env -u OMG_SCALE -u OMG_THEME OMG_LANGUAGES=tools/lang/data OMG_FONTS=tools/draw/fonts HOME="$MU_W/home" "$MU_W/music_test" "$MU_W/files" $QUICK 2>&1 | tr -d '\r')
mu_summary=$(printf '%s\n' "$mu_out" | sed -n 's/^PASS \[music\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$mu_summary" ]; then
    pass "lists, library, playing, the window and random users: $mu_summary checks"
else
    fail "lists, library, playing, the window and random users" "$(printf '%s\n' "$mu_out" | tail -n 25)"
fi
mu_out=$(env -u OMG_SCALE -u OMG_THEME OMG_LANGUAGE=ar OMG_LANGUAGES=tools/lang/data OMG_FONTS=tools/draw/fonts HOME="$MU_W/home" "$MU_W/music_test" "$MU_W/arabic" --random 11 300 2>&1 | tr -d '\r')
case $mu_out in
    "PASS [music]"*) pass "a random user in Arabic, in a window from right to left" ;;
    *) fail "a random user in Arabic, in a window from right to left" "$(printf '%s\n' "$mu_out" | tail -n 25)" ;;
esac

if [ "$(omg_default_target)" != linux-x64 ]; then
    echo "  (the process that plays is not run here: that needs Linux on x86-64)"
    return 0 2>/dev/null || exit 0
fi

section "Music player: the process that plays"

for prog in tools/apps/music/music.omg tools/desktop/sound/soundd.omg tests/sound/pattern.omg; do
    "$OMG_NATIVE" --build "$prog" "$MU_W/$(basename "$prog" .omg)" >/dev/null 2>&1 || fail "$(basename "$prog") builds"
done
"$OMG_NATIVE" --build tests/music/pattern.omg "$MU_W/parts" >/dev/null 2>&1 || fail "music/pattern.omg builds"
assert_eq "a pattern in three files" 60000 "$("$MU_W/parts" "$MU_W/songs" 17000 300 42700)"

# start_mu_sound NAME [options]: a sound server. Sets $mu_server.
start_mu_sound() {
    "$MU_W/soundd" --socket "$MU_W/$1.sound" "${@:2}" > "$MU_W/$1.log" 2>&1 &
    mu_server=$!
    for _ in $(seq 100); do
        grep -q listening "$MU_W/$1.log" 2>/dev/null && return
        sleep 0.02
    done
}
# mu NAME ARGUMENTS...: the program, with a player, a memory and a sound
# server of that name.
mu() {
    env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts HOME="$MU_W/home" PULSE_SERVER="unix:$MU_W/$1.sound" \
        OMG_MUSIC_STATE="$MU_W/$1.state" OMG_MUSIC_SOCKET="$MU_W/$1.player" "$MU_W/music" "${@:2}" 2>&1
}
# mu_until NAME PATTERN: wait until --status says something like this, at
# most ten seconds, and print it.
mu_until() {
    local said=""
    for _ in $(seq 100); do
        said=$(mu "$1" --status)
        [[ "$said" == $2 ]] && break
        sleep 0.1
    done
    printf '%s\n' "$said"
}
# The process that plays for NAME.
mu_player() { pgrep -f -x -- "$MU_W/music --player $MU_W/$1.player"; }

# as one piece, although one of the files is not there
start_mu_sound one --out "$MU_W/one.wav"
s_one=$mu_server
assert_eq "nothing was ever played" "nothing" "$(mu one --status)"
mu one --play "$MU_W/songs/1.wav" "$MU_W/songs/none.wav" "$MU_W/songs/2.wav" "$MU_W/songs/3.wav"
p_one=$(mu_player one)

# orders from outside
start_mu_sound two --out none
s_two=$mu_server
mu two --play "$MU_W/songs"
assert_eq "a folder is played" "playing 1/3 0:00 Pattern - Part 1" "$(mu_until two 'playing*')"
mu two --pause
mu two --next
assert_eq "held, and the next one" "paused 2/3 0:00 Pattern - Part 2" "$(mu two --status)"
sleep 1.2
assert_eq "only one process plays" 1 "$(mu_player two | wc -l)"
kill -9 "$(mu_player two)"
assert_eq "a player that is killed: the next one goes on from there" "paused" "$(mu_until two 'paused*' | cut -d' ' -f1)"
mu two --toggle
assert_eq "and plays" "playing" "$(mu_until two 'playing*' | cut -d' ' -f1)"
kill -STOP $s_two
sleep 4
kill -CONT $s_two
assert_eq "it goes on when the sound server has stood still" "playing" "$(mu_until two 'playing*' | cut -d' ' -f1)"
kill "$(mu_player two)"
sleep 0.3
assert_eq "one that is ended in a friendly way takes its socket with it" "" "$(ls "$MU_W" | grep -x two.player)"
assert_eq "an order that nobody knows" "omg-music: what is --louder2? See omg-music --help" "$(mu two --louder2)"

for _ in $(seq 100); do kill -0 "$p_one" 2>/dev/null || break; sleep 0.1; done
assert_eq "a player that has nothing to do ends" "ended" "$(kill -0 "$p_one" 2>/dev/null && echo "still there" || echo ended)"
kill $s_one $s_two
wait $s_one $s_two 2>/dev/null
assert_eq "every sample of three songs, in one piece" "low 60000, high 0" "$("$MU_W/pattern" find "$MU_W/one.wav")"

# One window is enough: whoever starts the program again gets the one that
# is open, before all others.
"$OMG_NATIVE" --build tools/desktop/server/server.omg "$MU_W/omg-desktop" >/dev/null 2>&1 || fail "the window server builds"
"$OMG_NATIVE" --build tests/desktop/echo.omg "$MU_W/echo" >/dev/null 2>&1 || fail "echo builds"
mkdir -p "$MU_W/run"
cat > "$MU_W/front.script" <<END
run $MU_W/music
wait Music
run $MU_W/echo Echo 300 200 66AA88 $MU_W/echoed
wait Echo
until front Echo
run $MU_W/music
until front Music
windows
quit
END
assert_eq "the window that is open comes to the front" "Music Echo" "$(
    env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts HOME="$MU_W/home" XDG_RUNTIME_DIR="$MU_W/run" PULSE_SERVER="unix:$MU_W/none" \
        OMG_MUSIC_STATE="$MU_W/front.state" OMG_MUSIC_SOCKET="$MU_W/front.player" "$MU_W/omg-desktop" --script "$MU_W/front.script" 2>&1 |
        grep -oE 'Music|Echo' | xargs)"

# The program itself: does it open its window, play, and take what a
# second one is given?
mu_window() {
    local pid out
    start_mu_sound window --out none
    mu window "$MU_W/songs/3.wav" > "$MU_W/out.txt" 2>&1 &
    pid=$!
    assert_eq "a window that plays what it is given" "playing 1/1 0:00 Pattern - Part 3" "$(mu_until window 'playing*')"
    mu window "$MU_W/songs/1.wav" "$MU_W/songs/2.wav"
    out=$(mu_until window 'playing*Part 1')
    assert_eq "a second one hands over what it was given, and ends" "playing 1/2 Pattern - Part 1" "$(echo "$out" | sed 's/ 0:0[0-9]//')"
    out=$(kill -0 $pid 2>/dev/null && echo running; cat "$MU_W/out.txt")
    assert_eq "the first one stays" "running" "$out"
    pkill -f -x -- "$MU_W/music $MU_W/songs/3.wav"
    wait $pid 2>/dev/null
    sleep 0.2
    kill $(mu_player window) $mu_server 2>/dev/null
    wait $mu_server 2>/dev/null
}
with_display mu_window
