#!/bin/bash
# What the scripts here need from outside: do.sh DIR WHAT
DIR=$1
BIN="$(dirname "$0")"
toml="$DIR/home/.config/omg/desktop.toml"
# as an editor does it, so that nobody reads half a file
settings() {
    cat > "$toml.new" && mv "$toml.new" "$toml"
}
case $2 in
    other) exec "$BIN/other" Other 200 100 AA4422 "$DIR/other" ;;
    many) exec "$BIN/many" ;;
    backup) exec "$BIN/notify-send" Backup "All 214 files are safe." ;;
    later) exec "$BIN/notify-send" Later ;;
    speak) exec "$BIN/speak" "$DIR/spoken" ;;
    full) exec "$BIN/full" ;;
    deaf) exec "$BIN/deaf" ;;
    busy)
        printf '[Desktop Entry]\nType=Application\nName=Busy\nExec=%s/hang Work 208040 %s/wake\n' "$BIN" "$DIR" > "$DIR/data/applications/hang.desktop"
        settings <<< 'pinned = ["hang"]' ;;
    wake) : > "$DIR/wake" ;;
    # The service writes a report of a program that the shell did not start.
    report)
        at="$DIR/trouble/var/log/crash"
        prefix="$at/2026-12-26-110000-$(id -u)"
        echo unfinished > "$prefix-first.27.part"
        echo unfinished > "$prefix-second.28.txt.new"
        echo somebody > "$at/2026-12-26-110000-$(($(id -u) + 1))-other.29.txt"
        echo hidden > "$prefix-hidden.30.txt.new"
        chmod 000 "$prefix-hidden.30.txt.new"
        mv "$prefix-hidden.30.txt.new" "$prefix-hidden.30.txt"
        ln -s "$DIR/core" "$prefix-link.31.txt"
        mkfifo "$prefix-pipe.32.txt"
        if [ "$(id -u)" = 0 ]; then
            echo private > "$prefix-private.33.txt.new"
            chown 65534 "$prefix-private.33.txt.new" && mv "$prefix-private.33.txt.new" "$prefix-private.33.txt"
        fi
        exec "$BIN/omg-crash" --root "$DIR/trouble" --program 24 "$(id -u)" "$(id -g)" 1 1798286400 < "$DIR/core" ;;
    logs)
        if [ "$3" = "$DIR/trouble/var/log/crash/2026-12-26-120000-$(id -u)-stopped.24.txt" ]; then
            grep '^Program:' "$3" > "$DIR/opened"
        fi
        exec "$BIN/logs" --folder "$DIR/empty" "$3" ;;
    publish)
        at="$DIR/trouble/var/log/crash/2026-12-26-110000-$(id -u)-second.28.txt"
        mv "$at.new" "$at" ;;
    prune) rm "$DIR/trouble/var/log/crash/2026-12-26-110000-$(id -u)-second.28.txt" ;;
    memory)
        # VmRSS is an estimate. Its error can exceed the 100 KiB we look
        # for after 40 windows. Count the pages where Linux allows it.
        proc="/proc/$(cat "$DIR/pid")"
        rss=$(awk '/^Rss:/ { print $2 }' "$proc/smaps_rollup" 2>/dev/null)
        if [ -z "$rss" ]; then rss=$(awk '/^VmRSS:/ { print $2 }' "$proc/status"); fi
        [ -n "$rss" ] && echo "$3 $rss" >> "$DIR/memory" ;;
    # bytes in all and free, files in all and free
    disk) echo "$3 $4 $5 $6" > "$DIR/trouble/disks.new" && mv "$DIR/trouble/disks.new" "$DIR/trouble/disks" ;;
    # what the kernel says of disks that are not whole: three words for each
    omgfs)
        shift 2
        printf '%s %s %s\n' "$@" > "$DIR/trouble/omgfs.new"
        mv "$DIR/trouble/omgfs.new" "$DIR/trouble/omgfs" ;;
    # may the user check a disk?
    admin) if [ "$3" = yes ]; then : > "$DIR/trouble/omgfs.admin"; else rm "$DIR/trouble/omgfs.admin"; fi ;;
    # the terminal of the damage script: what it was told to run
    terminal) shift 2; echo "$*" > "$DIR/terminal" ;;
    # KiB in all and free
    meminfo) printf 'MemTotal: %s kB\nMemFree: 5 kB\nMemAvailable: %s kB\n' "$3" "$4" > "$DIR/trouble/meminfo.new" && mv "$DIR/trouble/meminfo.new" "$DIR/trouble/meminfo" ;;
    # starve PROGRAM [PID KB]: the kernel ends it, as nothing is left
    starve)
        pid=${4:-$(pgrep -f "^$BIN/$3 .*$DIR/")}
        echo "4,7,1000,-;[MEMORY] all of it is used, so program $pid ($3) has to end, which has ${5:-20000} KiB" >> "$DIR/trouble/kernel"
        [ -n "${4:-}" ] || kill -9 "$pid" ;;
    # battery STATUS PERCENT WATTS, one of 50 watt hours; or battery none
    battery)
        rm -rf "$DIR/trouble/power" "$DIR/trouble/power.new"
        mkdir -p "$DIR/trouble/power.new/AC" "$DIR/trouble/power.new/mouse" "$DIR/trouble/power.new/BAT0"
        cd "$DIR/trouble/power.new" || exit
        echo Mains > AC/type
        echo Battery > mouse/type; echo Device > mouse/scope; echo Discharging > mouse/status; echo 1 > mouse/capacity
        [ "$3" = none ] && rm -r BAT0
        [ "$3" = none ] || (cd BAT0 && echo Battery > type && echo "$3" > status && echo "$4" > capacity &&
            echo 50000000 > energy_full && echo $(($4 * 500000)) > energy_now && echo $(($5 * 1000000)) > power_now)
        mv "$DIR/trouble/power.new" "$DIR/trouble/power" ;;
    # for light.script: a key of the notebook makes the light that bright, and the rest
    lamp) echo "$3" > "$DIR/lamp.new" && mv "$DIR/lamp.new" "$DIR/lamp.key" ;;
    settings) settings <<< "${*:3}" ;;
    password) : > "$DIR/password"; : > "$DIR/lamp" ;;
    unlock) : > "$DIR/unlock" ;;
    dusk) kill "$(cat "$DIR/lamp.pid")" ;;
    # a phone, or a camera, is plugged in: phone PORT NUMBER MAKER MODEL [NAME OF ITS INTERFACE]
    phone)
        at="$DIR/trouble/new"
        mkdir -p "$at/$3/$3:1.0" "$DIR/trouble/usb"
        # a device, a configuration, and an interface of class 6, 1, 1 with an endpoint each way
        printf '\22\1\0\2\0\0\0\100\321\30\341\116\0\1\1\2\3\1\11\2\40\0\1\1\0\300\62\11\4\0\0\2\6\1\1\4\7\5\201\2\0\2\0\7\5\1\2\0\2\0' > "$at/$3/descriptors"
        for each in busnum:1 bConfigurationValue:1 speed:480 "devnum:$4" "manufacturer:$5" "product:$6"; do echo "${each#*:}" > "$at/$3/${each%%:*}"; done
        echo "$7" > "$at/$3/$3:1.0/interface"
        mv "$at/$3" "$DIR/trouble/usb"
        ln -s "$3/$3:1.0" "$DIR/trouble/usb/$3:1.0" ;;
    # a webcam is plugged in, and a program uses it, or no longer
    camera)
        at="$DIR/trouble/usb/$3"
        mkdir -p "$at/$3:1.0"
        echo "$4" > "$at/devnum"
        echo 0e > "$at/$3:1.0/bInterfaceClass"
        ln -s "$3/$3:1.0" "$DIR/trouble/usb/$3:1.0" ;;
    films) ln -s ../../../../bus/usb/drivers/usbfs "$DIR/trouble/usb/$3/$3:1.0/driver" ;;
    dark-again) rm "$DIR/trouble/usb/$3/$3:1.0/driver" ;;
    unplug) rm -r "$DIR/trouble/usb/$3:1.0" "$DIR/trouble/usb/$3" ;;
    files)
        printf '#!/bin/sh\necho "$1" > "%s/shows"\nexec "%s/other" Files 300 200 886644 "%s/shown"\n' "$DIR" "$BIN" "$DIR" > "$DIR/files"
        chmod +x "$DIR/files"
        printf '[Desktop Entry]\nType=Application\nName=Files\nExec=%s/files %%f\n' "$DIR" > "$DIR/data/applications/files.desktop" ;;
    space)
        printf '[Desktop Entry]\nType=Application\nName=Disk space\nExec=%s/other "Disk space" 300 200 886644 %s/space\n' "$BIN" "$DIR" > "$DIR/data/applications/space.desktop" ;;
    dark)
        settings <<< 'theme = "dark"
scale = 1.5
clock = "12"
wallpaper = "#204060"
pinned = ["echo"]' ;;
    picture)
        settings <<< "wallpaper = \"$DIR/half.png\"
pinned = [\"echo\"]" ;;
    wrong)
        settings <<< 'theme = "pink"
pinned = ["echo", "nobody"]
colour = 3' ;;
    program)
        sed -e 's/^Name=.*/Name=Echo two/' "$DIR/data/applications/echo.desktop" > "$DIR/data/applications/two.desktop"
        settings <<< 'pinned = ["two"]' ;;
    sticky)
        settings <<< 'theme = "dark"
contrast = true
sticky = true' ;;
    # the desktop speaks another language: language CODE. Paint has a name
    # in it, and writes down which one it is told to speak.
    language)
        printf '#!/bin/sh\necho "$OMG_LANGUAGE" > "%s/tongue"\nexec "%s/paint" Paint 200 150 CC8800 "%s/paint"\n' "$DIR" "$BIN" "$DIR" > "$DIR/tell"
        chmod +x "$DIR/tell"
        printf '[Desktop Entry]\nType=Application\nName=Paint\nName[de]=Malen\nName[ar]=رسم\nExec=%s/tell\n' "$DIR" > "$DIR/data/applications/paint.desktop"
        settings <<< "language = \"$3\"
pinned = [\"echo\"]" ;;
    german)
        settings <<< 'theme = "dark"
scale = 2.0
layout = "de"
pinned = ["echo"]' ;;
    french)
        settings <<< 'layout = "fr"
pinned = ["echo", "paint"]' ;;
    hindi) settings <<< 'layout = "in-hi"' ;;
    khmer) settings <<< 'layout = "kh"' ;;
    vietnamese) settings <<< 'layout = "vn"' ;;
    korean) settings <<< 'layout = "kr"' ;;
    chinese) settings <<< 'layout = "cn"' ;;
    zhuyin) settings <<< 'layout = "tw"' ;;
    japanese) settings <<< 'layout = "jp"' ;;
    russian)
        settings <<< 'layout = "ru"
pinned = ["echo"]

[keys]
p = "paint"' ;;
    install)
        printf '[Desktop Entry]\nType=Application\nName=Settings\nExec=%s/settings %%f\n' "$BIN" > "$DIR/data/applications/settings.desktop"
        settings <<< 'pinned = ["settings"]' ;;
    # what is in the pictures, when there are as many as that
    shots)
        until [ "$(ls "$DIR/home/Pictures" | grep -c 'png$')" -ge "$3" ]; do sleep 0.1; done
        "$BIN/shots" "$DIR/home/Pictures" | LC_ALL=C sort > "$DIR/shots.new"
        mv "$DIR/shots.new" "$DIR/shots-$3" ;;
    viewer)
        printf '#!/bin/sh\necho "$1" > "%s/which"\nexec "%s/other" Shown 300 200 886644 "%s/shown"\n' "$DIR" "$BIN" "$DIR" > "$DIR/viewer"
        chmod +x "$DIR/viewer"
        printf '[Desktop Entry]\nType=Application\nName=Pictures\nExec=%s/viewer %%F\n' "$DIR" > "$DIR/data/applications/pictures.desktop" ;;
    nowhere)
        mv "$DIR/home/Pictures" "$DIR/before"
        : > "$DIR/home/Pictures"
        echo yes > "$DIR/gone" ;;
    # a program for the keys for music: it writes down what it is told
    player)
        printf '#!/bin/sh\necho "$@" >> "%s/songs"\n' "$DIR" > "$DIR/player"
        chmod +x "$DIR/player"
        printf '[Desktop Entry]\nType=Application\nName=Songs\nExec=%s/player %%F\nX-OMG-MusicKeys=true\n' "$DIR" > "$DIR/data/applications/songs.desktop"
        echo installed > "$DIR/songs" ;;
    # the calendar, with something today and tomorrow, and what it is told to show
    agenda)
        printf '[Desktop Entry]\nType=Application\nName=Calendar\nExec=%s/do.sh %s day %%U\n' "$BIN" "$DIR" > "$DIR/data/applications/calendar.desktop"
        "$BIN/omg-agenda" add Tea "$(date +%Y-%m-%d)" > "$DIR/added"
        "$BIN/omg-agenda" add Dentist "$(date -d tomorrow +%Y-%m-%d)" 10:00 11:00 >> "$DIR/added" ;;
    day)
        [ "$3" = "--day=$(date +%Y-%m-%d)" ] && echo today > "$DIR/opened"
        exec "$BIN/other" Calendar 300 200 886644 "$DIR/shown" ;;
    next) sed -n '/region\|grid/,$p' "$DIR/said" | grep -v '20[0-9][0-9]' > "$DIR/next" ;;
    tone) echo $$ > "$DIR/tone.pid"; exec "$BIN/tone" 60 ;;
    quiet) kill "$(cat "$DIR/tone.pid")" ;;
    silence) kill "$(cat "$DIR/pulse.pid")" ;;
    # a program that records until it is told to stop, and the page of the settings
    listen) cd "$DIR" && exec "$BIN/record" --quiet "$3.wav" ;;
    page) OMG_OUTLINE="$DIR/page" exec "$BIN/settings" sound ;;
    # microphones that hear the same all the time: "mics one", "mics two" or "mics none"
    mics)
        mkdir -p "$DIR/cards/dev" "$DIR/cards/proc/asound"
        for n in "" 1; do
            : >> "$DIR/cards/dev/dsp$n"
            [ -e "$DIR/cards/dev/dsp$n.mic" ] || head -c 40000000 /dev/zero | tr '\0' @ > "$DIR/cards/dev/dsp$n.mic"
        done
        printf ' 0 [HDA            ]: HDA-Intel - HD Audio\n                      %s48000 Hz, 16 bits, 2 channels\n' "$([ "$3" = none ] || echo "with a microphone, ")" > "$DIR/cards/new"
        [ "$3" != two ] || printf ' 1 [USB            ]: USB-Audio - Desk Microphone\n                      only a microphone, 48000 Hz, 16 bits, 1 channel\n' >> "$DIR/cards/new"
        mv "$DIR/cards/new" "$DIR/cards/proc/asound/cards" ;;
    # which sound cards there are: "cards both", "cards one" or "cards none"
    cards)
        mkdir -p "$DIR/cards/dev" "$DIR/cards/proc/asound"
        : > "$DIR/cards/new"
        [ "$3" = none ] || echo " 0 [HDA            ]: HDA-Intel - HD Audio" >> "$DIR/cards/new"
        [ "$3" = both ] && echo " 1 [USB            ]: USB-Audio - Test Headset" >> "$DIR/cards/new"
        : >> "$DIR/cards/dev/dsp"; : >> "$DIR/cards/dev/dsp1"
        mv "$DIR/cards/new" "$DIR/cards/proc/asound/cards" ;;
    # an adapter for wireless networks: "adapter in", "adapter out" and "adapter ready", with
    # its file; and which networks there are, see tests/wifi/serving.omg
    adapter)
        : > "$DIR/trouble/may"
        case $3 in
            in) : > "$DIR/trouble/plugged" ;;
            out) rm "$DIR/trouble/plugged" ;;
            ready) echo good > "$DIR/trouble/adapter.bin" ;;
        esac ;;
    air)
        : > "$DIR/air.new"
        for name in "${@:3}"; do
            case $name in
                Home) echo 'Home|wpa2|6|-52|a good password' ;;
                Changed) echo 'Home|wpa2|6|-52|another password' ;;
                Cafe) echo 'Cafe|open|1|-70|' ;;
                Office) echo 'Office|wpa3|11|-80|not to be told' ;;
            esac >> "$DIR/air.new"
        done
        mv "$DIR/air.new" "$DIR/trouble/points" ;;
    kill) kill -9 "$(cat "$DIR/pid")" ;;
esac
