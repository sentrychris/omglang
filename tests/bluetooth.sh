#!/bin/bash
# tests/bluetooth.sh: keyboards, mice and headphones on Bluetooth (tools/bluetooth), without a radio and without a kernel.
#
# The adapters are programs (tests/bluetooth/air.omg), and so are the devices around them. For most of this, time only
# goes on when nothing is left to do, so an hour is a second. What the whole system does with an adapter that is
# plugged in is in tests/os-net.sh. tests/bluetooth/README.md says what was tried with another program for Bluetooth.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain
cd "$REPO_ROOT"

BT_W="$TMPDIR_TEST/bluetooth"
mkdir -p "$BT_W"

section "Bluetooth: ciphers and keys"

for bt_p in secrets_test sbc_test taken devices hostile serving; do
    build_for_test "tests/bluetooth/$bt_p.omg" "$BT_W/$bt_p" > "$BT_W/$bt_p.log" 2>&1 || fail "$bt_p.omg builds" "$(tail -n 5 "$BT_W/$bt_p.log")"
done
build_for_test tools/bluetooth/bluetooth.omg "$BT_W/omg-bluetooth" > "$BT_W/omg-bluetooth.log" 2>&1 || fail "omg-bluetooth builds" "$(tail -n 5 "$BT_W/omg-bluetooth.log")"
while IFS= read -r bt_line; do
    case "${bt_line%$'\r'}" in
        "ok "*) pass "${bt_line#ok }" ;;
        *) fail "a cipher or a key" "$bt_line" ;;
    esac
done < <("$BT_W/secrets_test" tests/bluetooth/secrets.txt 2>&1)
while IFS= read -r bt_line; do
    case "${bt_line%$'\r'}" in
        "ok "*) pass "${bt_line#ok }" ;;
        *) fail "what the service takes from the part without rights" "$bt_line" ;;
    esac
done < <("$BT_W/taken" 2>&1)

# What is made small for headphones, and what they make of it.
while IFS= read -r bt_line; do
    case "${bt_line%$'\r'}" in
        "ok "*) pass "sound for headphones: ${bt_line#ok }" ;;
        *) fail "sound for headphones" "$bt_line" ;;
    esac
done < <("$BT_W/sbc_test" 2>&1)

section "Bluetooth: the files of makers"

# Their licence is for the unchanged file, and only with its text beside it.
bt_sum() { { sha256sum < "$1" 2> /dev/null || shasum -a 256 < "$1"; } | cut -c 1-64; }
assert_eq "the program for Intel's chips is as its maker gave it away" "a0604a0685a322e0ab2c3bd019bf862498c7b2b440ca6f515e0c8d7f849ac517" "$(bt_sum tools/bluetooth/firmware/ibt-17-16-1.sfi)"
assert_eq "and so are its settings" "fe272982577efdc289cfe3e8bedafca607c0b7d6c9df1aab1880e22ef930d077" "$(bt_sum tools/bluetooth/firmware/ibt-17-16-1.ddc)"
assert_eq "with its licence" "5181b0b51efc79d5acb2c9bb92042878fdbad97a92114d4ab5e32e2b5b52fce4" "$(bt_sum tools/bluetooth/firmware/ibt-LICENSE.txt)"

section "Bluetooth: getting to know devices, losing them, and strangers"

# The seeds are always the same: whoever wants to look for more says others.
for bt_i in 1 2; do "$BT_W/hostile" "$bt_i" 8 > "$BT_W/hostile.$bt_i" 2>&1 & done
"$BT_W/devices" > "$BT_W/devices.raw" 2>&1
tr -d '\r' < "$BT_W/devices.raw" > "$BT_W/devices.out"
bt_part() { awk -v name="--- $1" '$0 == name { on = 1; next } /^--- / { on = 0 } on' "$2"; }
while IFS= read -r bt_name; do
    assert_eq "$bt_name" "$(bt_part "$bt_name" tests/bluetooth/devices.expected)" "$(bt_part "$bt_name" "$BT_W/devices.out")"
done < <(sed -n 's/^--- //p' tests/bluetooth/devices.expected)
assert_eq "and nothing else happens" "" "$(diff <(grep '^---' tests/bluetooth/devices.expected) <(grep '^---' "$BT_W/devices.out"))"
wait
for bt_i in 1 2; do
    assert_eq "messages that are damaged or that nobody has asked for do no harm, $bt_i" "ok" "$(tail -n 1 "$BT_W/hostile.$bt_i" | tr -d '\r')"
done

if [ "$(omg_default_target)" != windows-x64 ]; then
section "Bluetooth: the service and the command"

# bt_begin <name> <adapter> [mood]: the service in a folder of its own, with three devices around it.
bt_begin() {
    dir="$BT_W/$1"
    mkdir -p "$dir/run" "$dir/firmware"
    printf '%s\n' "$2" "le C4:55:66:77:88:99 1 curve=1 Small keyboard" "classic 66:77:88:99:AA:BB 2 Old keyboard" "le C4:55:66:77:88:01 3 curve=0 wrong=mouse Mouse" > "$dir/room"
    touch "$dir/do" "$dir/heard" "$dir/typed"
    (
        # Whoever runs the tests may have left files open, which a service does not get from init.
        for fd in $(ls /proc/self/fd 2> /dev/null); do [ "$fd" -gt 2 ] && eval "exec $fd>&-"; done
        exec "$BT_W/serving" "$dir"
    ) > "$dir/log" 2>&1 &
    pid=$!
    for i in $(seq 100); do [ -S "$dir/run/bluetooth" ] && break; sleep 0.1; done
}
bt_end() {
    kill "$pid"
    wait "$pid" 2> /dev/null
    # what it leaves behind would look like the next one
    rm -f "$dir/run/bluetooth"
}
bt_do() {
    echo "\$ omg-bluetooth $*"
    within 60 "$BT_W/omg-bluetooth" "$@" --root "$dir" 2>&1
}
# bt_until <text>: until the command says that, and bt_says <file> <text> [count]: until that stands there so many times.
bt_until() {
    local i
    for i in $(seq 150); do
        "$BT_W/omg-bluetooth" --root "$dir" 2>&1 | grep -q "$1" && return
        sleep 0.1
    done
    echo "it never says: $1"
}
bt_says() {
    local i
    for i in $(seq 150); do
        [ "$(grep -c "$2" "$dir/$1")" -ge "${3:-1}" ] && return
        sleep 0.1
    done
    echo "$1 never has $2 for the ${3:-1}. time"
}
bt_there() { echo "$*" >> "$dir/do"; }

# An adapter as in many notebooks, from the moment that somebody sees it to that at which they sell the keyboard.
bt_life() {
    local dir pid i
    dir="$BT_W/life"
    mkdir -p "$dir"
    bt_do
    bt_begin life "intel $REPO_ROOT/tools/bluetooth/firmware"
    bt_do
    echo "== an adapter that needs a file of its maker"
    touch "$dir/plugged"
    bt_until "needs a file"
    bt_do
    cp tools/bluetooth/firmware/ibt-17-16-1.sfi "$BT_W/ibt-17-16-1.sfi"
    head -c 5000 "$BT_W/ibt-17-16-1.sfi" > "$dir/ibt-17-16-1.sfi"
    cp "$dir/ibt-17-16-1.sfi" "$dir/ibt-1-1-1.sfi"
    echo "== somebody who does not sit at the computer"
    (cd "$BT_W" && bt_do firmware ibt-17-16-1.sfi)
    bt_do off
    echo "== somebody who does, with that file"
    touch "$dir/may"
    (cd "$dir" && bt_do firmware ibt-1-1-1.sfi; bt_do firmware ibt-17-16-1.sfi)
    cp tools/bluetooth/firmware/ibt-17-16-1.ddc "$dir/firmware/"
    (cd "$BT_W" && bt_do firmware ibt-17-16-1.sfi)
    bt_until "Bluetooth is on"
    bt_do
    echo "== a mouse, which can ask for nothing"
    bt_do pair Mouse
    echo "== a keyboard on which a number has to be typed"
    bt_do pair "old keyboard" > "$dir/pair" &
    bt_says pair "^Type"
    bt_there "2 person $(sed -n 's/^Type \([0-9]*\) on.*/\1/p' "$dir/pair")"
    wait $!
    sed 's/[0-9]\{6\}/NUMBER/' "$dir/pair"
    echo "== and one that shows a number, once with a wrong answer"
    for i in n y; do
        (bt_says heard "^1: wants: compare" "$([ $i = n ] && echo 1 || echo 2)"; bt_there "1 person yes"; sleep 0.3; echo $i) | bt_do pair C4:55:66:77:88:99 | sed 's/[0-9]\{6\}/NUMBER/'
    done
    bt_until "Small keyboard .*battery"
    bt_do | sort
    echo "== what they do"
    bt_there "1 text Hi there"
    bt_there "3 move 5 -5 1"
    bt_there "3 move 0 0 0"
    bt_says typed "key 18 0" 2
    bt_says typed "key 272 0"
    touch "$dir/caps"
    bt_says heard "lights 2" 2
    # two devices at the same time: which of them is first is a matter of chance
    LC_ALL=C sort -s -k 1,1 "$dir/typed"
    echo "== out of reach, and back"
    bt_there "1 vanish"
    bt_until "Small keyboard .*not here"
    bt_there "1 back"
    bt_until "Small keyboard .*  connected"
    echo "== the computer sleeps"
    touch "$dir/power"
    bt_says log "power: {.wait"
    touch "$dir/sleep"
    bt_says log "power: {.ready"
    bt_until "Old keyboard .*not here"
    rm "$dir/sleep"
    bt_until "Mouse .*  connected"
    bt_until "Small keyboard .*  connected"
    bt_there "2 call"
    bt_until "Old keyboard .*  connected"
    echo "== off and on"
    bt_do leave Mouse
    bt_until "Mouse .*not here"
    bt_do connect Mouse
    bt_until "Mouse .*  connected"
    bt_do off
    bt_do
    bt_do look
    bt_do on
    bt_until "Small keyboard .*  connected"
    echo "== unplugged and plugged in again"
    rm "$dir/plugged"
    bt_until "There is no adapter"
    bt_do connect Mouse
    touch "$dir/plugged"
    bt_until "Small keyboard .*  connected"
    echo "== forget"
    bt_do forget "Old keyboard"
    bt_do forget "Old keyboard"
    bt_until "Mouse .*  connected, battery"
    bt_do | sort
    bt_do --wrong
    bt_end
}
# The part that speaks with devices makes a mistake. It is a program of its own, and the service begins again with
# another one.
bt_root=no
if [ "$(id -u)" = 0 ]; then bt_root=""; elif [ -n "${CI:-}" ] && sudo -n true 2> /dev/null; then bt_root="sudo -n"; fi
bt_mistake() {
    local dir pid i worker
    bt_begin mistake plain
    touch "$dir/plugged" "$dir/may"
    bt_until "Bluetooth is on"
    bt_do pair Mouse
    bt_do pair Hammer
    # a program can ask for anything
    for i in x 02:03:04:05:06:07; do within 60 "$BT_W/serving" --pair "$dir" "$i" 2>&1; done
    if [ -r "/proc/$pid/status" ]; then
        worker=$(pgrep -P "$pid" -f -- --worker)
        sed -n 's/^\(NoNewPrivs\|Seccomp\):[[:space:]]*/\1 /p' "/proc/$worker/status"
        # only root may see what a program has open that nobody may look into
        case $bt_root in no) ;; *) $bt_root ls -l "/proc/$worker/fd" | sed -n 's/^.* -> //p' | sed 's/:.*//' | sort | uniq -c ;; esac
    fi
    touch "$dir/puzzle"
    bt_says log "ready" 2
    bt_until "Mouse .*  connected"
    bt_end
}
# Adapters that do not do what they should.
bt_moods() {
    local dir pid i mood
    for mood in refuses silent runs; do
        bt_begin "$mood" "intel $REPO_ROOT/tools/bluetooth/firmware $mood"
        cp tools/bluetooth/firmware/ibt-17-16-1.* "$dir/firmware/"
        touch "$dir/plugged"
        case $mood in runs) bt_until "Bluetooth is on" ;; *) bt_until "does not work" ;; esac
        echo "$mood"
        bt_do
        bt_end
        cat "$dir/heard"
        sort -u "$dir/log"
    done
}
# One adapter that lacks its file, and another one; and what stays, and what does not, when parts of all that go.
bt_two() {
    local dir pid i
    bt_begin two "intel $REPO_ROOT/tools/bluetooth/firmware"
    mkdir "$dir/two"
    printf '%s\n' "plain" "le C4:55:66:77:88:02 3 Mouse" > "$dir/two/room"
    touch "$dir/two/do" "$dir/two/heard" "$dir/plugged" "$dir/may" "$dir/power"
    bt_until "needs a file"
    echo "== another adapter is plugged in"
    touch "$dir/two/plugged"
    bt_until "Bluetooth is on"
    bt_do pair Mouse
    echo "== it is not to be here, also when the part that speaks with devices begins again"
    bt_do leave Mouse
    bt_until "Mouse .*not here"
    touch "$dir/puzzle"
    bt_says log "Stick: ready" 2
    sleep 1
    bt_do
    bt_do connect Mouse
    bt_until "Mouse .*  connected"
    echo "== who says when the computer sleeps goes away just then"
    bt_says log "power: {.wait"
    touch "$dir/sleep"
    bt_until "Mouse .*not here"
    rm "$dir/power"
    bt_until "Mouse .*  connected"
    echo "== nothing can be written down"
    rm "$dir/devices.json"
    mkdir -p "$dir/devices.json/taken"
    bt_do off
    bt_do on
    bt_until "Mouse .*  connected"
    bt_do forget Mouse
    bt_do pair Mouse
    chmod u+rwx "$dir/devices.json"         # the program has taken it for a file and made it private
    rm -r "$dir/devices.json"
    bt_do off
    bt_do
    echo "== the other one is pulled out"
    rm "$dir/two/plugged"
    bt_do on
    bt_until "needs a file"
    bt_end
    echo "== a file that nobody can read"
    echo "{half" > "$dir/devices.json"
    bt_begin two "intel $REPO_ROOT/tools/bluetooth/firmware"
    bt_do off
    bt_end
    cat "$dir/devices.json.damaged"
}
# Headphones as a card of the sound server, which has another one that is built in.
bt_sound() {
    local dir pid i sound sound_is
    bt_begin sound plain
    printf '%s\n' plain "sound 66:77:88:99:AA:BB 3 late=180 loud=1 buttons=1 Headphones" > "$dir/room"
    mkdir -p "$dir/dev" "$dir/proc/asound"
    : > "$dir/dev/dsp"
    echo " 0 [HDA            ]: HDA-Intel - HD Audio" > "$dir/proc/asound/cards"
    "$BT_W/soundd" --socket "$dir/sound" --out "cards:$dir" --state "$dir/state" > "$dir/soundd" 2>&1 &
    sound=$!
    export PULSE_SERVER="unix:$dir/sound"
    bt_says soundd listening
    touch "$dir/plugged" "$dir/may"
    bt_until "Bluetooth is on"
    # On a machine that has much to do it can be late once.
    for i in 1 2 3; do
        sound_is=$(within 60 "$BT_W/tone" 400 1500)
        [ "$sound_is" = "in time" ] && break
    done
    echo "$sound_is"
    echo "== they are new, and nobody knows how loud they are"
    bt_do pair Headphones
    bt_says heard "has the volume 64"
    "$BT_W/volume" cards
    echo "== what they play is late"
    within 60 "$BT_W/tone" 400 2000 | sed 's/by [0-9]* ms/by more than 100 ms/'
    bt_says heard "hears 400 Hz"
    echo "== somebody turns them down, and there is a button for the next song"
    bt_there "1 turn 30"
    for i in $(seq 100); do "$BT_W/volume" cards | grep -q "24 %" && break; sleep 0.1; done
    "$BT_W/volume" 80
    bt_says heard "has the volume 104"
    bt_there "1 press 75"
    bt_says typed "key 163 0"
    cat "$dir/typed"
    echo "== out of reach while they play"
    "$BT_W/tone" 1000 6000 > "$dir/tone" 2>&1 &
    i=$!
    bt_says heard "hears 1000 Hz"
    bt_there "1 vanish"
    bt_says soundd "playing on Built-in sound" 2
    bt_there "1 back"
    bt_there "1 call"
    bt_says soundd "playing on Headphones" 2
    wait $i
    grep "to its end" "$dir/tone"
    "$BT_W/volume" cards
    echo "== whoever is not the sound server does not play on them"
    touch "$dir/nosound"
    bt_do forget Headphones
    bt_do pair Headphones
    bt_says soundd "playing on Built-in sound" 4
    kill $sound $pid
    wait $sound $pid
    echo "== what the server and the headphones have to say"
    # The server hears from the service that they are gone, or that nobody takes the sound: whichever comes first.
    sed "s|$dir|DIR|; /the headphones are gone/d" "$dir/soundd" | awk '{ most = /soundd: Headphones: / ? 0 : 1 } !(/Headphones|Built-in/ && seen[$0]++ > most)'
    # When they rest, how often they begin, and whether they hear a tone that is cut off, depends on how fast this machine is.
    sed '/rests/d; /hears 400 Hz\|hears 1000 Hz/!{/hears/d}' "$dir/heard" | LC_ALL=C sort -u
}
# The audio_ builtins speak with a sound server on Linux only.
if omg_linux; then
    for bt_p in tests/bluetooth/tone.omg tools/desktop/sound/soundd.omg tools/desktop/sound/volume.omg; do
        build_for_test "$bt_p" "$BT_W/$(basename "$bt_p" .omg)" > "$BT_W/build.log" 2>&1 || fail "$bt_p builds" "$(tail -n 5 "$BT_W/build.log")"
    done
    bt_sound > "$BT_W/sound.out" 2>&1 &
fi
bt_mistake > "$BT_W/mistake.out" 2>&1 &
bt_two > "$BT_W/two.out" 2>&1 &
bt_moods > "$BT_W/moods.out" 2>&1 &
bt_life > "$BT_W/life.out" 2>&1
wait
assert_eq "what it says, and to whom" "" "$(diff tests/bluetooth/service.expected "$BT_W/life.out")"
! omg_linux || assert_eq "headphones are a sound card with a volume of its own, and what they play is late" "" "$(diff tests/bluetooth/sound.expected "$BT_W/sound.out")"
assert_eq "with two adapters, and when parts of all this go or cannot be written down" "" "$(diff tests/bluetooth/two.expected "$BT_W/two.out")"
bt_log="$BT_W/life/log"
assert_eq "its log has neither names nor addresses of devices" "0" "$(grep -ci 'c4:55\|66:77\|small\|old k' "$bt_log")"
assert_eq "a device that is not known any more is not in the file" "Mouse
Small keyboard" "$(grep -o '"name": *"[^"]*"' "$BT_W/life/devices.json" | cut -d'"' -f4 | sort)"
assert_eq "which only root can read" "-rw-------" "$(ls -l "$BT_W/life/devices.json" | cut -c1-10)"
if [ -d /proc/self/fd ]; then
    assert_eq "the part that speaks with devices has given up its rights, and has pipes open and nothing else" "\$ omg-bluetooth pair Mouse
Looking for Mouse.
Connected. From now on it comes by itself.
\$ omg-bluetooth pair Hammer
Looking for Hammer.
omg-bluetooth: there is no Hammer here that wants to be found
this device is not here any more
this device is not here any more
NoNewPrivs 1
Seccomp 2$([ "$bt_root" = no ] || printf '\n      5 pipe')" "$(cat "$BT_W/mistake.out")"
fi
assert_eq "when it makes a mistake the log says where, and the service begins again" "Stick: Traceback (most recent call last):
Stick: RuntimeError: the service says something that is not known: 99
Stick: the part that speaks with devices has ended
Stick: version 9, maker 65535, takes 8 packets of 1021 bytes, and 6 of 251 for LE
Stick: ready, classic and LE, knows 1 devices
Stick: device 1 (mouse): here" "$(sed -n '/Traceback/,$p' "$BT_W/mistake/log" | grep -v '  File ')"
assert_eq "adapters that refuse their program, say nothing more, or have it already" "" "$(diff tests/bluetooth/moods.expected "$BT_W/moods.out")"
fi
