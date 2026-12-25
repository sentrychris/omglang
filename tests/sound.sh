#!/bin/bash
# tests/sound.sh: the sound server (tools/desktop/sound).
#
# The mixer is tested as a program of its own, on every back end. The
# server is run for real, with programs that play through the audio_
# builtins, and "plays" into sound files, so that every sample can be
# looked at. It listens on a socket in $TMPDIR_TEST and never touches
# the sound of whoever runs the tests.
#
# The builtins and the socket need Linux and machine code; elsewhere only
# the mixer is tested.

set -u
source "$(dirname "$0")/lib.sh" 2>/dev/null || source "tests/lib.sh"
require_native_toolchain

SOUND="$REPO_ROOT/tools/desktop/sound"
WORK="$TMPDIR_TEST/sound"
mkdir -p "$WORK"

section "Sound: the mixer on its own"

mixer_want="looked at 69 things"
"$OMG_NATIVE" --build "$REPO_ROOT/tests/sound/mixer.omg" "$WORK/mixer" >/dev/null 2>&1
assert_eq "sums, volumes, other rates, packets (built)" "$mixer_want" "$("$WORK/mixer" 2>&1 | tr -d '\r')"
# These two take seconds: a C compiler, and numbers in JavaScript. They
# run beside the rest and are looked at at the end.
p_c="" p_js=""
if [ -n "$(omg_c_compiler)" ]; then
    { "$OMG_NATIVE" --build "$REPO_ROOT/tests/sound/mixer.omg" "$WORK/mixer-c" --target c >/dev/null 2>&1
      "$WORK/mixer-c"; } > "$WORK/mixer-c.txt" 2>&1 &
    p_c=$!
fi
if command -v node >/dev/null 2>&1; then
    { "$OMG_NATIVE" --emit-js "$REPO_ROOT/tests/sound/mixer.omg" "$WORK/mixer.js" >/dev/null 2>&1
      node "$WORK/mixer.js"; } > "$WORK/mixer-js.txt" 2>&1 &
    p_js=$!
fi
mixer_elsewhere() {
    section "Sound: the mixer on the other back ends"
    if [ -n "$p_c" ]; then
        wait $p_c
        assert_eq "sums, volumes, other rates, packets (through C)" "$mixer_want" "$(tr -d '\r' < "$WORK/mixer-c.txt")"
    fi
    if [ -n "$p_js" ]; then
        wait $p_js
        assert_eq "sums, volumes, other rates, packets (as JavaScript)" "$mixer_want" "$(tr -d '\r' < "$WORK/mixer-js.txt")"
    fi
}

if [ "$(omg_default_target)" != "linux-x64" ]; then
    echo "  (the server is not run here: that needs Linux on x86-64)"
    mixer_elsewhere
    return 0 2>/dev/null || exit 0
fi

section "Sound: the server, and programs that play"

for prog in "$SOUND/soundd.omg" "$SOUND/volume.omg" tests/sound/pattern.omg tests/sound/rude.omg tests/video/audio-play.omg; do
    "$OMG_NATIVE" --build "$prog" "$WORK/$(basename "$prog" .omg)" >/dev/null 2>&1 \
        || fail "$(basename "$prog") builds"
done

# start_sound NAME [options]: a server at $WORK/NAME.sock that says what
# it has to say in NAME.log. Sets $server to its process.
servers=""
start_sound() {
    local name="$1" log="$WORK/${1##*/}.log"
    shift
    "$WORK/soundd" --socket "$WORK/$name.sock" "$@" > "$log" 2>&1 &
    server=$!
    servers="$servers $server"
    for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25; do
        grep -q listening "$log" 2>/dev/null && return
        sleep 0.02
    done
}
# stop_sound PID: end it the way a system does, and wait: its file is
# complete then. Sets $code to the exit code.
stop_sound() {
    kill "$1" 2>/dev/null
    wait "$1" 2>/dev/null
    code=$?
}
# at NAME COMMAND...: run a program that plays to that server.
at() { env PULSE_SERVER="unix:$WORK/$1.sock" "${@:2}"; }
# start_at NAME FILE COMMAND...: the same beside everything else, with
# what it says in FILE. Sets $! to the program itself, so that it can be
# killed.
start_at() { PULSE_SERVER="unix:$WORK/$1.sock" "${@:3}" > "$WORK/$2" 2>&1 & }

# Each of these takes a second or two of sound, so they run at the same
# time, each against a server of its own.

# the checks of tests/video.sh, on the VM and built
start_sound vm --out none
start_at vm vm.txt "$OMG_NATIVE" --vm "$REPO_ROOT/tests/video/audio-play.omg"
p_vm=$!
start_sound built --out none
start_at built built.txt "$WORK/audio-play"
p_built=$!

# two programs at once, one starting later and ending sooner
start_sound two --out "$WORK/two.wav"
s_two=$server
start_at two two-low.txt "$WORK/pattern" play low 60000
p_low=$!
(sleep 0.2; at two "$WORK/pattern" play high 24000) > "$WORK/two-high.txt" 2>&1 &
p_high=$!

# one of two is killed in the middle of a sound
start_sound killed --out "$WORK/killed.wav"
s_killed=$server
start_at killed killed-low.txt "$WORK/pattern" play low 60000
p_klow=$!
start_at killed killed-high.txt "$WORK/pattern" play high 96000
p_khigh=$!

# one server that plays through another
start_sound second --out "$WORK/chain.wav"
s_second=$server
start_at second first.log "$WORK/soundd" --socket "$WORK/first.sock" --out play --lead 400
s_first=$!
servers="$servers $s_first"

# programs that behave badly, beside one that does not
start_sound rude --out none
s_rude=$server
start_at rude rude-low.txt "$WORK/pattern" play low 60000
p_rlow=$!
"$WORK/rude" manners "$WORK/rude.sock" > "$WORK/manners.txt" 2>&1 &
p_manners=$!

sleep 0.4
start_at first chain.txt "$WORK/pattern" play high 36000
p_chain=$!
kill -9 $p_khigh
wait $p_khigh 2>/dev/null
sleep 0.1
assert_eq "a killed program is off the list, the other still on it" \
    $'all\t100 %\t\nN\t100 %\tpattern' "$(at killed "$WORK/volume" 2>&1 | sed 's/^[0-9]*\t/N\t/')"

wait $p_manners
assert_eq "what programs get that behave badly" "$(cat "$REPO_ROOT/tests/sound/manners.want")" \
    "$(cat "$WORK/manners.txt")"
assert_eq "3,000 damaged conversations" "most were answered: true, few cut off early: true" \
    "$("$WORK/rude" fuzz "$WORK/rude.sock" 3000 "${OMG_FUZZ_SEED:-1}" 2>&1)"
wait $p_rlow
assert_eq "a program playing beside all that loses nothing" \
    "low: 60000 written, 60000 heard" "$(cat "$WORK/rude-low.txt")"
assert_contains "the server is still there" "all" "$(at rude "$WORK/volume" 2>&1)"
stop_sound $s_rude
assert_eq "it ends when told to" "0" "$code"
assert_eq "and had nothing to report" "soundd: listening at $WORK/rude.sock" "$(cat "$WORK/rude.log")"

wait $p_low $p_high
stop_sound $s_two
assert_eq "two programs at once are both heard" "low: 60000 written, 60000 heard
high: 24000 written, 24000 heard" "$(cat "$WORK/two-low.txt" "$WORK/two-high.txt")"
assert_eq "every sample of both is in the sum" "low 60000, high 24000" "$("$WORK/pattern" find "$WORK/two.wav" 2>&1)"

wait $p_klow
stop_sound $s_killed
assert_eq "a program that is killed does not disturb the other" "low 60000" \
    "$("$WORK/pattern" find "$WORK/killed.wav" 2>&1 | sed 's/, high [1-9][0-9]*$//')"

wait $p_chain
stop_sound $s_first
stop_sound $s_second
assert_eq "one server plays through another, sample for sample" "high: 36000 written, 36000 heard
low 0, high 36000" "$(cat "$WORK/chain.txt"; "$WORK/pattern" find "$WORK/chain.wav" 2>&1)"

wait $p_vm $p_built
audio_play_want=$(cat "$REPO_ROOT/tests/video/audio-play.want")
assert_eq "sound is written, counted, held and let go (interpreted)" "$audio_play_want" "$(cat "$WORK/vm.txt")"
assert_eq "sound is written, counted, held and let go (built)" "$audio_play_want" "$(cat "$WORK/built.txt")"

section "Sound: volumes"

start_at built loud.txt "$WORK/pattern" play low 96000
p_low=$!
sleep 0.2
id=$(at built "$WORK/volume" 2>&1 | sed -n '2s/\t.*//p')
at built "$WORK/volume" 80 && at built "$WORK/volume" -30 && at built "$WORK/volume" "$id" 25 && at built "$WORK/volume" "$id" +5
assert_eq "for all and for one" $'all\t50 %\t\n'"$id"$'\t30 %\tpattern' "$(at built "$WORK/volume" 2>&1)"
at built "$WORK/volume" mute && at built "$WORK/volume" "$id" mute
assert_eq "muted" $'all\tmuted\t\n'"$id"$'\tmuted\tpattern' "$(at built "$WORK/volume" 2>&1)"
at built "$WORK/volume" unmute
assert_eq "a program that is not there" "volume: there is no such program" "$(at built "$WORK/volume" 9999 50 2>&1)"
assert_eq "a number that is none" "volume: there is no such program" "$(at built "$WORK/volume" -1 50 2>&1)"
assert_eq "no server" "volume: no sound server answers at $WORK/nobody" \
    "$(PULSE_SERVER="$WORK/nobody" "$WORK/volume" 2>&1)"

# PulseAudio's own tools, where they are installed: they know the
# protocol from its other end.
if command -v pactl >/dev/null 2>&1; then
    assert_contains "PulseAudio's pactl knows us" "Server Name: OMG sound server" "$(at built pactl info 2>&1)"
    at built pactl set-sink-input-volume "$id" 60% 2>/dev/null
    at built pactl set-sink-input-mute "$id" 0 2>/dev/null
    at built pactl set-sink-volume omg 90% 2>/dev/null
    at built pactl set-sink-volume omg 90% 45% 2>/dev/null
    at built "$WORK/volume" 60
    assert_contains "left and right keep their distance" "39322 /  60%" "$(at built pactl get-sink-volume omg 2>&1 | head -1)"
    assert_contains "and the other side" "19661 /  30%" "$(at built pactl get-sink-volume omg 2>&1 | head -1)"
    at built pactl set-sink-volume omg 90% 2>/dev/null
    assert_eq "pactl sets our volumes" $'all\t90 %\t\n'"$id"$'\t60 %\tpattern' "$(at built "$WORK/volume" 2>&1)"
else
    echo "  (pactl checks skipped: PulseAudio's tools are not installed)"
fi
kill $p_low 2>/dev/null
wait $p_low 2>/dev/null

section "Sound: the command"

assert_eq "only the owner may open the socket" "srw-------" "$(ls -l "$WORK/built.sock" | cut -c1-10)"
assert_contains "a second server on the same socket says so" "soundd: cannot listen at $WORK/built.sock" \
    "$("$WORK/soundd" --socket "$WORK/built.sock" 2>&1)"
assert_eq "a place that cannot be written to" "soundd: cannot play to $WORK/no/such.wav" \
    "$("$WORK/soundd" --socket "$WORK/x.sock" --out "$WORK/no/such.wav" 2>&1 | cut -d: -f1,2)"
assert_eq "an option that is none" "soundd: what is --loud? See soundd --help" "$("$WORK/soundd" --loud 2>&1)"
# as somebody might clean up a folder
start_sound lost --out "$WORK/lost.wav" --volume 200
at lost "$WORK/volume" +10
assert_eq "louder is never softer" $'all\t200 %\t' "$(at lost "$WORK/volume" 2>&1)"
at lost "$WORK/pattern" play low 4800 >/dev/null 2>&1
rm "$WORK/lost.sock"
stop_sound $server
assert_eq "it ends well when its socket is gone" "0, soundd: listening at $WORK/lost.sock" "$code, $(cat "$WORK/lost.log")"
start_sound folder/new/deep
assert_eq "it makes the folder for its socket, for the owner alone" "drwx------" \
    "$(ls -ld "$WORK/folder/new" | cut -c1-10)"
stop_sound $server
[ ! -e "$WORK/folder/new/deep.sock" ] && pass "and takes the socket away at the end" \
    || fail "and takes the socket away at the end"

kill $servers 2>/dev/null
wait $servers 2>/dev/null

mixer_elsewhere
