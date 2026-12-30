#!/bin/bash
# The shell of the OMG desktop (tools/desktop/shell) on the window server,
# with a user made of text (tools/desktop/server/script.omg). The shell
# writes down what a screen reader would say about its windows, and the
# scripts wait for that and print it.
#
#   parts     installed programs, settings, zones of time: no screen
#   entries   can all that comes with the system be started? With pictures
#   launcher  which programs it lists, how one is found, what closes it
#   bar       buttons, menus, the logo key, more windows than have room
#   messages  from commands and programs, also nonsense
#   settings  that change while it runs
#   follow    what the window server makes of them: frames, keys, pointer;
#             and the window to change them with (tools/apps/settings)
#   volume    the loudspeaker in the bar and the page of the settings, with
#             the sound server tools/desktop/sound; a second sound card, and none
#   watched   signs in the bar while a program records or uses a camera, and
#             the microphones in the settings
#   wireless  the networks in the bar, with the service tools/wifi and access
#             points that do not exist
#   songs     the keys for music are told to the program for them
#   keyboards two alphabets on one, and digits that need Shift
#   typing    writing with an input method
#   language  German, and Arabic with everything on the other side
#   crash     the shell is killed and comes back
#   reports   new crash reports and the button that opens them in Logs
#   leave     out of the desktop, with a window that does not close
#   silent    a program that does not answer: waiting, and ending it
#   trouble   a disk that fills up, a battery that runs down, and no memory left
#   damage    disks that the kernel has found damage on
#   light     how bright the screen is, and that it is dark when nobody is there
#   phones    a camera and phones on USB
#   agenda    what the month of the clock shows of the calendars, and the way into them
#   print     pictures of the screen and of a window with the key Print
#   memory    windows, messages and the calendar 40 times: it gives all back
#
# Linux only, like the server.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

DS="$TMPDIR_TEST/desktop-shell"

# ds_build <name> <source>
ds_build() {
    "$OMG_NATIVE" --build "$2" "$DS/bin/$1" > "$DS/$1.log" 2>&1 || cat "$DS/$1.log"
}

# ds_app <file> <name> <comment> <command> <keywords>
ds_app() {
    printf '[Desktop Entry]\nType=Application\nName=%s\nComment=%s\nExec=%s\nKeywords=%s\n' "$2" "$3" "$4" "$5" \
        > "$at/data/applications/$1.desktop"
}

# ds_run <script>: a desktop of its own for it, and a home. What it
# printed goes to <script>.out, the exit code after it.
ds_run() {
    local at="$DS/$1"
    mkdir -p "$at/home/.config/omg" "$at/data/applications" "$at/run"
    printf '# mine\npinned = ["echo"]\n\n[keys]\np = "paint"\n' > "$at/home/.config/omg/desktop.toml"
    ds_app echo Echo "Says what it hears" "$DS/bin/echo Echo 300 200 66AA88 $at/echo" ""
    ds_app paint Paint "Draws pictures" "$DS/bin/paint Paint 200 150 CC8800 $at/paint" "talk;"
    [ "$1" != memory ] || ds_app calendar Calendar "" "$DS/bin/other" ""
    ds_app bad "Bad end" "Ends with an error" "/bin/sh -c \"exit 3\"" ""
    if [ "$1" = crash ]; then
        # What starts with every login, once, also when the shell starts twice: one of ours,
        # one for another desktop, and one of the system that the person does not want.
        mkdir -p "$at/home/.config/autostart" "$at/etc/autostart"
        for name in ours others; do printf '[Desktop Entry]\nType=Application\nName=%s\nExec=/bin/sh -c "echo %s >> %s/began"\n' "$name" "$name" "$at" > "$at/etc/autostart/$name.desktop"; done
        echo "OnlyShowIn=GNOME;" >> "$at/etc/autostart/others.desktop"
        sed 's/ours/unwanted/g' "$at/etc/autostart/ours.desktop" > "$at/etc/autostart/unwanted.desktop"
        printf '[Desktop Entry]\nHidden=true\n' > "$at/home/.config/autostart/unwanted.desktop"
    fi
    if [ "$1" = reports ]; then
        mkdir -p "$at/trouble/var/log/crash" "$at/empty"
        echo old > "$at/trouble/var/log/crash/2026-12-26-105959-$(id -u)-old.23.txt"
        gzip -dc tests/crash/stopped.core.gz > "$at/core"
        ds_app logs Logs "Read the report" "$DS/bin/do.sh $at logs %f" ""
    fi
    if [ "$1" = damage ]; then
        ds_app terminal Terminal "Types commands" "$DS/bin/do.sh $at terminal" ""
        echo "Categories=System;TerminalEmulator;" >> "$at/data/applications/terminal.desktop"
    fi
    printf '#!/bin/sh\necho $$ > "%s/pid"\nexec "%s/bin/omg-shell" --outline "%s/said"\n' "$at" "$DS" "$at" > "$at/session"
    chmod +x "$at/session"
    [ -e "$DS/half.png" ] && cp "$DS/half.png" "$at/"
    if [ "$1" = memory ]; then
        bash tests/desktop-shell/memory.sh
    else
        cat "tests/desktop-shell/$1.script"
    fi | sed -e "s|DIR|$at|g" -e "s|BIN|$DS/bin|g" > "$at/script"
    local sound=""
    if [ "$1" = volume ] || [ "$1" = watched ]; then
        bash "$DS/bin/do.sh" "$at" $([ "$1" = volume ] && echo cards one || echo mics one)
        "$DS/bin/soundd" --socket "$at/pulse" --out "cards:$at/cards" > /dev/null 2>&1 &
        sound=$!
        echo "$sound" > "$at/pulse.pid"
    fi
    local lamp=""
    if [ "$1" = light ]; then
        # The program that locks the screen is beside the shell.
        mkdir -p "$at/bin"
        cp "$DS/bin/omg-shell" "$at/bin/"
        printf '#!/bin/sh\nexec "%s/bin/lamp" "%s" lock\n' "$DS" "$at" > "$at/bin/omg-greeter"
        chmod +x "$at/bin/omg-greeter"
        sed -i "s|$DS/bin/omg-shell|$at/bin/omg-shell|" "$at/session"
        export OMG_POWER="$at/power.socket" OMG_LOGIN="$at/login.socket"
        : > "$at/lamp"
        "$DS/bin/lamp" "$at" > "$at/lamp.log" 2>&1 &
        lamp=$!
        echo "$lamp" > "$at/lamp.pid"
    fi
    # the disk, the battery and the networks of this machine are none of our business
    mkdir -p "$at/trouble/run"
    local air=""
    if [ "$1" = wireless ]; then
        bash "$DS/bin/do.sh" "$at" air Home Cafe
        "$DS/bin/air" "$at/trouble" > "$at/air" 2>&1 &
        air=$!
    fi
    [ "$1" != phones ] || bash "$DS/bin/do.sh" "$at" phone 1-2 3 Canon "Canon EOS 80D"
    OMG_TROUBLE="$at/trouble" PULSE_SERVER="unix:$at/pulse" HOME="$at/home" XDG_RUNTIME_DIR="$at/run" XDG_DATA_HOME="$at/data" XDG_DATA_DIRS=/nowhere XDG_CONFIG_DIRS="$at/etc" USER=ada TZ=UTC \
        "$DS/bin/omg-desktop" --script "$at/script" --session "$at/session" >> "$at/log" 2>&1
    echo "ended with $?" >> "$at/log"
    [ -z "$sound$air$lamp" ] || kill $sound $air $lamp 2> /dev/null
    # the time is another one every time
    desktop_log "$at/log" | sed -E -e "s|$at|DIR|g" -e 's/button "[0-9]{1,2}:[0-9]{2}( [AP]M)?"/button "TIME\1"/; s/Screenshot [-0-9]{10} [.0-9]{8}( \([0-9]\))?/Screenshot NOW/' > "$DS/$1.out"
}

# ds_check <script> <what it is about>
ds_check() {
    assert_eq "$2" "$(cat "tests/desktop-shell/$1.expected")" "$(cat "$DS/$1.out")"
}

section "Desktop: the shell (tools/desktop/shell)"

if ! omg_linux; then
    echo "  (skipped: the window server runs on Linux only)"
else
    mkdir -p "$DS/bin"
    export OMG_FONTS="$REPO_ROOT/tools/draw/fonts"
    unset XDG_CONFIG_HOME LANG
    cp tests/desktop-shell/do.sh "$DS/bin/"
    cp -r tests/desktop-shell/files "$DS/apps"
    cp -r tests/desktop-shell/own "$DS/own"

    assert_eq "omg --check finds nothing wrong" "" \
        "$("$OMG_NATIVE" --check tools/desktop/shell/shell.omg 2>&1)"
    assert_eq "all programs build" "" "$(
        ds_build omg-desktop tools/desktop/server/server.omg &
        ds_build omg-shell tools/desktop/shell/shell.omg &
        ds_build omg-crash tools/crash/crash.omg &
        ds_build logs tools/apps/logs/logs.omg &
        ds_build notify-send tools/desktop/notify-send.omg &
        ds_build echo tests/desktop/echo.omg &
        ds_build parts tests/desktop-shell/parts.omg &
        ds_build deaf tests/desktop-shell/deaf.omg &
        ds_build hang tests/desktop/hang.omg &
        ds_build full tests/desktop-shell/full.omg &
        ds_build speak tests/desktop-shell/speak.omg &
        ds_build settings tools/apps/settings/settings.omg &
        ds_build many tests/desktop-shell/many.omg &
        ds_build soundd tools/desktop/sound/soundd.omg &
        ds_build record tools/desktop/sound/record.omg &
        ds_build tone tests/desktop-shell/tone.omg &
        ds_build lamp tests/desktop-shell/lamp.omg &
        ds_build shots tests/desktop-shell/shots.omg &
        ds_build air tests/wifi/serving.omg &
        ds_build omg-agenda tools/calendar/agenda.omg &
        wait)"

    # one program under three names, since a window says whose it is
    cp "$DS/bin/echo" "$DS/bin/paint"
    cp "$DS/bin/echo" "$DS/bin/other"
    # The shell only looks whether it is there.
    : > "$DS/bin/omg-folder"

    mkdir -p "$DS/usr/lib/services"
    OMG_TROUBLE="$DS/absent" XDG_DATA_HOME="$REPO_ROOT/tools/desktop/usr/share" "$DS/bin/parts" "$DS" > "$DS/parts.all" 2>&1
    sed "s|$DS|DIR|g" "$DS/parts.all" > "$DS/parts.out"
    ds_check parts "programs, settings and zones of time"

    "$OMG_NATIVE" tools/desktop/icons/make_icons.omg "$DS/icons" > /dev/null
    assert_eq "every program has an entry and a picture" "all of them" \
        "$("$OMG_NATIVE" tests/desktop-shell/entries.omg "$DS/icons" 2>&1)"

    for name in launcher bar messages settings follow volume light watched wireless songs keyboards typing language keys crash reports leave silent trouble damage phones print agenda memory; do ds_run $name & done
    wait
    ds_check launcher "the launcher finds programs and starts them"
    ds_check bar "the bar shows windows, and its menus and the logo key work"
    ds_check messages "messages come up and go away"
    assert_eq "programs that send nonsense get an answer" \
        "$(cat tests/desktop-shell/spoken.expected)" "$(cat "$DS/messages/spoken")"
    ds_check settings "settings change while it runs"
    ds_check follow "frames, keyboard and pointer follow them too"
    ds_check volume "the volume, for everything and for one program"
    ds_check light "how bright the screen is, and its light when nobody is there"
    ds_check watched "a sign while a program listens or a camera is on, and the microphones"
    ds_check wireless "wireless networks, from no adapter to one that is pulled out"
    ds_check songs "the keys for music"
    ds_check keyboards "the bar says which alphabet is on, and numbers are keys"
    ds_check typing "Korean, Chinese and Japanese are written in the launcher"
    ds_check language "the desktop turns into German, and into Arabic from right to left"
    ds_check keys "all of it without a mouse, and keys one after the other"
    ds_check crash "the shell comes back after a crash and knows the windows"
    ds_check reports "new crash reports can be opened in Logs, only by the right user"
    ds_check leave "logging out asks about a window that does not close"
    ds_check silent "a program that does not answer can be ended"
    ds_check trouble "a disk that is nearly full, a battery that is nearly empty, and no memory left"
    ds_check damage "a disk that should be checked, or that takes nothing any more"
    ds_check phones "a phone that is plugged in is offered to be looked into"
    ds_check print "the key Print saves pictures of the screen and of a window"
    ds_check agenda "the clock shows what comes next, and opens the calendar"
    # 40 windows were 160 KB, before what is made for each was given back
    assert_eq "windows, messages and the calendar leave no memory behind" "window message calendar " \
        "$(awk 'NR > 1 { printf "%s ", $2 - last < 100 ? $1 : $1 " +" $2 - last " KB" } { last = $2 }' "$DS/memory/memory")"
    assert_eq "nothing is left behind" "" "$(find "$DS"/*/run -type s -o -name 'display-*')"
fi
