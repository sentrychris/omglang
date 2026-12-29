#!/bin/bash
# All of OMG OS on one disk (tools/os/build_system.omg), started in QEMU.
#
# tests/os-boot.sh is about the kernel, with small programs made for it. Here
# the machine starts as it does for a person: /bin/init, the login service,
# the window server. Ada, the first user, chooses a name and a password and
# gets the shell of the desktop. Then she opens the launcher, starts a
# program, writes a line in the text editor and saves it. A script inside
# the machine (tests/os-system/inside.sh) waits for each of these, runs the
# test of the file commands and the compiler there, lets two programs play at
# once, and switches the machine off. What is on the disk afterwards is
# compared, and what its sound card has played.
#
# The clock of the machine is a day wrong, and a time server on this computer
# (tests/timed/server.omg) is the only one it knows: it calls nobody else.
#
# Without qemu-system-x86_64 only the disk is built, unless
# OMG_OS_REQUIRE_QEMU=1, when that is a failure.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

OSS_W="$TMPDIR_TEST/os-system"
OSS_QEMU="${QEMU:-qemu-system-x86_64}"
OSS_TIMEOUT="${OMG_OS_BOOT_TIMEOUT:-90}"
mkdir -p "$OSS_W"

section "OMG OS: a disk with all of the system"

oss_image() {
    "$OMG_NATIVE" tools/os/image.omg "$@"
}

cat > "$OSS_W/small.toml" <<'EOF'
[programs]
"bin/one" = "tools/unix/echo.omg"
"tools/" = "tools/init/"
[links]
"bin/two" = "one"
[files]
"etc/readme" = "tools/init/README.md"
EOF
printf 'tea;3\nmilk;4\n' > "$OSS_W/shop.csv"
"$OMG_NATIVE" tools/apps/sheets/sheets.omg --to "$OSS_W/shop.xlsx" "$OSS_W/shop.csv"
oss_said=$("$OMG_NATIVE" tools/os/build_system.omg --omg "$OMG_NATIVE" --list "$OSS_W/small.toml" --size 24 --when 1798535220 \
    --add tests/unix/files.sh=extra "$OSS_W/small" 2>&1)
assert_eq "a disk is built from a list" "0" "$?"
assert_eq "it is as large as it should be" "$((24 * 1048576))" "$(wc -c < "$OSS_W/small.img" | tr -d ' ')"
assert_contains "nothing is wrong with it" "0 problems" "$(oss_image check "$OSS_W/small.img" 2>&1)"
for path in bin/one tools/init tools/service etc/readme extra usr/lib/os-release; do
    oss_image get "$OSS_W/small.img" "$path" "$OSS_W/got" > /dev/null 2>&1 || echo "$path is missing"
done > "$OSS_W/missing"
assert_eq "everything from the list is on it" "" "$(cat "$OSS_W/missing")"
# The menu of an installed disk has room for a name of 23 bytes (tools/os/update/slots.omg).
oss_image get "$OSS_W/small.img" usr/lib/os-release "$OSS_W/got" > /dev/null 2>&1
assert_eq "it is named after the minute in which it was made" "PRETTY_NAME=\"OMG OS 2026-12-29 09:07\"" "$(grep PRETTY_NAME "$OSS_W/got")"
assert_contains "links too" "two -> one" "$(oss_image ls "$OSS_W/small.img" bin 2>&1)"

echo 'emit (' > "$OSS_W/bad.omg"
printf '[programs]\n"bin/bad" = "%s"\n[files]\n' "nosuch.omg" > "$OSS_W/bad.toml"
"$OMG_NATIVE" tools/os/build_system.omg --omg "$OMG_NATIVE" --list "$OSS_W/bad.toml" "$OSS_W/bad" > "$OSS_W/bad.out" 2>&1
assert_eq "a program that is not there is an error" "1 no" "$? $([ -e "$OSS_W/bad.img" ] && echo yes || echo no)"

if [ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ] || ! command -v "$OSS_QEMU" > /dev/null 2>&1; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "qemu-system-x86_64 is installed" "OMG_OS_REQUIRE_QEMU is set and $OSS_QEMU was not found"
    else
        echo "  (the machine is not started: that needs qemu-system-x86_64 on Linux)"
    fi
    end_suite
fi

section "OMG OS: the whole system in QEMU"
trap '' PIPE

"$OMG_NATIVE" --build tests/sound/pattern.omg "$OSS_W/pattern" > /dev/null
"$OMG_NATIVE" --build tests/music/pattern.omg "$OSS_W/parts" > /dev/null
mkdir "$OSS_W/songs" "$OSS_W/silence"
"$OSS_W/parts" "$OSS_W/songs" 20000 500 39500 > /dev/null
"$OSS_W/parts" "$OSS_W/silence" -60 -60 -60 > /dev/null
"$OMG_NATIVE" --build tools/unix/sleep.omg "$OSS_W/sleep" > /dev/null
"$OMG_NATIVE" --build tests/os-system/as.omg "$OSS_W/as" > /dev/null
"$OMG_NATIVE" --build tests/login/typist.omg "$OSS_W/typist" > /dev/null
"$OMG_NATIVE" --build tests/desktop/hang.omg "$OSS_W/hang" > /dev/null
"$OMG_NATIVE" --build tests/desktop/shared.omg "$OSS_W/shared" > /dev/null
sed 's|SHARED|/tmp/shared.sh|' tests/desktop/shared.script > "$OSS_W/shared.script"
# A printer beside the machine, at a port that is free: 10.0.2.2 is this computer.
"$OMG_NATIVE" --build tests/print/printer.omg "$OSS_W/printer" > /dev/null
"$OMG_NATIVE" --build tests/print/raster.omg "$OSS_W/raster" > /dev/null
mkdir "$OSS_W/paper"
for ((oss_i = 0; oss_i < 20; oss_i++)); do
    oss_port=$((20000 + RANDOM % 12000))
    "$OSS_W/printer" "$oss_port" "$OSS_W/paper" office > "$OSS_W/printer.out" 2>&1 < /dev/null &
    OSS_PRINTER=$!
    for ((oss_j = 0; oss_j < 100; oss_j++)); do
        grep -q ready "$OSS_W/paper/log" 2> /dev/null && break 2
        kill -0 "$OSS_PRINTER" 2> /dev/null || break
        sleep 0.1
    done
done
echo "ipp://10.0.2.2:$oss_port/ipp/print" > "$OSS_W/address"
"$OMG_NATIVE" --build tests/os-system/eat.omg "$OSS_W/eat" > /dev/null
"$OMG_NATIVE" tests/os-system/form.omg make "$OSS_W/form.pdf"
"$OMG_NATIVE" --build tests/timed/server.omg "$OSS_W/server" > /dev/null
timeout 1200 "$OSS_W/server" 0 > "$OSS_W/server.out" 2>&1 &
OSS_SERVER=$!
until grep -q '^port ' "$OSS_W/server.out" || ! kill -0 "$OSS_SERVER" 2> /dev/null; do sleep 0.05; done
echo "servers = [\"10.0.2.2:$(sed -n 's/^port //p' "$OSS_W/server.out")\"]" > "$OSS_W/time.toml"
# A mail server beside the machine, for both of its starts
mkdir "$OSS_W/post"
if command -v python3 > /dev/null && command -v openssl > /dev/null; then
    timeout 1200 python3 -I tests/mail/server.py "$OSS_W/post" --password letterbox > "$OSS_W/post/said" 2>&1 < /dev/null &
    for ((oss_i = 0; oss_i < 200; oss_i++)); do [ -f "$OSS_W/post/ports" ] && break; sleep 0.1; done
fi
oss_mail() { sed -E "s/.*\"$1\": ([0-9]+).*/\1/" "$OSS_W/post/ports"; }
if [ -f "$OSS_W/post/ports" ]; then
    printf '[[account]]\nid = "one"\nname = "Ada"\naddress = "ada@example.org"\nuser = "ada"\nsent = "copy"\nahead = 30\n[account.imap]\nhost = "10.0.2.2"\nport = %s\nsecure = "tls"\n[account.smtp]\nhost = "10.0.2.2"\nport = %s\nsecure = "tls"\n' \
        "$(oss_mail imaps)" "$(oss_mail smtps)" > "$OSS_W/mail.toml"
else
    fail "python3 and openssl are installed" "the mail server of this test needs them"
    : > "$OSS_W/mail.toml"
fi
# and one with calendars and address books
mkdir "$OSS_W/dates"
timeout 1200 python3 -I tests/calendar/server.py "$OSS_W/dates" --tls --stay --password analytical > "$OSS_W/dates.said" 2>&1 < /dev/null &
for ((oss_i = 0; oss_i < 200; oss_i++)); do [ -f "$OSS_W/dates/port" ] && break; sleep 0.1; done
"$OMG_NATIVE" --build tests/fixtures/os/usb_wifi.omg "$OSS_W/usb_wifi" > /dev/null
"$OMG_NATIVE" --build tests/wifi/point.omg "$OSS_W/wifi-point" > /dev/null
oss_said=$("$OMG_NATIVE" tools/os/build_system.omg --omg "$OMG_NATIVE" --add "$OSS_W/time.toml=etc/time.toml" \
    --add "$OSS_W/address=check/printer" --add "$OSS_W/pattern=check/pattern" --add "$OSS_W/songs=check/songs" --add "$OSS_W/silence=check/silence" --add tests/films/film.mkv=check/film.mkv --add "$OSS_W/sleep=check/sleep-long" --add "$OSS_W/as=check/as" --add "$OSS_W/typist=check/typist" --add "$OSS_W/hang=check/hang" --add "$OSS_W/shared=check/shared" --add "$OSS_W/shared.script=check/shared.script" --add "$OSS_W/eat=check/eat" --add tests/pdf/files/paper.pdf=check/paper.pdf --add "$OSS_W/form.pdf=check/form.pdf" --add tests/writer/files/letter.docx=check/letter.docx --add "$OSS_W/shop.xlsx=check/shop.xlsx" --add tests/os-system/inside.sh=check/inside.sh --add tests/unix/files.sh=check/files.sh \
    --add tests/os-system/check.toml=etc/services/check.toml --add tests/os-system/desktop.toml=etc/services/desktop.toml \
    --add tests/crash/stopped=check/stopped --add "$OSS_W/mail.toml=check/mail.toml" \
    "$OSS_W/os" 2>&1)
assert_eq "the disk is built" "0" "$?"
[ -e "$OSS_W/os.img" ] || { echo "$oss_said" | tail -n 20; kill "$OSS_PRINTER"; end_suite; }
# Where a program or a file of others is, the licence that lets us give it away has to be too.
for path in $(cd tools/wifi/firmware && for f in *.bin *.ucode *.pnvm *-LICENSE.txt; do echo "tools/wifi/firmware/$f:usr/lib/firmware/$f"; done) \
    tools/bluetooth/firmware/ibt-17-16-1.sfi:usr/lib/firmware/intel/ibt-17-16-1.sfi tools/bluetooth/firmware/ibt-LICENSE.txt:usr/lib/firmware/intel/ibt-LICENSE.txt \
    tools/video/AV1-PATENTS.txt:usr/share/licenses/av1/PATENTS.txt; do
    oss_image get "$OSS_W/os.img" "${path#*:}" "$OSS_W/got" > /dev/null 2>&1 && cmp "${path%:*}" "$OSS_W/got" || echo "${path#*:}"
done > "$OSS_W/missing" 2>&1
assert_eq "the files for chips that speak by radio and the licences are on it, unchanged" "" "$(cat "$OSS_W/missing")"

mkfifo "$OSS_W/monitor"

# oss_start <name> [options of QEMU...]: the machine with that disk
oss_start() {
    OSS_LOG="$OSS_W/$1.log"
    shift
    : > "$OSS_LOG"
    "$OSS_QEMU" -m 256M -display none -vga std -global VGA.xres=1024 -global VGA.yres=768 -drive "format=raw,file=$OSS_W/os.img" "$@" \
        -serial "file:$OSS_LOG" -serial null -serial null -monitor stdio < "$OSS_W/monitor" > "${OSS_LOG%.log}-qemu.out" 2>&1 &
    OSS_PID=$!
    exec 9> "$OSS_W/monitor"
}

oss_quit() {
    kill -0 "$OSS_PID" 2> /dev/null && echo quit 2> /dev/null >&9
    exec 9>&-
    wait "$OSS_PID" 2> /dev/null
    kernel_mistakes "$OSS_LOG"
    # it is there for the first start only
    kill "$OSS_PRINTER" 2> /dev/null
    wait "$OSS_PRINTER" 2> /dev/null
}

# oss_until <word>: wait until the script inside says it
oss_until() {
    local i
    for ((i = 0; i < OSS_TIMEOUT * 10; i++)); do
        grep -q "test: $1" "$OSS_LOG" && return 0
        kill -0 "$OSS_PID" 2> /dev/null || return 1
        sleep 0.1
    done
    return 1
}

# oss_keys <key...>: press keys, by QEMU's names for them
oss_keys() {
    local key
    for key in "$@"; do
        echo "sendkey $key 20" 2> /dev/null >&9
        sleep 0.2
    done
}

# oss_check <word> <what>: did it get that far? If not, the rest is pointless
oss_check() {
    if oss_until "$1"; then
        pass "$2"
    else
        fail "$2" "$(tail -n 15 "$OSS_LOG" | tr -d '\r')"
        grep "look: " "$OSS_LOG" | tr -d '\r' | sed 's/^/      /'
        echo "screendump $OSS_W/screen.ppm" 2> /dev/null >&9
        sleep 1
        oss_quit
        end_suite
    fi
}

# oss_pixel <x> <y> <colour>: wait until the screen has this colour there
oss_pixel() {
    local i got=""
    for ((i = 0; i < OSS_TIMEOUT * 2; i++)); do
        echo "screendump $OSS_W/pixels.ppm" 2> /dev/null >&9
        sleep 0.5
        got=$(od -An -tx1 -j "$((16 + ($2 * 1024 + $1) * 3))" -N 3 "$OSS_W/pixels.ppm" 2> /dev/null | tr -d ' ')
        [ "$got" = "$3" ] && return 0
        kill -0 "$OSS_PID" 2> /dev/null || return 1
    done
    echo "$got"
    return 1
}

# oss_colour <three bytes>: wait until 100 pixels beside each other have this
# colour, wherever the window is
oss_colour() {
    local i
    for ((i = 0; i < OSS_TIMEOUT * 2; i++)); do
        echo "screendump $OSS_W/pixels.ppm" 2> /dev/null >&9
        sleep 0.5
        LC_ALL=C grep -aqP "($1){100}" "$OSS_W/pixels.ppm" 2> /dev/null && return 0
        kill -0 "$OSS_PID" 2> /dev/null || return 1
    done
    return 1
}

# A USB stick, as they are sold: one partition with FAT.
oss_stick=()
if command -v mkfs.fat > /dev/null && command -v mcopy > /dev/null && command -v sfdisk > /dev/null; then
    truncate -s 40M "$OSS_W/stick.img"
    echo '2048,,c' | sfdisk -q "$OSS_W/stick.img" > /dev/null
    mkfs.fat -F 32 -s 1 -n "ADAS STICK" --offset 2048 "$OSS_W/stick.img" 39936 > /dev/null 2>&1
    oss_stick=(-device "qemu-xhci,id=usb" -drive "if=none,id=stick,format=raw,file=$OSS_W/stick.img" -device "usb-storage,drive=stick,bus=usb.0")
elif [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
    fail "dosfstools, mtools and fdisk are installed" "OMG_OS_REQUIRE_QEMU is set and one of them is missing"
fi

# A Braille display that does not exist, on USB from the start: Ada writes her name with it.
oss_dots=()
if "$OSS_QEMU" -device help 2> /dev/null | grep -q '"usb-redir"'; then
    "$OMG_NATIVE" --build tests/braille/plugged.omg "$OSS_W/plugged" > /dev/null
    oss_dots=(-device "qemu-xhci,id=usb2" -chardev "socket,id=dots,path=$OSS_W/dots.sock,server=on,wait=off" -device "usb-redir,chardev=dots,bus=usb2.0")
    "$OSS_W/plugged" hid:cells=40 "$OSS_W/dots" "$OSS_W/dots.sock" 9>&- > "$OSS_W/plugged.out" 2>&1 &
elif [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
    fail "QEMU has usb-redir" "OMG_OS_REQUIRE_QEMU is set and this QEMU cannot do that"
fi

# oss_shows <cells>: wait until they are on the display
oss_shows() {
    local i
    for ((i = 0; i < OSS_TIMEOUT * 10; i++)); do
        grep -q -- "$1" "$OSS_W/dots.shown" 2> /dev/null && return 0
        kill -0 "$OSS_PID" 2> /dev/null || return 1
        sleep 0.1
    done
    return 1
}

# Let the WAV writer pull samples from the emulated card. With two separate
# timers, a busy host can fill QEMU's intermediate buffer and lose it all
# after the card has already reported those frames as played.
# Newer versions of QEMU no longer offer this choice.
oss_codec=hda-output,audiodev=snd0
if "$OSS_QEMU" -device hda-output,help 2>&1 | grep -q 'use-timer='; then
    oss_codec+=,use-timer=off
fi
oss_start bios "${oss_stick[@]}" "${oss_dots[@]}" -device intel-hda -device "$oss_codec" \
    -audiodev "wav,id=snd0,path=$OSS_W/heard.wav,out.frequency=48000" -rtc "base=$(date -u -d '-1 day' +%Y-%m-%dT%H:%M:%S)"
oss_check login "a new system asks who uses it"
if [ ${#oss_dots[@]} -gt 0 ]; then
    # Your name
    oss_shows '⠠⠽⠕⠥⠗⠀⠝⠁⠍⠑'
    assert_eq "a Braille display works at the login screen" "0" "$?"
    printf 'dot1\ndot1 dot4 dot5\ndot1\n' >> "$OSS_W/dots.keys"
    oss_shows '⠁⠙⠁'
    assert_eq "and what is written with it is there" "0" "$?"
else
    oss_keys a d a
fi
oss_keys tab tab e n g i n e tab e n g i n e ret
oss_check desktop "the first user gets a desktop"
oss_keys meta_l s e t
oss_check launcher "a key opens the launcher, and what is typed at once is for it"
oss_keys t ret
oss_check settings "Enter starts the program that was found"
oss_check editor "the editor opens a file"
oss_keys w r i t t e n spc shift-h e r e
# The display has to have caught up, or it shows "Saved" beside the line before.
[ ${#oss_dots[@]} -gt 0 ] && oss_shows '⠠⠓⠑⠗⠑'
oss_keys ret
sleep 1
oss_keys ctrl-s
oss_check saved "what is typed there is saved"
if [ ${#oss_dots[@]} -gt 0 ]; then
    # the line that the caret is in, "first", and what the editor says: Saved
    oss_shows '⣋⠊⠗⠎⠞.*⠠⠎⠁⠧⠑⠙'
    assert_eq "the Braille display is there for whoever has logged in" "0" "$?"
fi
oss_keys ctrl-p
oss_check printing "Ctrl+P opens the window for printing"
oss_check printed "and a printer in the network prints"
oss_keys esc
oss_check "printing closed" "Esc closes the window for printing"
oss_keys f1
oss_check helped "F1 opens the page about the editor"
echo "screendump $OSS_W/help.ppm" 2> /dev/null >&9
oss_keys ctrl-q
oss_keys print
oss_check pictured "the key Print saves a picture"
oss_check files "the file manager opens a folder"
oss_keys p ret
oss_check document "Enter opens a document in it"
oss_keys f5
assert_eq "a presentation: the page is on all of the screen" "" "$(oss_pixel 704 390 7eb1e5)$(oss_pixel 100 100 000000)"
oss_keys esc ctrl-q
oss_check read "the document is closed"
oss_keys ctrl-q
oss_check form "a document with a form is opened"
oss_keys tab a d a spc shift-l tab tab 1 2 3 tab spc ctrl-s
oss_check filled "what is typed into the form is saved"
oss_keys ctrl-q
oss_check closed "and closing it asks nothing"
oss_check letter "the word processor opens a document out of Word"
echo "screendump $OSS_W/letter.ppm" 2> /dev/null >&9
oss_keys shift-h e l l o spc ctrl-s
oss_check "letter written" "what is written there is saved"
oss_keys ctrl-q
oss_check "letter closed" "and closing it asks nothing"
oss_check table "the spreadsheet opens a table"
oss_keys down down a l l tab alt-equal ret
echo "screendump $OSS_W/table.ppm" 2> /dev/null >&9
oss_keys ctrl-s
oss_check "table written" "a sum of its cells is saved"
oss_keys ctrl-q
oss_check "table closed" "and closing it asks nothing"
oss_check letters "the file manager opens another folder"
oss_keys ctrl-a ctrl-c ctrl-v
oss_check copied "it copies a file"
oss_keys ctrl-z
oss_check back "and takes it back"
oss_check grown "it sees at once that a file grows"
oss_keys ctrl-q
oss_check terminal "a terminal opens"
oss_keys a d m i n ret
oss_check password "admin asks for the password"
oss_keys e n g i n e ret
oss_check root "and starts a shell as root"
oss_keys slash c h e c k slash s l e e p minus l o n g spc 9 9 9 ret
oss_check sleeping "a program runs there"
oss_keys ctrl-c i d spc shift-dot spc slash c h e c k slash r o o t ret e x i t ret
oss_check "ada again" "Ctrl+C stops it, and not the shell"
oss_check "crash notice" "the desktop offers the report of Ada's program"
oss_keys meta_l-m
oss_check "crash choices" "the keyboard reaches the crash notice"
oss_keys tab ret
oss_check "crash report" "Open report brings up Logs"
oss_keys ctrl-q
oss_check hang "a program opens a window"
oss_keys h x
oss_check silent "when it hangs, Ada is told"
oss_keys meta_l-m
oss_check asked "the logo key and M go to that message"
oss_keys tab
oss_check end "Tab goes to its buttons"
oss_keys ret
oss_check ended "and the program can be ended"
oss_check full "she is told when the disk is nearly full"
oss_check little "she is told when memory is nearly used up"
oss_check eaten "and which program the kernel has ended then"
oss_check copied "files are copied, also to a stick"
oss_check compiled "a program is compiled and runs"
oss_check software "the window for programs opens"
# to its list, the only program in it, and its first button: Update
oss_keys tab tab down tab ret
oss_check "software password" "it asks for the password before it changes something for everybody"
oss_keys e n g i n e ret
oss_check "for everybody" "and then everybody has the new version"
oss_keys alt-f4
oss_check planned "the window with her planned tasks opens"
oss_keys tab tab ret
oss_check "a new task" "with a dialog for a new one"
oss_keys f e e d spc t h e spc c a t tab tab down shift-tab shift-tab ret
oss_check reminder "a reminder for tomorrow is planned"
oss_keys tab tab tab ret
oss_check reminded "done at once as well, it comes to her desktop"
oss_keys shift-tab ret
oss_check "to be removed" "the one for tomorrow can be removed"
oss_keys tab ret
oss_check removed "and is not planned any more"
oss_keys alt-f4 meta_l-m
oss_check "to the message" "the logo key and M go to the reminder"
oss_keys delete
oss_check "put away" "which stays until it is put away"
oss_check heard "two programs play at once"
oss_check playing "songs are played"
oss_keys audionext
oss_check "next song" "a key goes to the next one"
oss_keys audioplay
oss_check held "a key holds it"
# twice: a song that was on for more than three seconds begins again at first, and where the
# computer is slow that is so. The first one stays at its beginning
oss_keys audioprev audioprev
oss_check "song before" "a key goes to the one before"
oss_keys audioplay
oss_check "plays again" "and it goes on"
oss_keys audiostop
oss_check stopped "until a key stops it"
oss_check film "a film is played"
# the last of its pictures has one colour but for a corner
oss_colour '\xc8\xc8\xc8'
assert_eq "until its last picture" "0" "$?"
oss_check "playback ended" "the player has reached the end and stopped"
oss_keys f
assert_eq "on all of the screen" "" "$(oss_pixel 5 600 c8c8c8)"
oss_keys q
oss_check "film closed" "and closed"
oss_check "mail password" "the mail program asks for the password"
oss_keys l e t t e r b o x ret
oss_check "mail server" "and whether this is the right server"
oss_keys tab tab ret
oss_check inbox "then it shows her mails"
oss_keys ctrl-n
sleep 2
oss_keys a d a shift-2 e x a m p l e dot o r g tab h e l l o tab t h e r e ctrl-ret
oss_check "mail there" "what she writes to herself is sent, and comes at once"
oss_keys alt-f4
oss_check "mail closed" "the window closes"
oss_check "tea soon" "she is reminded of an event with no window open"
oss_keys meta_l-m
oss_check "to the tea" "the reminder is where the others are"
oss_keys delete
oss_check calendar "the calendar opens"
oss_keys f10 a ret
oss_check accounts "its accounts are in the menu"
oss_keys tab ret
oss_check "add account" "there can be one more"
oss_keys 1 0 dot 0 dot 2 dot 2 shift-semicolon
oss_date=$(cat "$OSS_W/dates/port")
for ((oss_i = 0; oss_i < ${#oss_date}; oss_i++)); do oss_keys "${oss_date:oss_i:1}"; done
oss_keys tab a n a l y t i c a l tab a d a ret
oss_check "which server" "it asks whether this is the right server"
oss_keys tab tab ret
oss_check "account there" "and says what is on it"
oss_keys ret
oss_check "calendars there" "what is on the server comes"
oss_keys esc
oss_check "at the days" "the dialog closes"
oss_keys ctrl-n
oss_check "new event" "she writes something down"
# not into the calendar of this computer, but into the next one, which is on the server
oss_keys l u n c h tab tab down shift-tab ret
oss_check "written down" "and it is in the calendar"
for ((oss_i = 0; oss_i < 300; oss_i++)); do grep -q "^PUT /ada/cal/" "$OSS_W/dates/log" && break; sleep 0.1; done
assert_eq "it goes to the server by itself" "1" "$(grep -c "^PUT /ada/cal/" "$OSS_W/dates/log")"
oss_keys alt-f4
oss_check "calendar closed" "the window closes"
oss_check contacts "the contacts open"
oss_keys ctrl-n
oss_check "new contact" "she writes down who somebody is"
oss_keys b o b ret
oss_check "bob there" "and he is in the list"
for ((oss_i = 0; oss_i < 300; oss_i++)); do grep -q "^PUT /ada/people/" "$OSS_W/dates/log" && break; sleep 0.1; done
assert_eq "and on the server" "1" "$(grep -c "^PUT /ada/people/" "$OSS_W/dates/log")"
oss_keys alt-f4
oss_check "contacts closed" "the window closes"
oss_check "pictures shared" "programs and the window server share memory"
oss_check "end it" "all of that is done"
oss_now=$(date +%s)
oss_keys ctrl-alt-backspace
for ((oss_i = 0; oss_i < 4; oss_i++)); do
    oss_keys ret w r i t e spc slash t y p e d spc x ret
done
oss_check done "Ctrl+Alt+Backspace leads to the login screen"

for ((oss_i = 0; oss_i < OSS_TIMEOUT * 10; oss_i++)); do
    kill -0 "$OSS_PID" 2> /dev/null || break
    sleep 0.1
done
if kill -0 "$OSS_PID" 2> /dev/null; then
    fail "poweroff switches the machine off" "it is still on"
else
    pass "poweroff switches the machine off"
fi
oss_quit
kill "$OSS_SERVER" 2> /dev/null

# oss_file <path>: what is in a file on the disk
oss_file() {
    rm -f "$OSS_W/got"
    oss_image get "$OSS_W/os.img" "$1" "$OSS_W/got" > /dev/null 2>&1
    cat "$OSS_W/got" 2> /dev/null
}

assert_contains "nothing is wrong with the disk" "0 problems" "$(oss_image check "$OSS_W/os.img" 2>&1)"
assert_eq "what they show in it, and what the server refuses, is as on Linux" "$(cat tests/desktop/shared.expected)" "$(oss_file check/shared.said)"
assert_eq "man knows the commands" "ls  Shows what is in a folder." "$(oss_file check/man)"
assert_contains "and what is typed on the way there is no command" "No such file" "$(oss_file check/typed)"
assert_eq "the file from the editor" "$(printf 'written Here\nfirst')" "$(oss_file home/ada/note.txt)"
assert_eq "it was found, and took the text" "Office: $(cat "$OSS_W/address")
request id is Office-1 (1 file(s))" "$(oss_file check/printers.out)"
assert_contains "the page has two lines at the top" "1 pages, iso_a4_210x297mm; ink from " "$("$OSS_W/raster" "$OSS_W/paper/1" 2>&1)"
assert_eq "a document is read by a process of its own" "2 ada" "$(oss_file check/reading | awk '{ print $1 }' | uniq -c | sed 's/^ *//')"
oss_file home/ada/form.pdf > "$OSS_W/filled.pdf"
assert_eq "the form has what was typed" "name: ada L code: 123 agree: yes" \
    "$("$OMG_NATIVE" tests/os-system/form.omg read "$OSS_W/filled.pdf" | tr '\n' ' ' | sed 's/ $//')"
assert_eq "and is still hers alone, with nothing left beside it" "-rw-r----- ada form.pdf" "$(oss_file check/form | awk '{ print $1, $3, $NF }')"
oss_file home/ada/letter.docx > "$OSS_W/letter.docx"
"$OMG_NATIVE" tools/apps/writer/convert.omg tests/writer/files/letter.docx "$OSS_W/before.txt" > /dev/null 2>&1
"$OMG_NATIVE" tools/apps/writer/convert.omg "$OSS_W/letter.docx" "$OSS_W/after.txt" > /dev/null 2>&1
assert_eq "the letter has it, and all that it had" "$(sed '1s/^/Hello /' "$OSS_W/before.txt")" "$(cat "$OSS_W/after.txt")"
oss_file home/ada/shop.xlsx > "$OSS_W/shop.xlsx"
assert_eq "the table has the sum, as a formula, and all that it had" "Formulas tea,3 milk,4 all,7" \
    "$("$OMG_NATIVE" tools/apps/sheets/sheets.omg --anyway --to "$OSS_W/after.csv" "$OSS_W/shop.xlsx" 2>&1 | grep -o Formulas) $(tr '\r\n' '  ' < "$OSS_W/after.csv" | tr -s ' ' | sed 's/ $//')"
assert_eq "the picture is of the whole screen, and hers" "1024x768 ada" \
    "$(oss_file check/screen.png | od -An -tu1 -j 16 -N 8 | awk '{ print $3 * 256 + $4 "x" $7 * 256 + $8 }') $(oss_file check/pictures | awk '{ print $3 }')"
assert_eq "the commands about files do what GNU's do on Linux" "" \
    "$(oss_file check/files.out | diff tests/unix/files.expected - | head -n 20)"
assert_eq "nothing else is left in that folder" "to Bob (2).txt
to Bob.txt
to Bob.txt" "$(oss_file check/letters)"
assert_eq "a program compiled on OMG OS runs there" "compiled here: 42" "$(oss_file check/hello.out)"
assert_eq "and so does one that omg-pkg builds and installs" "hi 0.1.0 is installed: hi|Hello|hi 0.1.0 (home): hi|" \
    "$(oss_file check/package.out | tail -n 3 | tr '\n' '|')"
assert_eq "omg-pkg installs for everybody, after a password" "Password of ada: |hi 0.1.0 is installed: hi" \
    "$(oss_file check/everybody | tr -d '\r' | grep -e assword -e 'is installed: ' | tr '\n' '|' | sed 's/|$//')"
assert_eq "somebody else can start it, and may not change it" "Hello
omg-pkg: only root can do that for everybody: start omg-pkg as root
hi 0.1.0 (home): hi
-rwxr-xr-x root root /opt/bin/hi
-rw-r--r-- root root /opt/share/omg-pkg/hi.toml" "$(oss_file check/others)"
assert_eq "the window has brought it up to date" "Hello again
hi 0.2.0 (home): hi" "$(oss_file check/others-later)"
assert_eq "it says what it is" "OMG-OS" "$(oss_file check/uname.out)"
oss_reads=
[ ${#oss_dots[@]} = 0 ] || oss_reads="ada:omg-reader "
assert_eq "each program runs as who it should" \
    "ada:edit ada:omg-agenda ada:omg-desktop ada:omg-keys ${oss_reads}ada:omg-shell ${oss_reads:+ada:omg-usb-talk }ada:settings names:namesd printers:omg-usb-news printers:omg-usb-printer root:crond root:init root:namesd root:omg-bluetooth root:omg-login root:omg-power root:omg-wifi root:timed sound:soundd" \
    "$(oss_file check/running | grep -v 'sys/\| ps$\| sh$\| as$\| sleep$' | sed 's/  */:/' | LC_ALL=C sort -u | tr '\n' ' ' | sed 's/ $//')"
assert_eq "the service for names runs, and all programs ask it" "Others on the network find this computer as bare.local.
Name servers: 10.0.2.3
nameserver 127.0.0.53" "$(oss_file check/names)"
assert_contains "how loud the sound was is known when it starts again" '"left":65536,"right":65536,"muted":false' "$(oss_file var/lib/sound/cards.json)"
assert_eq "what somebody may not do" "$(cat tests/os-system/ada.expected)" "$(oss_file check/ada.out)"
assert_eq "at and crontab know who is asking" "job 1 at
job 2 at
* * * * * echo a minute >> ~/minutes
crontab: only root can do that for somebody else
ls: cannot open directory '/var/spool/cron': Permission denied" "$(oss_file check/cron | sed 's/ at ... ... .*/ at/')"
assert_eq "what is done at a set time is done as her" "    ada
    /home/ada/program
    0027
    one word
    /bin/sh: 1: /etc/passwd: Permission denied
    not who there is" "$(oss_file var/log/cron/ada.log | sed -n '/job 1/,/^[0-9]/p' | grep '^ ')"
assert_eq "the window knows what crontab and at have planned" 'row "until [ -e /tmp/logged-out ]; do sleep 0.2; done; echo still there > ~/still"
row "echo a minute >> ~/minutes"
row "Reminder: feed the cat" [selected]
2 = ada' "$(oss_file check/planned | sed 's/^\(2\)[[:space:]].* = /\1 = /')"
assert_eq "that goes on when she logs out, and nothing else does" "still there; a minute; /bin/sh" \
    "$(oss_file home/ada/still); $(oss_file home/ada/minutes | head -n 1); $(oss_file check/left | awk '$2 != "sleep" { print $2 }' | sort -u | tr '\n' ' ' | sed 's/ $//')"
# The host network can send packets during the test. Remove just the
# optional hit count that firewall prints after a numbered rule.
assert_eq "nobody can call it, until somebody may" "  1  in allow ping from network
  2  in allow udp 5353 from network
  3  in refuse
What no rule is about is allowed.
  1  in allow tcp 8080 from network
  2  in allow ping from network
  3  in allow udp 5353 from network
  4  in refuse
What no rule is about is allowed." "$(oss_file check/firewall | sed -E '/^ *[0-9]+  /s/  +(once|[0-9]+ times)$//')"
assert_contains "the time service says that the clock is right" "The clock is right, to within" "$(oss_file check/time)"
oss_now=$((oss_now - $(oss_file check/now)))
assert_eq "and it is, although it was a day slow at the start" "yes" "$([ "${oss_now#-}" -lt 60 ] && echo yes || echo "$oss_now s off")"
assert_eq "who the shell in the terminal was" "uid=0(root) gid=0(root) groups=0(root)" "$(oss_file check/root)"
assert_eq "Logs was given the report of that crash and Ada can read it" "Program: /check/stopped" "$(oss_file check/report)"
assert_eq "the report is private and has the program's user and group" "-rw------- 1000 1000" \
    "$(oss_file check/report-owner | awk '{ print $1, $3, $4 }')"
if [ ${#oss_stick[@]} -gt 0 ]; then
    assert_eq "a USB stick is of who is logged in" "root ada" "$(oss_file check/stick | awk '{ print $3 }' | tr '\n' ' ' | sed 's/ $//')"
    assert_eq "what she copies and moves there and back is whole" "-rw------- copied moved copy back secret x ada.txt copied" \
        "$(oss_file check/stick.out | sed 's/^\(-rw[^ ]*\) .*/\1/' | tr '\n' ' ' | sed 's/ $//')"
    assert_eq "and she can write on it" "from Ada" "$(mcopy -n -i "$OSS_W/stick.img@@1M" ::/ada.txt - 2>&1)"
fi
assert_contains "she is told that the disk is nearly full" "MB of 1 GB" "$(oss_file check/disk)"
assert_contains "and that a program has nearly all of the memory" "eat has the most" "$(oss_file check/memory)"
assert_eq "programs that all others need would have to end last" "init 0 omg-login -900 omg-desktop -900 omg-shell -500 soundd -500 settings 0" \
    "$(oss_file check/ranks | tr '\n' ' ' | sed 's/ $//')"
assert_contains "the password is not in the file" "ada:\$6\$rounds=" "$(oss_file etc/shadow)"
# Both begin at once. Their numbers say whose sound was there first, and the list whose
# connection: that need not be the same one.
assert_eq "the sound server knows two programs that play" "all 100 % 1 100 % pattern 2 100 % pattern" \
    "$(oss_file check/volumes | sort -n | tr -s ' \t\n' ' ' | sed 's/ $//')"
# Check what reached the server separately from what QEMU recorded. A
# short recording otherwise gives no clue which side lost the samples.
assert_eq "both players finished successfully" "0 0" "$(oss_file check/players)"
assert_eq "the server played the whole low pattern" "low: 144000 written, 144000 heard" "$(oss_file check/low.out)"
assert_eq "the server played the whole high pattern" "high: 96000 written, 96000 heard" "$(oss_file check/high.out)"
# The first two seconds are the kernel's own chime, and silence after it.
{ head -c 44 "$OSS_W/heard.wav"; tail -c "+$((45 + 2 * 192000))" "$OSS_W/heard.wav"; } > "$OSS_W/played.wav"
# The low one was played once by itself and once more by the music player.
assert_eq "both are heard, and then three songs" "low yes, high yes" "$("$OSS_W/pattern" most "$OSS_W/played.wav" 204000 96000)"
assert_contains "the kernel's messages are in a file" "RESULT PASS" "$(oss_file var/log/kernel.log)"
assert_eq "the film player had nothing to complain about" "" "$(oss_file check/film.out)"
assert_eq "her password for mails is in no file that others could read, and in no plain one" "-rw------- ada" "$(oss_file check/keys | awk '{ print $1, $3 }')$(oss_file check/mail.plain)"
assert_eq "the command for calendars sees the same days" "Tea with Bob, lunch" "$(oss_file check/dates | grep -o -e 'Tea with Bob' -e lunch | sort | tr '\n' ',' | sed 's/,$//; s/,/, /g')"
assert_eq "no program of the desktop has failed" "" "$(oss_file var/log/desktop.log | grep -i 'traceback\|error\|started again')"

section "OMG OS: the same disk again, from UEFI"

OSS_OVMF="${OMG_OS_OVMF:-}"
for file in /usr/share/ovmf/OVMF.fd /usr/share/qemu/OVMF.fd /usr/share/edk2/ovmf/OVMF.fd /usr/share/edk2/x64/OVMF.fd; do
    [ -z "$OSS_OVMF" ] && [ -f "$file" ] && OSS_OVMF="$file"
done
if [ -z "$OSS_OVMF" ]; then
    if [ -n "${OMG_OS_REQUIRE_QEMU:-}" ]; then
        fail "OVMF is installed" "OMG_OS_REQUIRE_QEMU is set and there is no OVMF.fd"
    else
        echo "  (skipped: OVMF is not installed)"
    fi
    end_suite
fi
# This time everything is typed on a USB keyboard, which has keys for the volume, too, and
# the computer is a notebook with a battery (tests/power/qemu.asl), and with an adapter for
# wireless networks that a program imitates, like the access point.
# Its cable leads a port of this computer to its port for SSH; another program may have that
# one here, and then QEMU ends at once.
"$OMG_NATIVE" --build tools/ssh/ssh.omg "$OSS_W/ssh" > /dev/null
for oss_i in 1 2 3 4 5; do
    oss_ssh=$((20000 + RANDOM % 12000))
    oss_start uefi -bios "$OSS_OVMF" -device qemu-xhci,id=usb -device usb-kbd -acpitable file=tests/power/qemu.aml \
        -device intel-hda -device hda-duplex,audiodev=snd0 -audiodev none,id=snd0 \
        -chardev "socket,id=adapter,server=on,wait=off,path=$OSS_W/adapter.sock" -device usb-redir,chardev=adapter,bus=usb.0 \
        -netdev "user,id=n0,hostfwd=tcp:127.0.0.1:$oss_ssh-:22" -device virtio-net-pci,netdev=n0
    sleep 0.5
    kill -0 "$OSS_PID" 2> /dev/null && break
done
for ((oss_i = 0; oss_i < 100; oss_i++)); do [ -S "$OSS_W/adapter.sock" ] && break; sleep 0.1; done
oss_port=$((12000 + ($$ * 17 + RANDOM) % 7000))
"$OSS_W/usb_wifi" "$OSS_W/adapter.sock" "$oss_port" quiet > "$OSS_W/adapter" 2>&1 &
mkfifo "$OSS_W/point.do"
"$OSS_W/wifi-point" "$oss_port" Home wpa2/wpa3 "a good password" 6 < "$OSS_W/point.do" > "$OSS_W/point" 2>&1 &
exec 8> "$OSS_W/point.do"
oss_check "note: written Here" "what was saved is there after a restart"
oss_check login "now it asks for a password"
oss_keys e n g i n e ret
oss_check desktop "the desktop comes up there too"
oss_keys volumedown volumedown
oss_check softer "the volume keys of a USB keyboard change the volume"
oss_check battery "the battery is in the bar"
oss_check mails "her mails open with her own password: the command sends one and finds it"
oss_check brightness "the notebook's keys and the bar change how bright the screen is"
oss_check recorded "the bar shows a microphone as long as she records"
oss_check dates "and so do her calendars on the server"
oss_check joined "she joins a wireless network, and the bar says so"
oss_check settings "the page about logging in from others opens"
oss_keys tab spc
oss_check "who are you" "its switch asks for her password"
oss_keys e n g i n e ret
oss_check "sshd: " "and then others can log in"
oss_keys shift-tab end tab spc
oss_check "which name" "the computer can have another name"
oss_keys k i t c h e n ret
oss_check changed "which counts at once, without another password"
oss_keys alt-f4
oss_check folder "a folder of another computer opens and closes"
for ((oss_i = 0; oss_i < OSS_TIMEOUT * 10; oss_i++)); do
    grep -q '^\[OMG-OS\] At rest' "$OSS_LOG" && break
    sleep 0.1
done
assert_eq "the kernel came to rest before the wake key" 1 "$(grep -c '^\[OMG-OS\] At rest' "$OSS_LOG")"
oss_keys shift
oss_check "sleep exit 0" "the power service confirms the computer rested"
oss_check "joined again" "when the computer has rested, it joins it again"
oss_check "password after sleep" "the screen is locked when the computer wakes"
oss_keys e n g i n e ret
oss_check "greeter ended" "Ada's password closes the lock screen"
oss_keys meta_l s e t
oss_check "launcher after sleep" "she can use her desktop again"
oss_check "clock set, " "somebody sets the clock two hours forward"
assert_eq "which does not end a message sooner" 1 "$(grep -c 'test: message there' "$OSS_LOG")"
assert_eq "which does not lock the screen" 1 "$(grep -c 'test: clock set, open' "$OSS_LOG")"
oss_check "message over" "set back, the message still ends when its time is over"
oss_check "page: 60 turns in time" "and the timers of a page have gone on all the time"
oss_keys esc
for ((oss_i = 0; oss_i < OSS_TIMEOUT * 10; oss_i++)); do [ "$(grep -c '^[0-9a-f]* is in$' "$OSS_W/point")" -ge 2 ] && break; sleep 0.1; done
assert_eq "the access point has seen both, and that it left" "is in, leaves, is in" \
    "$(sed -n 's/^[0-9a-f]* \(is in\|leaves\)$/\1/p' "$OSS_W/point" | tr '\n' ',' | sed 's/,$//; s/,/, /g')"
assert_eq "and nobody has treated the adapter badly" "" "$(grep complaint "$OSS_W/adapter")"
exec 8>&-
# The firewall lets this in since she has turned the switch.
sed -n "s/.*test: sshd: \([^ ]* [^ ]*\).*/[127.0.0.1]:$oss_ssh \1/p" "$OSS_LOG" | tr -d '\r' > "$OSS_W/known"
printf '#!/bin/sh\necho engine\n' > "$OSS_W/password"
chmod +x "$OSS_W/password"
assert_eq "she logs in over the network with the same password" "uid=1000(ada) /home/ada note.txt" \
    "$(SSH_ASKPASS="$OSS_W/password" SSH_ASKPASS_REQUIRE=force within 60 "$OSS_W/ssh" -F none -o StrictHostKeyChecking=yes -o UserKnownHostsFile="$OSS_W/known" \
        -p "$oss_ssh" ada@127.0.0.1 'id | cut -d" " -f1; pwd; ls note.txt' < /dev/null 2>&1 | tr '\n' ' ' | sed 's/ $//')"
# The git of this computer asks there for git-upload-pack and git-receive-pack.
oss_far="$OSS_W/ssh -F none -o StrictHostKeyChecking=yes -o UserKnownHostsFile=$OSS_W/known -p $oss_ssh"
assert_eq "and gets a repository from there with git, and brings something back" "one
two
one" "$(
    export SSH_ASKPASS="$OSS_W/password" SSH_ASKPASS_REQUIRE=force GIT_SSH_COMMAND="$oss_far" GIT_SSH_VARIANT=ssh GIT_CONFIG_GLOBAL=/dev/null
    here() { within 60 git -C "$OSS_W/notes" -c user.name=Bob -c user.email=bob@example.org "$@"; }
    {
        within 60 $oss_far ada@127.0.0.1 'git init -q -b main w && cd w && echo one > a && git add a && git -c user.name=Ada -c user.email=ada@example.org commit -qm one && git clone -q --bare . ../notes.git'
        within 60 git clone -q ada@127.0.0.1:notes.git "$OSS_W/notes"
        here log --format=%s
        here commit -q --allow-empty -m two
        here push -q origin main
        within 60 $oss_far ada@127.0.0.1 'git -C notes.git log --format=%s'
    } < /dev/null 2>&1)"
echo system_powerdown 2> /dev/null >&9
for ((oss_i = 0; oss_i < OSS_TIMEOUT * 10; oss_i++)); do
    kill -0 "$OSS_PID" 2> /dev/null || break
    sleep 0.1
done
if kill -0 "$OSS_PID" 2> /dev/null; then
    fail "the power button switches the machine off" "it is still on"
else
    pass "the power button switches the machine off"
fi
oss_quit
assert_eq "after the service has asked for it" "The power button was pressed: the computer is switched off" \
    "$(oss_file var/log/power.log | tr -d '\r' | sed -n 's/^.*\(The power button\)/\1/p')"
assert_eq "she has recorded silence, and somebody who is not at the computer nothing" "Built-in microphone, at 100 %
/tmp/ada.wav: 3.0 seconds, and nothing but silence
record: only who sits at the computer may do that
head: /dev/dsp: Permission denied" "$(oss_file check/recorded; oss_file check/overheard)"
assert_contains "after the restart her calendars are in step without another question" "all is the same here and there" "$(oss_file check/sync)"
assert_eq "its new name, for all who ask, and the rule that lets others in from the same network" "kitchen
kitchen
kitchen
Others on the network find this computer as kitchen.local.
  1  in allow tcp 22 from network" "$(oss_file check/changed | sed -E 's/  +(once|[0-9]+ times)$//')"
assert_eq "in the folder of another computer she reads and writes, nobody else looks into it, and then it is gone" "omg-folder: from now on 127.0.0.1 is known by its ED25519 key.
/net/127.0.0.1-ada
written Here
from far
not for others" "$(oss_file check/folder)"
assert_contains "and nothing is wrong with the disk" "0 problems" "$(oss_image check "$OSS_W/os.img" 2>&1)"
