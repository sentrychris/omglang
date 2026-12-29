#!/bin/bash
# The screen reader (tools/desktop/reader): what somebody hears who uses
# the desktop with nothing but keys. The voice is another suite, `speech`.
#
# The real window server, reader and programs, with a user made of text
# (tools/desktop/server/script.omg). The reader writes down what it would
# say, a line with a number for each text, and the scripts wait for the
# line that a key must bring. So every line of NAME.expected is in the right
# place, and nothing is said that should not be.
#
#   toolkit   every control of the toolkit: tools/ui/gallery
#   shell     the launcher, the bar, its calendar and a message; the keys
#             of the reader
#   terminal  what is typed, and what programs write
#   web       a page in the browser: page.html
#   asked     what the browser itself asks: files for a page, a name and a
#             password for a server (asked.html, tests/browser/server.omg)
#   settings  the page of the settings for all of this
#   edit      a text in the editor
#   print     the same text on paper: a printer that is made up (tests/print)
#   network   folders of other computers: a password, a key, what is open
#   files     folders and files, chosen and searched for
#   music     albums, and one of them opened
#   long      a page with more in it than can be told at once
#   kept      the keys, where the settings cannot be written
#   tongues   the settings in German, then in each language down to Japanese
#   foreign   a page in French with a few words in German: foreign.html
#   trouble   a program that does not answer, a full disk and what takes the
#             room on it (tools/apps/space), a battery
#   spy       what other programs cannot find out, and programs that say
#             nonsense about themselves
#   braille, braille-web, braille-term     a text, a page and a terminal for
#             somebody with a Braille display, which does not exist
#             (tests/braille/things.omg); the first two without a voice, and
#             everything is done with the keys of the display
#   braille-view   the picture of a display on the screen
#
# The voice itself is tried once (speaking.omg): the sound server ends while
# it speaks, and there is another one later.
#
# With READER_KEEP=1 what was heard becomes what is expected: look at the
# difference before it is committed.
#
# Linux only, like the server. The login screen and the locked one are in
# the suite `login`.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

RD="$TMPDIR_TEST/reader"

# rd_build <name> <source>
rd_build() {
    "$OMG_NATIVE" --build "$2" "$RD/bin/$1" > "$RD/$1.log" 2>&1 || cat "$RD/$1.log"
}

# rd_app <file> <name> <comment> <command>
rd_app() {
    printf '[Desktop Entry]\nType=Application\nName=%s\nComment=%s\nExec=%s\n' "$2" "$3" "$4" > "$at/data/applications/$1.desktop"
}

# rd_run <script> <program> [argument]...: with a home of its own. What was
# heard goes to <script>.out, and after it what went wrong.
rd_run() {
    local at="$RD/$1"
    # the disk and the battery of this machine are none of our business
    mkdir -p "$at/home/.config/omg" "$at/data/applications" "$at/run" "$at/trouble"
    [ "$1" = kept ] && mkdir "$at/home/.config/omg/desktop.toml.new"
    printf 'reader = %s\npinned = ["editor"]\n' "${reader:-true}" > "$at/home/.config/omg/desktop.toml"
    [ -z "${language:-}" ] || echo "language = \"$language\"" >> "$at/home/.config/omg/desktop.toml"
    rd_app editor "Text Editor" "Write a letter" "$RD/bin/gallery"
    rd_app toolkit Toolkit "" "$RD/bin/gallery"
    cp tests/reader/letter.txt "$at/letter"
    mkdir "$at/home/Documents" "$at/home/Music"
    cp tests/reader/letter.txt "$at/home/letter.txt"
    cp tests/reader/letter.txt "$at/home/notes.txt"
    touch -d "2020-02-03 04:05" "$at/home"/*
    if [ "$1" = music ]; then "$RD/bin/songs" "$at/home/Music"; fi
    if [ "$1" = trouble ]; then
        rd_app space "Disk space" "" "$RD/bin/space $at/films"
        mkdir -p "$at/films/Long"
        head -c 3000000 /dev/urandom > "$at/films/Long/one.film"
        head -c 500000 /dev/urandom > "$at/films/short.film"
    fi
    if [ "$1" = print ]; then
        printf '[printer."Office Laser"]\nuri = "ipp://127.0.0.1:%s/ipp/print"\n' "$PRINTER_PORT" > "$at/home/.config/omg/printers.toml"
    fi
    printf '#!/bin/sh\ncd "%s"; exec env -i PATH="$PATH" TERM=xterm PS1="\\$ " HISTFILE=/dev/null PROMPT_COMMAND="echo yes > ready" bash --norc --noprofile\n' "$at" > "$at/sh"
    printf '#!/bin/sh\necho "contrast = true" >> "%s/home/.config/omg/desktop.toml"\n' "$at" > "$at/more"
    printf '#!/bin/sh\necho "braille_view = true" >> "%s/home/.config/omg/desktop.toml"\n' "$at" > "$at/view"
    chmod +x "$at/sh" "$at/more" "$at/view"
    sed -e "s|DIR|$at|g" -e "s|BIN|$RD/bin|g" -e "s|PAGE|$REPO_ROOT/tests/reader/page.html|" \
        -e "s|TODAY|$(date -u '+%A, %-d %B %Y')|" -e "s|LASTMONTH|$(date -u -d "$(date -u +%Y-%m-15) -1 month" '+%B %Y')|" "tests/reader/$1.script" > "$at/script"
    local usb=()
    if [[ "$1" = braille* ]]; then
        mkdir "$at/usb"
        cp "$RD/bin/stand_in" "$at/usb/talk"
        usb=(--usb "$at/usb")
        mv "$at/script" "$at/steps"
        "$RD/bin/user" script "$at/steps" "$at/usb" "$RD/bin/user" > "$at/script"
        touch "$at/heard"
    fi
    HOME="$at/home" SHELL="$at/sh" XDG_RUNTIME_DIR="$at/run" XDG_DATA_HOME="$at/data" XDG_DATA_DIRS=/nowhere XDG_CONFIG_DIRS=/nowhere OMG_LANGUAGE="${language:-}" PULSE_SERVER="unix:$at/none" OMG_TROUBLE="$at/trouble" USER=ada TZ=UTC \
        timeout 200 "$RD/bin/omg-desktop" --script "$at/script" "${usb[@]}" --reader "$RD/bin/omg-reader --log $at/heard --patience 5000" --run "${@:2}" > "$at/log" 2>&1
    # the time is another one every time, and a file takes another room on
    # each kind of disk
    { cat "$at/heard"; desktop_log "$at/log"; } 2>&1 |
        sed -E -e "s|$at|DIR|g" -e "s|$REPO_ROOT|REPO|g" -e 's/ [0-9]{2}:[0-9]{2}, button, .*/ TIME, button, DATE/' -e 's/, table, [A-Z][a-z]+ [0-9]{4}$/, table, MONTH/' \
        -e 's/, Today [0-9]{2}:[0-9]{2}, /, TODAY, /' -e '/^[0-9]+ Line [0-9]+ has /d' -e 's/^([0-9]+) (January|February|March|April|May|June|July|August|September|October|November|December) [0-9]{4}$/\1 MONTH/' \
        -e 's/[0-9.]+ [kM]B/ROOM/g' -e '/ROOM/s/[0-9]+%/PART/' -e 's/(says nonsense: [A-Za-z]+): .*/\1/' > "$RD/$1.out"
}

# rd_soundd, rd_until <line> <file>, rd_speaking: for the voice
rd_soundd() { "$RD/bin/soundd" --socket "$RD/voice.sock" --out none > "$RD/soundd.out" 2>&1 & }
rd_until() {
    local i
    for ((i = 0; i < 600; i++)); do
        grep -q -- "$1" "$2" 2> /dev/null && return
        sleep 0.05
    done
}
rd_speaking() {
    local server speaking
    rd_soundd
    server=$!
    rd_until listening "$RD/soundd.out"
    PULSE_SERVER="unix:$RD/voice.sock" "$RD/bin/speaking" > "$RD/speaking.out" 2>&1 &
    speaking=$!
    rd_until "it speaks" "$RD/speaking.out"
    kill $server
    wait $server
    rd_until "gone" "$RD/speaking.out"
    rd_soundd
    server=$!
    wait $speaking
    kill $server
    wait $server
}

# rd_check <script> <what it is about>
rd_check() {
    [ -z "${READER_KEEP:-}" ] || cp "$RD/$1.out" "tests/reader/$1.expected"
    assert_eq "$2" "$(cat "tests/reader/$1.expected")" "$(cat "$RD/$1.out")"
}

section "Desktop: the screen reader (tools/desktop/reader)"

if [ "$(uname -s)" != Linux ] || [ "$(uname -m)" != x86_64 ]; then
    echo "  (skipped: the window server runs on Linux only)"
else
    mkdir -p "$RD/bin"
    export OMG_FONTS="$REPO_ROOT/tools/draw/fonts"
    unset XDG_CONFIG_HOME LANG OMG_SCALE OMG_THEME

    assert_eq "omg --check finds nothing wrong" "" "$("$OMG_NATIVE" --check tools/desktop/reader/reader.omg 2>&1)"
    assert_contains "a terminal, whatever is seen of it while a program writes" "PASS [words]" "$("$OMG_NATIVE" tests/reader/words_test.omg 2>&1)"
    assert_eq "all programs build" "" "$(
        rd_build omg-desktop tools/desktop/server/server.omg &
        rd_build omg-reader tools/desktop/reader/reader.omg &
        rd_build omg-shell tools/desktop/shell/shell.omg &
        rd_build notify-send tools/desktop/notify-send.omg &
        rd_build omg-braille-view tools/desktop/reader/viewer.omg &
        wait
        rd_build gallery tools/ui/gallery/gallery.omg &
        rd_build settings tools/apps/settings/settings.omg &
        rd_build term tools/apps/term/term.omg &
        rd_build edit tools/apps/edit/edit.omg &
        rd_build files tools/apps/files/files.omg &
        rd_build browser tools/browser/browser.omg &
        rd_build spy tests/reader/spy.omg &
        rd_build space tools/apps/space/space.omg &
        rd_build hang tests/desktop/hang.omg &
        rd_build music tools/apps/music/music.omg &
        rd_build songs tests/reader/songs.omg &
        rd_build stand_in tests/braille/stand_in.omg &
        rd_build user tests/braille/user.omg &
        rd_build soundd tools/desktop/sound/soundd.omg &
        rd_build speaking tests/reader/speaking.omg &
        rd_build omg-print tools/print/print.omg &
        rd_build printer tests/print/printer.omg &
        rd_build folders tests/folders/window_test.omg &
        rd_build site tests/browser/server.omg &
        wait)"
    cp tests/desktop-shell/do.sh "$RD/bin/"

    # nobody else's printers
    export OMG_NAMES_PORT=9
    mkdir -p "$RD/printer"
    for try in 1 2 3 4 5; do
        PRINTER_PORT=$((20000 + RANDOM % 12000))
        "$RD/bin/printer" "$PRINTER_PORT" "$RD/printer" office > /dev/null 2>&1 < /dev/null &
        PRINTER_PID=$!
        disown "$PRINTER_PID"                  # not one that `wait` waits for
        for _ in $(seq 50); do
            grep -q ready "$RD/printer/log" 2> /dev/null && break 2
            kill -0 "$PRINTER_PID" 2> /dev/null || break
            sleep 0.1
        done
    done

    # a server that wants to know who it is
    for try in 1 2 3 4 5; do
        SITE_PORT=$((20000 + RANDOM % 12000))
        "$RD/bin/site" "$SITE_PORT" > /dev/null 2>&1 < /dev/null &
        SITE_PID=$!
        disown "$SITE_PID"
        for _ in $(seq 50); do
            [ -n "$(curl -s -m 2 "http://127.0.0.1:$SITE_PORT/ready" 2> /dev/null)" ] && break 2
            kill -0 "$SITE_PID" 2> /dev/null || break
            sleep 0.1
        done
    done
    sed "s/PORT/$SITE_PORT/" tests/reader/asked.html > "$RD/asked.html"

    rd_run toolkit "$RD/bin/gallery" &
    rd_run shell "$RD/bin/omg-shell" &
    # these two switch it on when the program is ready
    reader=false rd_run terminal "$RD/bin/term" &
    reader=false rd_run web "$RD/bin/browser" "$REPO_ROOT/tests/reader/page.html" &
    rd_run settings "$RD/bin/settings" &
    rd_run edit "$RD/bin/edit" "$RD/edit/letter" &
    rd_run signs "$RD/bin/edit" "$RD/signs/letter" &
    rd_run files "$RD/bin/files" "$RD/files/home" &
    rd_run music "$RD/bin/music" &
    wait
    awk 'BEGIN {
        print "<title>A long page</title><a href=\"#\">Contents</a>"
        for (i = 0; i < 14000; i++) print "<p>Line " i " has some words in it that nobody needs to hear at all, not even once." (i == 9000 ? " <a href=\"#\">Here</a> it ends." : "")
    }' > "$RD/long.html"
    rd_run long "$RD/bin/browser" "$RD/long.html" &
    rd_speaking &
    reader=false rd_run kept "$RD/bin/gallery" &
    reader=false rd_run asked "$RD/bin/browser" "$RD/asked.html" &
    rd_run spy "$RD/bin/gallery" &
    rd_run trouble "$RD/bin/omg-shell" &
    language=de rd_run tongues "$RD/bin/settings" &
    reader=false rd_run foreign "$RD/bin/browser" "$REPO_ROOT/tests/reader/foreign.html" &
    reader=false rd_run braille "$RD/bin/edit" "$RD/braille/letter" &
    reader=false language=de rd_run braille-web "$RD/bin/browser" "$REPO_ROOT/tests/reader/page.html" &
    reader=false rd_run braille-term "$RD/bin/term" &
    reader=false rd_run braille-view "$RD/bin/edit" "$RD/braille-view/letter" &
    rd_run print "$RD/bin/edit" "$RD/print/letter" &
    rd_run network "$RD/bin/folders" --show "$RD/network" &
    wait
    kill "$PRINTER_PID" "$SITE_PID"
    rd_check toolkit "every control says what it is, and what happens to it"
    rd_check shell "the launcher, the bar and messages; the reader's own keys"
    rd_check terminal "a terminal: typing, output, earlier commands"
    rd_check web "a web page: links, fields, a message, and searching"
    rd_check settings "the settings for it"
    rd_check signs "emoji and signs by their names"
    rd_check edit "a text in the editor, without the number of the line after each key"
    # drawing the pages takes long enough to be said, or not
    sed -i -E -e '/ (busy|[0-9]+%)$/d' -e 's/^[0-9]+ //' "$RD/print.out"
    rd_check print "a text is printed, after a mistake that is said"
    assert_contains "two copies of it come out" "copies=2" "$(cat "$RD/printer/log")"
    # It says that it is busy for as long as that takes. On a slow machine the letters of a
    # password come one by one, or the next window is there before they are said, or before
    # the field below it is.
    sed -i -E -e '/ (busy|star)$/d' -e '/ Connecting to /d' -e '/ Address, edit, (smb:.*photos|sftp:\/\/new\/), selected$/d' \
        -e 's/^[0-9]+ //' "$RD/network.out"
    rd_check network "folders of other computers: a wrong password, a key, what is open"
    rd_check files "files: rows, several of them, a new folder, an empty one, a search"
    rd_check music "the music player: albums, and the songs of one"
    # whether the reader is there before the page is another matter each time
    sed -i -E -e '/ Loading$/d' -e 's/^[0-9]+ //' -e 's/^OMG browser$/A long page/' "$RD/long.out"
    uniq "$RD/long.out" > "$RD/long.once" && mv "$RD/long.once" "$RD/long.out"
    rd_check long "reading on in a very long page, from the link that has the keyboard"
    sed -i "s/localhost:$SITE_PORT/SITE/" "$RD/asked.out"
    rd_check asked "the browser's own questions: files for a page, a name and a password for a server"
    rd_check kept "what the keys have changed stays, also where it cannot be written down"
    rd_check tongues "the reader speaks the language of the desktop, also when that changes"
    rd_check foreign "a page in another language, and words of a third one in it"
    assert_eq "the voice goes on when there is a sound server again" \
        $'it speaks\nthe sound is gone\nit speaks again\nall is said\nand the sound is let go' "$(cat "$RD/speaking.out" 2>&1)"
    rd_check trouble "a program that hangs, a full disk, what is on it, a battery"
    rd_check braille "a text, read and written on a Braille display"
    assert_eq "... and what was written is in the file" "all is well. Or 12? little " "$(sed -n 3p "$RD/braille/letter")"
    rd_check braille-web "a page on a display with two rows, in German"
    rd_check braille-term "a terminal with voice and display"
    rd_check braille-view "the picture of a display on the screen, and clicks on it"
    rd_check spy "programs that say nonsense are only named"
    [ -z "${READER_KEEP:-}" ] || cp "$RD/spy/spied" tests/reader/spied.expected
    assert_eq "only the reader is told what the user does" "$(cat tests/reader/spied.expected)" "$(cat "$RD/spy/spied" 2>&1)"
fi
