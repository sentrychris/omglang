#!/bin/bash
# The window server of the OMG desktop (tools/desktop/server), with no
# screen: it keeps its picture in memory and takes its mouse and keyboard
# from a script (tools/desktop/server/script.omg says which steps there
# are).
#
#   user      two programs with a window, and somebody who clicks, types,
#             moves, resizes, minimises, copies, pastes and closes. What
#             the server says about the windows, single pixels of the
#             screen, and all that each program was told, have to be right.
#   silent    a program that stops answering, and one that starts again
#   protocol  a program that speaks the protocol itself: who is let in,
#             what is refused, what a shell can see and do, and thousands
#             of random requests that must not hurt anybody else.
#   screen    the server with a screen, a mouse and a keyboard of its own
#             (--screen), which here are a file and two pipes with the
#             formats of Linux.
#   film      a program that hides the pointer, fills the screen, and says that
#             somebody watches.
#   holds     a window of tools/ui with a widget that holds keys, as a game
#             does: it hears when they come up.
#   keyboards dead keys, Caps Lock and a second alphabet, as a program is
#             told of them. All keyboards, without a server, are in keys.omg.
#   access    the magnifier, windows by keyboard, and help for hands that
#             cannot hold two keys or a mouse.
#   nested    the server in a window of another one, which is how
#             `--window` works on any desktop.
#
# Linux only, like the server.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

DT="$TMPDIR_TEST/desktop"

# dt_build <name> <source>
dt_build() {
    "$OMG_NATIVE" --build "$2" "$DT/$1" > "$DT/$1.log" 2>&1
    if [ -x "$DT/$1" ]; then
        pass "$1 builds"
    else
        fail "$1 builds" "$(cat "$DT/$1.log")"
    fi
}

# dt_run <script>: run it on a server of its own, which picks a display
# that is free. Everything it printed goes to <script>.out.
dt_run() {
    sed -e "s|ECHO|$DT/echo|" -e "s|LOGS|$DT|" -e "s|PROTOCOL|$DT/protocol.sh|" -e "s|INNER|$DT/inner.sh|" -e "s|FILM|$DT/film.sh|" -e "s|HANG|$DT/hang|" -e "s|HOLDS|$DT/holds.sh|" -e "s|SHARED|$DT/shared.sh|" -e "s|WAKE|$(command -v touch)|" \
        "tests/desktop/$1.script" > "$DT/$1.script"
    "${@:2}" --script "$DT/$1.script" 2>&1 | grep --line-buffered -v '^DISPLAY=' > "$DT/$1.out"
}

# dt_told <log>: what a program wrote down. It gives the file its name
# when its window is closed, which can be after the server is gone.
dt_told() {
    local tries=0
    while [ ! -e "$1" ] && [ $tries -lt 100 ]; do
        sleep 0.1
        tries=$((tries + 1))
    done
    cat "$1" 2>&1
}

# dt_bytes <offset>: a pixel of the made-up screen.
dt_bytes() {
    od -An -tx1 -j "$1" -N 4 "$DT/dev/fb0" | tr -d ' \n'
}

section "Desktop: the window server (tools/desktop/server)"

if ! omg_linux; then
    echo "  (skipped: the window server runs on Linux only)"
else
    mkdir -p "$DT"
    # Its secrets go there, and the letters are the same everywhere.
    export XDG_RUNTIME_DIR="$DT" XDG_CONFIG_HOME=/nowhere OMG_FONTS="$REPO_ROOT/tools/draw/fonts"

    assert_eq "omg --check finds nothing wrong" "" \
        "$("$OMG_NATIVE" --check tools/desktop/server/server.omg 2>&1; "$OMG_NATIVE" --check tests/desktop/protocol.omg 2>&1)"
    # The time of day jumps when the clock is set, which happens at the start of a
    # computer whose own clock is wrong. The screen was locked by that once, and messages went at once.
    # Who wants the time of day all the same says why: "# time of day: ...".
    assert_eq "the desktop, its programs and the login wait by a clock that nobody sets" "" \
        "$(grep -rn --include='*.omg' '[^a-z_]time_ms()' tools/desktop tools/ui tools/apps tools/login tools/braille |
            grep -v -e 'clock\.local(time_ms())' -e 'when_text(' -e '# time of day: ' -e '^[^:]*:[0-9]*: *#')"
    dt_build server tools/desktop/server/server.omg
    dt_build echo tests/desktop/echo.omg
    dt_build protocol tests/desktop/protocol.omg
    dt_build hang tests/desktop/hang.omg

    dt_build pulse tests/desktop/pulse.omg
    assert_contains "which programs do not answer, by a clock that jumps" "PASS [pulse]" "$("$DT/pulse" 2>&1)"

    assert_contains "a lock at startup and an unlock from before sleep arriving after wake" "PASS [sleep]" \
        "$("$OMG_NATIVE" tests/desktop/sleep.omg "$DT/seat" 2>&1)"

    assert_eq "where a new window goes" "$(cat tests/desktop/places.expected)" \
        "$("$OMG_NATIVE" tests/desktop/places.omg 2>&1)"
    mkdir -p "$DT/shown/sys/class/graphics/fb0" "$DT/shown/dev/input"
    assert_eq "parts of the picture get to their places on the screen" "$(printf '[0, 0]\n0')" \
        "$("$OMG_NATIVE" tests/desktop/presents.omg "$DT/shown" 2>&1)"

    assert_contains "what a window shows that covers all of the screen, among others at random" "PASS [newest]" \
        "$("$OMG_NATIVE" tests/desktop/newest.omg 2>&1)"

    # this one waits most of the time
    dt_run silent "$DT/server" &
    dt_run user "$DT/server"
    assert_eq "a user with two windows: what the server says" \
        "$(cat tests/desktop/user.expected)" "$(cat "$DT/user.out")"
    assert_eq "what the first program was told" "$(cat tests/desktop/one.expected)" "$(dt_told "$DT/one")"
    assert_eq "what the second program was told" "$(cat tests/desktop/two.expected)" "$(dt_told "$DT/two")"

    dt_build keys tests/desktop/keys.omg
    assert_eq "every character of every keyboard, and what dead keys make" \
        "$(cat tests/desktop/keys.expected)" "$("$DT/keys" 2>&1)"
    dt_run keyboards "$DT/server"
    assert_eq "keyboards: what the server says" "" "$(cat "$DT/keyboards.out")"
    assert_eq "keyboards: what the program was told" "$(cat tests/desktop/typed.expected)" "$(dt_told "$DT/ktwo")"
    assert_eq "keyboards: and the one behind it" "$(printf '%s\n' '["key", "e", 0]' '["keyup", "e", 0]' '["close"]')" "$(dt_told "$DT/kone")"

    dt_run access "$DT/server"
    assert_eq "without a mouse, or good eyes: what the server says" "$(cat tests/desktop/access.expected)" "$(cat "$DT/access.out")"
    assert_eq "... and what two programs were told" "$(cat tests/desktop/access-told.expected)" \
        "$(dt_told "$DT/aone"; echo; dt_told "$DT/atwo")"

    printf '#!/bin/sh\nexec "%s" > "%s" 2>&1\n' "$DT/protocol" "$DT/protocol.said" > "$DT/protocol.sh"
    chmod +x "$DT/protocol.sh"
    dt_run protocol "$DT/server"
    assert_eq "the protocol: what a program gets for an answer" \
        "$(cat tests/desktop/protocol.expected)" "$(cat "$DT/protocol.said")"
    assert_eq "the protocol: what the server says" \
        "$(sort tests/desktop/protocol-server.expected)" "$(sort "$DT/protocol.out")"

    dt_build shared tests/desktop/shared.omg
    printf '#!/bin/sh\nexec env -u OMG_SCALE -u OMG_THEME "%s" > "%s" 2>&1\n' "$DT/shared" "$DT/shared.sh.said" > "$DT/shared.sh"
    chmod +x "$DT/shared.sh"
    dt_run shared "$DT/server"
    assert_eq "pictures in memory that a program and the server share" \
        "$(cat tests/desktop/shared.expected)" "$(cat "$DT/shared.sh.said" "$DT/shared.out")"

    dt_build film tests/desktop/film.omg
    printf '#!/bin/sh\nexec "%s" "%s" > "%s" 2>&1\n' "$DT/film" "$DT/film-over" "$DT/film.said" > "$DT/film.sh"
    chmod +x "$DT/film.sh"
    dt_run film "$DT/server"
    assert_eq "a program that shows a film: what it gets for an answer" \
        "$(cat tests/desktop/film.expected)" "$(cat "$DT/film.said")"
    assert_eq "... and the pointer that it hides" "" "$(cat "$DT/film.out")"

    dt_build holds tests/desktop/holds.omg
    printf '#!/bin/sh\nexec env -u OMG_SCALE -u OMG_THEME "%s" game > "%s" 2>&1\n' "$DT/holds" "$DT/holds.said" > "$DT/holds.sh"
    chmod +x "$DT/holds.sh"
    dt_run holds "$DT/server"
    assert_eq "a game: how long its keys stay down" "$(cat tests/desktop/holds.expected)" "$(cat "$DT/holds.said" "$DT/holds.out")"

    wait
    assert_eq "a program that does not answer" \
        "$(cat tests/desktop/silent.expected)" "$(cat "$DT/silent.out")"

    printf '#!/bin/sh\nexec "%s" --window --size 640x400 --run "%s" inner 200 100 208040 "%s"\n' \
        "$DT/server" "$DT/echo" "$DT/inner" > "$DT/inner.sh"
    chmod +x "$DT/inner.sh"
    dt_run nested "$DT/server"
    assert_eq "a desktop in a window of the desktop" \
        "OMG desktop: 640x400 at 192,141 front" "$(cat "$DT/nested.out")"
    assert_eq "keys, clicks and the clipboard go through both" \
        "$(cat tests/desktop/inner.expected)" "$(dt_told "$DT/inner")"

    # A screen of 400 x 300, with 16 more pixels in memory for each row.
    mkdir -p "$DT/sys/class/graphics/fb0" "$DT/dev/input"
    echo 400,300 > "$DT/sys/class/graphics/fb0/virtual_size"
    echo 32 > "$DT/sys/class/graphics/fb0/bits_per_pixel"
    echo 1664 > "$DT/sys/class/graphics/fb0/stride"
    : > "$DT/dev/fb0"
    # The keyboard, the mouse, and a touchpad: what that says is no place on the screen.
    mkfifo "$DT/dev/input/event0" "$DT/dev/input/event1" "$DT/dev/input/event2"
    mkdir -p "$DT/sys/class/input/event2/device"
    echo 5 > "$DT/sys/class/input/event2/device/properties"
    exec 7<> "$DT/dev/input/event0" 8<> "$DT/dev/input/event1" 6<> "$DT/dev/input/event2"
    source tests/desktop/evdev.sh
    # How the user wants the touchpad to be goes to the service that drives it.
    mkdir -p "$DT/config/omg"
    printf 'touch_speed = 7\ntouch_tap = false\n' > "$DT/config/omg/desktop.toml"
    "$OMG_NATIVE" tests/desktop/touchpad.omg "$DT/touchpad.sock" > "$DT/touchpad.out" 2>&1 &
    dt_touchpad=$!
    tries=0
    while ! grep -q listens "$DT/touchpad.out" && [ $tries -lt 300 ]; do
        sleep 0.1
        tries=$((tries + 1))
    done
    rm -f "$DT/one"
    : > "$DT/screen.out"
    XDG_CONFIG_HOME="$DT/config" OMG_TOUCHPAD="$DT/touchpad.sock" dt_run screen "$DT/server" --screen --devices "$DT" &
    dt_pid=$!
    tries=0
    while ! grep -q '^ready' "$DT/screen.out" && [ $tries -lt 300 ]; do
        sleep 0.1
        tries=$((tries + 1))
    done
    {
        # from the middle of the screen, 30 to the left and 10 up, in two parts
        evdev 2 0 -20; evdev 0 0 0; evdev 2 0 -10; evdev 2 1 -10; evdev 0 0 0
        evdev 1 272 1; evdev 0 0 0; evdev 1 272 0; evdev 0 0 0        # the left button
        evdev 1 273 1; evdev 0 0 0; evdev 1 273 0; evdev 0 0 0        # and the right one
        evdev 2 8 -1; evdev 0 0 0                                     # the wheel
        evdev 2 6 1; evdev 2 6 -2; evdev 0 0 0                        # and to the sides
    } >&8
    {
        evdev 3 0 30000; evdev 3 1 30000; evdev 0 0 0
    } >&6
    sleep 0.3
    {
        # a tablet's pointer, at 120, 100 on the screen, and a click there
        evdev 1 272 1; evdev 3 0 9855; evdev 3 1 10959; evdev 0 0 0
        evdev 1 272 0; evdev 0 0 0
    } >&8
    sleep 0.3
    {
        evdev 1 42 1; evdev 1 30 1; evdev 1 30 2; evdev 1 30 0; evdev 1 42 0   # Shift and a, which repeats
        evdev 1 35 1; evdev 1 35 0                                             # h
    } >&7
    wait "$dt_pid"
    exec 7>&- 8>&- 6>&-
    assert_eq "a screen of its own: what the server says" \
        "$(printf '%s\n' ready "one: 200x100 at 100,85 front")" "$(cat "$DT/screen.out")"
    assert_eq "mouse and keyboard come from the devices" \
        "$(cat tests/desktop/screen.expected)" "$(dt_told "$DT/one")"
    wait "$dt_touchpad"
    assert_eq "the service for touchpads hears what the user has chosen, until they leave" \
        "$(printf '%s\n' listens '{"tap":false,"speed":7}' gone)" "$(cat "$DT/touchpad.out")"
    # byte 1664 * y + 4 * x: the bare screen, the window, the end of the last row
    assert_eq "the picture is where the screen is" "a56e3bff 40802000 499136" \
        "$(dt_bytes $((1664 * 5 + 20))) $(dt_bytes $((1664 * 120 + 800))) $(wc -c < "$DT/dev/fb0")"

    # Its pixels are not packed, so the first one is at byte 49, red first.
    assert_eq "a picture of it is saved" "PNG 400 300 3b6ea5" \
        "$(head -c 4 "$DT/screen.png" | tail -c 3)$(od -An -tu2 --endian=big -j 18 -N 2 "$DT/screen.png" | tr -s ' ')$(od -An -tu2 --endian=big -j 22 -N 2 "$DT/screen.png" | tr -s ' ') $(od -An -tx1 -j 49 -N 3 "$DT/screen.png" | tr -d ' ')"

    # One that was killed leaves its socket there, and the next one of the
    # same number has to get past it.
    for again in 1 2; do
        : > "$DT/again.out"            # what the first one said is not to be taken for the second one's
        "$DT/server" --display 187 > "$DT/again.out" 2>&1 &
        dt_pid=$!
        tries=0
        while ! grep -q . "$DT/again.out" && [ $tries -lt 400 ]; do
            sleep 0.05
            tries=$((tries + 1))
        done
        [ $again = 2 ] && dt_left="$(ls /tmp/.X11-unix/X187)"
        kill -$((again == 1 ? 9 : 15)) "$dt_pid"
        wait "$dt_pid" 2> /dev/null
    done
    assert_eq "a server starts where another one crashed" "DISPLAY=:187 /tmp/.X11-unix/X187 " \
        "$(cut -d ' ' -f 1 "$DT/again.out") $dt_left $(ls /tmp/.X11-unix/X187 2> /dev/null)"

    # The interpreter runs it too, only slower.
    rm -f "$DT/one" "$DT/two"
    dt_run user "$OMG_NATIVE" tools/desktop/server/server.omg
    assert_eq "the same user, with the server interpreted" \
        "$(cat tests/desktop/user.expected)" "$(cat "$DT/user.out")"
    assert_eq "secrets are for this user only, and gone afterwards" "700 " \
        "$(stat -c %a "$DT/omg-desktop") $(ls "$DT/omg-desktop")"
fi
