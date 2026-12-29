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

if ! omg_linux; then
    echo "  (the server is not run here: that needs machine code for Linux)"
    mixer_elsewhere
    return 0 2>/dev/null || exit 0
fi

section "Sound: the server, and programs that play"

for prog in "$SOUND/soundd.omg" "$SOUND/volume.omg" "$SOUND/record.omg" tests/sound/pattern.omg tests/sound/rude.omg tests/video/audio-play.omg; do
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

section "Sound: cards that come and go"

# Pretended ones: a directory with /proc/asound/cards in it as OMG OS has it, and a file in
# the place of each /dev/dsp, where everything is that was played on it.
CARDS="$WORK/cards"

# card_in NUMBER DRIVER NAME, card_out NUMBER: plug one in, or pull it out
card_in() {
    rm -f "$CARDS/dev/dsp${1#0}"
    if [ "$3" = "Broken" ]; then ln -s /dev/full "$CARDS/dev/dsp${1#0}"; else : > "$CARDS/dev/dsp${1#0}"; fi
    { grep -v "^ $1 \[" "$CARDS/list" | grep -v "^ *$1 Hz"
      printf ' %s [%-15s]: %s - %s\n                      %s Hz, 16 bits, 2 channels\n' "$1" "${2%%-*}" "$2" "$3" "$1"; } > "$CARDS/list.new"
    mv "$CARDS/list.new" "$CARDS/list"
    cp "$CARDS/list" "$CARDS/proc/asound/new" && mv "$CARDS/proc/asound/new" "$CARDS/proc/asound/cards"
}
card_out() {
    grep -v "^ $1 \[" "$CARDS/list" | grep -v "^ *$1 Hz" > "$CARDS/list.new"
    mv "$CARDS/list.new" "$CARDS/list"
    cp "$CARDS/list" "$CARDS/proc/asound/new" && mv "$CARDS/proc/asound/new" "$CARDS/proc/asound/cards"
}
# the cards as the server has them, once it plays on this one; it looks once a second
cards_when() {
    local i now=""
    for ((i = 0; i < 100; i++)); do
        now=$(at cards "$WORK/volume" cards 2>&1)
        case "$now" in *"* $1"*) break ;; esac
        sleep 0.05
    done
    printf '%s\n' "$now"
}
start_cards() { start_sound cards --out "cards:$CARDS" --state "$CARDS/state" "$@"; }

mkdir -p "$CARDS/dev" "$CARDS/proc/asound"
: > "$CARDS/list"
card_out 0
start_cards --volume 80
assert_eq "without a card there is a server, too" "No sound card" "$(at cards "$WORK/volume" cards)"
assert_eq "and what is played is heard by nobody" "low: 4800 written, 4800 heard" "$(at cards "$WORK/pattern" play low 4800)"
assert_eq "its volume cannot be set" "volume: there is no such program" "$(at cards "$WORK/volume" 50 2>&1)"
card_in 0 HDA-Intel "HD Audio"
assert_eq "one that comes plays" $'* built-in-hd-audio\t80 %\tBuilt-in sound' "$(cards_when built-in)"
at cards "$WORK/volume" 100

start_at cards moves.txt "$WORK/pattern" play low 240000
p_low=$!
sleep 0.3
card_in 1 USB-Audio "Test Headset"
assert_eq "one that is plugged in plays, and no louder than at half" \
    $'  built-in-hd-audio\t100 %\tBuilt-in sound\n* test-headset\t50 %\tTest Headset' "$(cards_when test-headset)"
at cards "$WORK/volume" 100
cp "$CARDS/dev/dsp" "$WORK/moves.1"
sleep 0.3
card_out 1
assert_eq "when it is pulled out, the built-in one goes on" $'* built-in-hd-audio\t100 %\tBuilt-in sound' "$(cards_when built-in)"
cp "$CARDS/dev/dsp1" "$WORK/moves.2"
card_in 1 USB-Audio "Broken"
sleep 1.2
assert_contains "one that takes nothing is left again" "* built-in-hd-audio" "$(cards_when built-in)"
card_out 1
wait $p_low
assert_eq "the program does not notice any of that" "low: 240000 written, 240000 heard" "$(cat "$WORK/moves.txt")"
[ -s "$WORK/moves.1" ] && [ -s "$WORK/moves.2" ] && pass "both have played" || fail "both have played" "$(ls -l "$WORK"/moves.*)"

at cards "$WORK/volume" mute
card_in 1 USB-Audio "Another Headset"
assert_eq "who has muted the sound does not hear it because of a new card" \
    $'  built-in-hd-audio\tmuted\tBuilt-in sound\n* another-headset\tmuted\tAnother Headset' "$(cards_when another)"
card_in 2 USB-Audio "Test Headset"
sleep 1.2
assert_eq "one that was here before has the volume that it had, but comes after the newer one" \
    $'  built-in-hd-audio\tmuted\tBuilt-in sound\n* another-headset\tmuted\tAnother Headset\n  test-headset\t100 %\tTest Headset' "$(cards_when another)"
at cards "$WORK/volume" card "Test Headset"
assert_eq "until somebody chooses it" "* test-headset" "$(cards_when test-headset | grep '^\*' | cut -f1)"
assert_eq "a card that is not there" "volume: no card is called Nothing" "$(at cards "$WORK/volume" card Nothing 2>&1)"
at cards "$WORK/volume" 35
if command -v pactl >/dev/null 2>&1; then
    assert_eq "PulseAudio's pactl sees the cards, and chooses one" "built-in-hd-audio another-headset test-headset, another-headset" \
        "$(at cards pactl list short sinks 2>&1 | cut -f2 | paste -sd ' '), $(at cards pactl set-default-sink another-headset 2>&1; at cards pactl get-default-sink 2>&1)"
    at cards pactl set-default-sink test-headset
fi
stop_sound $server
assert_contains "the server had nothing to complain about but the broken one" "soundd: playing on Test Headset" "$(cat "$WORK/cards.log")"

start_cards
assert_eq "all of this is still so when it starts again" \
    $'  built-in-hd-audio\tmuted\tBuilt-in sound\n  another-headset\tmuted\tAnother Headset\n* test-headset\t35 %\tTest Headset' \
    "$(cards_when test-headset)"
card_out 1

# From one to the other and back while something plays: each sample is on one of them.
at cards "$WORK/volume" 100
at cards "$WORK/volume" card built-in-hd-audio
at cards "$WORK/volume" unmute
at cards "$WORK/pattern" play low 2400 > /dev/null          # the volume gets there by and by
at cards "$WORK/volume" card test-headset
at cards "$WORK/volume" card built-in-hd-audio
start_at cards moves.txt "$WORK/pattern" play low 72000
p_low=$!
sleep 0.3
at cards "$WORK/volume" card test-headset
cp "$CARDS/dev/dsp" "$WORK/moves.1"
sleep 0.4
at cards "$WORK/volume" card built-in-hd-audio
cp "$CARDS/dev/dsp2" "$WORK/moves.2"
wait $p_low
at cards "$WORK/volume" card test-headset
{ head -c 44 /dev/zero; cat "$WORK/moves.1" "$WORK/moves.2" "$CARDS/dev/dsp"; } > "$WORK/moves.wav"
assert_eq "no sample is lost when a person chooses another card" "low: 72000 written, 72000 heard, low 72000, high 0" \
    "$(cat "$WORK/moves.txt"), $("$WORK/pattern" find "$WORK/moves.wav" 2>&1)"
at cards "$WORK/volume" mute
card_out 2
assert_contains "a muted sound stays muted when its card is gone" $'* built-in-hd-audio\tmuted' "$(cards_when built-in)"
stop_sound $server
echo '{"cards": [{"key": 7}]}' > "$CARDS/state"
start_cards
assert_contains "a file that makes no sense is no reason to be silent" $'* built-in-hd-audio\t100 %' "$(cards_when built-in)"
assert_contains "and it says so" "soundd: $CARDS/state makes no sense, so the volumes are new" "$(cat "$WORK/cards.log")"
stop_sound $server

rm "$CARDS/state"
card_out 0
start_cards
played() { grep 'playing on\|no sound card' "$WORK/cards.log" | sed 's/^soundd: //' | tail -n "$1" | paste -sd ,; }
card_in 0 USB-Audio "Twin"
assert_eq "what somebody may have on their ears is not loud, also when it is the first card of all" \
    $'* twin\t50 %\tTwin' "$(cards_when twin)"
card_in 1 USB-Audio "Twin"
cards_when twin-2 > /dev/null
card_in 2 HDA-Intel "HD Audio"
cards_when built-in > /dev/null
at cards "$WORK/volume" 100
at cards "$WORK/volume" card twin-2
at cards "$WORK/volume" 30
card_out 0
sleep 1.2
assert_eq "when one of two of the same kind is pulled out, the other one plays on" \
    $'* twin-2\t30 %\tTwin (2)\n  built-in-hd-audio\t100 %\tBuilt-in sound; playing on Built-in sound,playing on Twin (2)' \
    "$(at cards "$WORK/volume" cards); $(played 2)"
: > "$CARDS/dev/dsp3"
sed 's/^ 1 \[/ 3 [/' "$CARDS/list" > "$CARDS/list.new" && mv "$CARDS/list.new" "$CARDS/list"
cp "$CARDS/list" "$CARDS/proc/asound/new" && mv "$CARDS/proc/asound/new" "$CARDS/proc/asound/cards"
sleep 1.2
assert_eq "a loose plug does not send the sound to the loudspeakers" \
    $'  built-in-hd-audio\t100 %\tBuilt-in sound\n* twin-2\t30 %\tTwin (2); playing on Twin (2),playing on Twin (2)' \
    "$(at cards "$WORK/volume" cards); $(played 2)"
at cards "$WORK/volume" mute
card_out 3
: > "$CARDS/proc/asound/cards"
sleep 1.2
card_in 2 HDA-Intel "HD Audio"
assert_eq "a muted sound stays muted, also when there was no card for a while" \
    $'* built-in-hd-audio\tmuted\tBuilt-in sound; there is no sound card,playing on Built-in sound' "$(cards_when built-in); $(played 2)"
at cards "$WORK/volume" unmute
card_in 3 USB-Audio "Twin"
cards_when twin-2 > /dev/null
stop_sound $server
card_out 3
start_cards
assert_eq "also when it was pulled out while the server did not run" $'* built-in-hd-audio\tmuted\tBuilt-in sound' "$(cards_when built-in)"
stop_sound $server

section "Sound: microphones"

# A pretended one is a file that counts, 48,000 moments a second. With the clock of the
# server, that is exactly what a recording must have.
MICS="$WORK/mics"
mkdir -p "$MICS/dev" "$MICS/proc/asound" "$MICS/run/login"
: > "$MICS/dev/dsp"
: > "$MICS/dev/dsp1"
: > "$MICS/dev/dsp2"
"$WORK/pattern" counting "$MICS/dev/dsp1.mic" 4000000
cp "$MICS/dev/dsp1.mic" "$MICS/dev/dsp2.mic"

# mics_are LINE...: which cards there are, two lines for each
mics_are() {
    local i
    for ((i = 1; i < $#; i += 2)); do printf ' %s\n                      %s\n' "${!i}" "${@:i+1:1}"; done > "$MICS/proc/asound/new"
    mv "$MICS/proc/asound/new" "$MICS/proc/asound/cards"
}
# the microphones as the server has them, once this one is listened to
mics_when() {
    local i now=""
    for ((i = 0; i < 100; i++)); do
        now=$(at mics "$WORK/volume" mics 2>&1)
        case "$now" in *"* $1"*) break ;; esac
        sleep 0.05
    done
    printf '%s\n' "$now"
}
start_mics() { start_sound mics --out "cards:$MICS" --state "$MICS/state" "$@"; }
# whether the microphone N is switched on, which here means that its file is open
mic_on() { [ -n "$(find "/proc/$server/fd" -lname "$MICS/dev/dsp$1.mic" 2>/dev/null)" ] && echo on || echo off; }
plain=("0 [HDA-Intel      ]: HDA-Intel - HD Audio" "48000 Hz, 16 bits, 2 channels")
desk=("1 [USB            ]: USB-Audio - Desk Microphone" "only a microphone, 48000 Hz, 16 bits, 1 channel")
headset=("2 [USB            ]: USB-Audio - Test Headset" "with a microphone, 48000 Hz, 16 bits, 2 channels")

mics_are "${plain[@]}"
start_mics
assert_eq "without a microphone" "No microphone, record: there is no microphone, volume: there is no microphone" \
    "$(at mics "$WORK/volume" mics), $(at mics "$WORK/record" "$WORK/none.wav" 2>&1), $(at mics "$WORK/volume" mic 50 2>&1)"
[ ! -e "$WORK/none.wav" ] && pass "there is no recording then" || fail "there is no recording then"
mics_are "${plain[@]}" "${desk[@]}"
assert_eq "one that is plugged in is listened to" $'* desk-microphone\t100 %\tDesk Microphone' "$(mics_when desk)"
assert_eq "and is not among the cards that play" $'* built-in-hd-audio\t100 %\tBuilt-in sound' "$(at mics "$WORK/volume" cards)"

start_at mics rec1.txt "$WORK/record" --time 2 "$WORK/rec1.wav"
p_rec1=$!
start_at mics rec2.txt "$WORK/record" --quiet --rate 16000 --channels 1 "$WORK/rec2.wav"
p_rec2=$!
at mics "$WORK/rude" fuzz "$WORK/mics.sock" 1000 "${OMG_FUZZ_SEED:-1}" > "$WORK/rec-fuzz.txt" 2>&1 &
p_fuzz=$!
sleep 1
assert_contains "who records is on a list" "record records: $WORK/rec2.wav" "$(at mics "$WORK/volume" mics)"
assert_eq "it is on while somebody records" "on" "$(mic_on 1)"
wait $p_rec1
kill -INT $p_rec2
wait $p_rec2
assert_eq "Ctrl+C ends a recording well" "0, " "$?, $(cat "$WORK/rec2.txt")"
wait $p_fuzz
assert_eq "1,000 damaged conversations meanwhile" "most were answered: true, few cut off early: true" "$(cat "$WORK/rec-fuzz.txt")"
assert_eq "a recording has every moment, once" "96000 moments, 0 breaks, 0 times another right side" "$("$WORK/pattern" counts "$WORK/rec1.wav" 2>&1)"
assert_contains "and the command says what it was" "rec1.wav: 2.0 seconds, too loud in places" "$(cat "$WORK/rec1.txt")"
size=$(wc -c < "$WORK/rec2.wav")
[ "$size" -gt 40000 ] && [ "$size" -lt 160000 ] && pass "another one, at another rate, has its length" \
    || fail "another one, at another rate, has its length" "$size bytes"
for _ in 1 2 3 4 5 6 7 8 9 10; do [ "$(mic_on 1)" = off ] && break; sleep 0.1; done
assert_eq "it is off when nobody records" "off" "$(mic_on 1)"

assert_eq "what programs get that record" "$(cat "$REPO_ROOT/tests/sound/listeners.want")" \
    "$("$WORK/rude" listeners "$WORK/mics.sock" 2>&1)"

# A headset is plugged in while somebody records, and pulled out.
start_at mics rec3.txt "$WORK/record" "$WORK/rec3.wav"
p_rec3=$!
mics_are "${plain[@]}" "${desk[@]}" "${headset[@]}"
assert_eq "that of a new headset comes first" $'  desk-microphone\t100 %\tDesk Microphone\n* test-headset\t100 %\tTest Headset\nrecord records: '"$WORK/rec3.wav" \
    "$(mics_when test-headset)"
at mics "$WORK/volume" mic +50
sleep 0.3
assert_eq "the recording goes on with it" "off, on" "$(mic_on 1), $(mic_on 2)"
mics_are "${plain[@]}" "${desk[@]}"
assert_contains "and with the next one when it is pulled out" "* desk-microphone" "$(mics_when desk)"
at mics "$WORK/volume" mic mute
sleep 0.3
kill -INT $p_rec3
wait $p_rec3
assert_eq "without a word about it" "0, 2" "$?, $(wc -l < "$WORK/rec3.txt" | tr -d ' ')"
assert_eq "silence when it is muted" "0" "$(tail -c 2000 "$WORK/rec3.wav" | tr -d '\0' | wc -c | tr -d ' ')"
mics_are "${plain[@]}" "${desk[@]}" "${headset[@]}"
mics_when test-headset > /dev/null
at mics "$WORK/volume" mic "Desk Microphone"
assert_eq "a microphone that is not there" "volume: no microphone is called Nothing" "$(at mics "$WORK/volume" mic Nothing 2>&1)"
stop_sound $server
start_mics
assert_eq "the choice and the volumes are still so when the server starts again" \
    $'* desk-microphone\tmuted\tDesk Microphone\n  test-headset\t150 %\tTest Headset' "$(mics_when desk)"
at mics "$WORK/volume" mic unmute

# A recording can be listened to however its program ends. said_and_there FILE: how many
# whole seconds its head says, and whether they are there.
said_and_there() {
    local said there
    said=$(od -An -tu4 -j40 -N4 "$1" | tr -d ' ')
    there=$(($(wc -c < "$1") - 44))
    [ "$said" -le "$there" ] && [ $((there - said)) -lt 240000 ] && echo "$((said / 192000)) seconds" || echo "$said of $there bytes"
}
start_at mics rec4.txt "$WORK/record" --quiet "$WORK/rec4.wav"
p_rec4=$!
start_at mics rec5.txt "$WORK/record" --quiet "$WORK/rec5.wav"
p_rec5=$!
for _ in $(seq 100); do
    [ "$(wc -c < "$WORK/rec4.wav")" -gt 250000 ] && [ "$(wc -c < "$WORK/rec5.wav")" -gt 250000 ] && break
    sleep 0.05
done
kill -KILL $p_rec4
kill -HUP $p_rec5
wait $p_rec4 2>/dev/null
wait $p_rec5
assert_eq "closing the terminal ends a recording well" "0, , 1 seconds" "$?, $(cat "$WORK/rec5.txt"), $(said_and_there "$WORK/rec5.wav")"
assert_eq "one whose program was killed says what it has" "1 seconds" "$(said_and_there "$WORK/rec4.wav")"
stop_sound $server

# On OMG OS all who may play can open the socket. Who has logged in from elsewhere must not
# hear what is said beside the computer.
start_mics --shared
as_other=()
if [ "$(id -u)" = 0 ] && command -v setpriv >/dev/null 2>&1; then
    chmod g+x "$TMPDIR_TEST" "$WORK"
    as_other=(setpriv --reuid=65534 "--regid=$(id -g)" --clear-groups)
fi
if [ "$(id -u)" != 0 ] || [ ${#as_other[@]} -gt 0 ]; then
    other=$( [ "$(id -u)" = 0 ] && echo 65534 || id -u )
    assert_eq "only who sits at the computer may record" "record: only who sits at the computer may do that" \
        "$(at mics "${as_other[@]}" "$WORK/record" --time 1 - 2>&1)"
    assert_eq "or switch the microphone off" "volume: only who sits at the computer may do that" \
        "$(at mics "${as_other[@]}" "$WORK/volume" mic mute 2>&1)"
    mkdir "$MICS/run/login/$other"
    assert_eq "and does" "192000" "$(at mics "${as_other[@]}" "$WORK/record" --time 1 - 2>/dev/null | wc -c | tr -d ' ')"
    at mics "${as_other[@]}" "$WORK/record" --time 20 - 2>"$WORK/rec6.txt" >/dev/null &
    p_rec6=$!
    for _ in $(seq 100); do [ "$(mic_on 1)" = on ] && break; sleep 0.05; done
    rmdir "$MICS/run/login/$other"
    wait $p_rec6
    assert_eq "for as long as they are there" "1, record: the sound server has ended the recording" "$?, $(cat "$WORK/rec6.txt")"
fi
if command -v parec >/dev/null 2>&1; then
    at mics timeout -s INT 2 parecord --format=s16le --rate=48000 --channels=2 "$WORK/parecord.wav" 2>/dev/null
    assert_contains "PulseAudio's parecord records here, too" " 0 breaks, 0 times another right side" "$("$WORK/pattern" counts "$WORK/parecord.wav" 2>&1)"
fi
stop_sound $server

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
