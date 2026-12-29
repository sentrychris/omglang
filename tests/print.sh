#!/bin/bash
# Printing (tools/print): lp, lpstat, cancel and printers.
#
#   1. The parts by themselves (tests/print/parts.omg), and the pages that they write,
#      read by a program that has nothing in common with them (tests/print/raster.omg).
#   2. The commands with a printer that is made up (tests/print/printer.omg): one for
#      black and white, one for photos, one that only takes PDF, one that needs a driver.
#   3. What printers do to people: no paper, hanging up, silence, switched off.
#   4. On USB (tests/print/usb_test.omg), without a cable: how the service of tools/print/usb
#      gets on with printers that are odd in many ways, and the commands with two of them.
#   5. The window (tests/print/dialog_test.omg), without a screen, and then the program.
#   6. PDF read by poppler, where it is installed.
#
# Nothing here has ever been near a real printer.
#
# Linux only, like OMG OS programs.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "Printing (tools/print)"

if [ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ]; then
    echo "  - skipped (Linux only)"
    end_suite
fi

W="$TMPDIR_TEST/print"
mkdir -p "$W/bin" "$W/pages" "$W/home"
export HOME="$W/home" OMG_PRINT_STATE="$W/queue" OMG_NAMES_PORT=9
unset XDG_CONFIG_HOME XDG_STATE_HOME LPDEST PRINTER DISPLAY
export OMG_PRINT_USB="$W/cables"
PRINTER_PIDS=""

# All at once, because the fonts in them make it slow.
build_part() {
    "$OMG_NATIVE" --check "$1.omg" > "$2.check" 2>&1
    "$OMG_NATIVE" --build "$1.omg" "$2" > "$2.build" 2>&1
}
PARTS=(tools/print/print tools/print/usb/usb_printers tests/print/{parts,printer,raster,dialog_test,names,usb_test,cable_test} tests/usb/stand_in)
JOBS=""
for part in "${PARTS[@]}"; do
    build_part "$part" "$W/bin/${part##*/}" &
    JOBS="$JOBS $!"
done
wait $JOBS
for part in "${PARTS[@]}"; do
    assert_eq "omg --check finds nothing wrong with $part" "" "$(cat "$W/bin/${part##*/}.check")"
    assert_contains "$part builds" "built" "$(cat "$W/bin/${part##*/}.build")"
done
for name in omg-print lp lpstat cancel printers; do ln -s print "$W/bin/$name"; done
LP="$W/bin/lp" LPSTAT="$W/bin/lpstat" CANCEL="$W/bin/cancel" PRINTERS="$W/bin/printers"

# === The parts ==============================================================
# Each line is a check of its own.
while IFS= read -r line; do
    case "$line" in
        *FAILED*|*Error*|*Traceback*|*"exit code "[1-9]*) fail "by itself: ${line%%: FAILED*}" "$line" ;;
        *) pass "by itself: $line" ;;
    esac
done < <("$W/bin/parts" "$W/pages" 2>&1; echo "it got to the end, exit code $?")

section "Printing: pages as dots"
P="$W/pages"
for name in colour gray wide long-{normal,flipped,rotated,manual-tumble} short-{normal,flipped,rotated,manual-tumble}; do
    assert_contains "PWG and Apple's format have the same dots: $name" "are the same" "$("$W/bin/raster" --same "$P/$name.pwg" "$P/$name.urf" 2>&1)"
done
assert_eq "what is said about a page" "1: PWG 874 x 1240, colour, 150 dpi, 420 x 595 points, one side, turned [1, 1], quality 4, 2 pages, iso_a5_148x210mm; ink from 12,12 to 135,197 mm" "$("$W/bin/raster" "$P/colour.pwg" | head -n 1)"
assert_eq "and in Apple's" "1: Apple 874 x 1240, gray, 150 dpi, one side, quality 4, 2 pages; ink from 12,12 to 135,197 mm" "$("$W/bin/raster" "$P/gray.urf" | head -n 1)"
# Where the black box is on page $2, which is above at the left when nothing is turned.
darkest() { "$W/bin/raster" --map "$P/$1" | awk -v page="$2" '/^[0-9]+: /{n++; y=0; next} n==page && /#/ && !x{x=index($0,"#"); print (x < 10 ? "left" : "right"), (y < 7 ? "above" : "below")} {y++}' | head -n 1; }
assert_eq "a page as it is" "left above" "$(darkest colour.pwg 1)"
assert_eq "a wide page lies on its left side" "left below" "$(darkest wide.pwg 1)"
assert_eq "backs, for printers that turn or mirror them" \
    "long: left above, left below, right below, left above; short: left above, right above, left above, right below" \
    "long: $(darkest long-normal.pwg 2), $(darkest long-flipped.pwg 2), $(darkest long-rotated.pwg 2), $(darkest long-manual-tumble.pwg 2); short: $(darkest short-normal.pwg 2), $(darkest short-flipped.pwg 2), $(darkest short-rotated.pwg 2), $(darkest short-manual-tumble.pwg 2)"

# === The commands ===========================================================
# printer_start <name> <kind>: a printer with its files in $W/<name>. Sets PORT and PRINTER_PID.
printer_start() {
    local try i
    mkdir -p "$W/$1"
    for try in 1 2 3 4 5; do
        PORT=$((20000 + RANDOM % 10000))
        printer_run "$1" "$2"
        for ((i = 0; i < 50; i++)); do
            grep -q ready "$W/$1/log" 2> /dev/null && return 0
            kill -0 "$PRINTER_PID" 2> /dev/null || break
            sleep 0.1
        done
    done
    return 1
}
printer_run() {
    "$W/bin/printer" "$PORT" "$W/$1" "$2" > "$W/$1.out" 2>&1 < /dev/null &
    PRINTER_PID=$!
    PRINTER_PIDS="$PRINTER_PIDS $PRINTER_PID"
}
# wait_for <text> <command...>: until the command says that
wait_for() {
    local text="$1" i
    shift
    for ((i = 0; i < 150; i++)); do
        "$@" 2>&1 | grep -q -- "$text" && return 0
        sleep 0.1
    done
    return 1
}
# Until nothing waits any more, and the senders have gone.
wait_for_all() {
    local i
    for ((i = 0; i < 150; i++)); do
        [ -z "$("$LPSTAT")" ] && ! ls "$OMG_PRINT_STATE" | grep -q sender && return 0
        sleep 0.1
    done
    return 1
}
state() { sed 's/.*"state":"\([^"]*\)","says":"\([^"]*\)".*/\1 \2/' "$OMG_PRINT_STATE/jobs/$1/job.json" 2>&1; }

section "Printing: the commands"
printer_start office office; OFFICE_PORT=$PORT
printer_start photo photo; PHOTO_PORT=$PORT
printer_start pdf pdf; PDF_PORT=$PORT
printer_start driver driver; DRIVER_PORT=$PORT
assert_eq "without a printer" "lp: no printer is chosen, and none is found, neither on this network nor on USB. Choose one with: printers default NAME" "$(echo x | "$LP" 2>&1)"
# Only Linux has all addresses that begin with 127.
if [ "$(uname -s)" = "Linux" ]; then
    "$W/bin/names" > "$W/names.out" 2>&1 < /dev/null &
    PRINTER_PIDS="$PRINTER_PIDS $!"
    wait_for port cat "$W/names.out"
    assert_eq "printers that make themselves known, sorted by name" \
        "  attic     needs a driver   Old One;  Kitchen   on this network  Ink 5;  Upstairs  on this network  Laser 200" \
        "$(OMG_NAMES_PORT=$(sed -n 's/^port //p' "$W/names.out") "$PRINTERS" 2>&1 | paste -sd ';')"
    assert_eq "with two or more nobody chooses for people" "lp: no printer is chosen: there is attic, Kitchen, Upstairs. Choose one with: printers default NAME" \
        "$(echo x | OMG_NAMES_PORT=$(sed -n 's/^port //p' "$W/names.out") "$LP" 2>&1)"
fi
assert_eq "a printer by the address of a computer" "Office Laser: ipp://127.0.0.1:$OFFICE_PORT/ipp/print" "$("$PRINTERS" add "127.0.0.1:$OFFICE_PORT" 2>&1)"
assert_eq "one by its own address, with a name of my choice" "Photos: ipp://127.0.0.1:$PHOTO_PORT/ipp/print" "$("$PRINTERS" add "ipp://127.0.0.1:$PHOTO_PORT/ipp/print" Photos 2>&1)"
"$PRINTERS" add "127.0.0.1:$PDF_PORT" > /dev/null
"$PRINTERS" add "127.0.0.1:$DRIVER_PORT" > /dev/null
assert_contains "nobody at an address" "there is no printer 127.0.0.1:1: 127.0.0.1 port 1: Connection refused" "$("$PRINTERS" add 127.0.0.1:1 2>&1)"
assert_eq "all of them" "* Office Laser  ready  Made Up 1000
  Photos        ready  Made Up 1000
  Archive       ready  Made Up 1000
  Needs Driver  ready  Made Up 1000" "$("$PRINTERS" 2> /dev/null)"
assert_eq "the first one is the usual one" "Office Laser" "$("$PRINTERS" default)"
assert_eq "what one can do" "Name:       Office Laser
Model:      Made Up 1000
Place:      2nd floor
Address:    ipp://127.0.0.1:$OFFICE_PORT/ipp/print
State:      ready
Ink:        Black: 40 %
Prints:     in black and white, on both sides, 300, 600 dpi
Paper:      A4 (in it now)
            Letter, A5
Trays:      tray-1, tray-2
Kinds:      stationery, photographic" "$("$PRINTERS" show)"

assert_eq "a text" "request id is Office_Laser-1 (1 file(s))" "$(seq 1 100 | "$LP" 2>&1)"
wait_for "it has all of document 1" cat "$W/office/log"
assert_eq "is on the paper" "1: PWG 2480 x 3508, gray, 300 dpi, 595 x 842 points, one side, turned [1, 1], quality 4, 2 pages, iso_a4_210x297mm; ink from 12,13 to 16,282 mm
2: PWG 2480 x 3508, gray, 300 dpi, 595 x 842 points, one side, turned [1, 1], quality 4, 2 pages, iso_a4_210x297mm; ink from 12,13 to 18,164 mm" "$("$W/bin/raster" "$W/office/1")"
printf 'one\n' > "$W/one.txt"
printf 'two\n' > "$W/two.txt"
"$LP" -s -n 3 -t 'My title' -o media=a5,tray-2 -o "sides=two-sided-long-edge print-quality=best" "$W/one.txt" "$W/two.txt"
wait_for "it has all of document 2" cat "$W/office/log"
assert_eq "what the printer is told" "Create-Job job-name=My title copies=3 sides=two-sided-long-edge print-color-mode=monochrome print-quality=5 media-col={ media-size: { x-dimension: 14800 y-dimension: 21000 } media-source: tray-2 }" "$(grep Create-Job "$W/office/log" | tail -n 1)"
assert_eq "each file begins on a new sheet" "ink nothing ink" "$("$W/bin/raster" "$W/office/2" | sed 's/.*; \([a-z]*\).*/\1/' | xargs)"
seq 1 60 | "$LP" -s -o landscape -P 2- -d office "$W/one.txt" -
wait_for "it has all of document 3" cat "$W/office/log"
assert_contains "pages 2 and up, lying on the side" "2: PWG 2480 x 3508, gray, 300 dpi, 595 x 842 points, one side, turned [1, 1], quality 4, 2 pages" "$("$W/bin/raster" "$W/office/3")"
PICTURE="tools/desktop/usr/share/icons/hicolor/128x128/apps/edit.png"
"$LP" -s -d photos -n 2 "$PICTURE"
wait_for "it has all of document 1" cat "$W/photo/log"
assert_contains "a picture in colour, twice in the file for a printer that makes one copy" "2: Apple 2480 x 3508, colour, 300 dpi, one side, quality 4, 2 pages; ink from" "$("$W/bin/raster" "$W/photo/1")"
"$LP" -s -d archive -P 1-2 "$P/pages.pdf"
wait_for "it has all of document 1" cat "$W/pdf/log"
assert_eq "a PDF goes as it is to a printer that takes it" "same" "$(cmp "$P/pages.pdf" "$W/pdf/1" && echo same)"
assert_contains "in one step for an old printer, which chooses the pages" "Print-Job job-name=pages.pdf document-format=application/pdf sides=one-sided print-color-mode=color print-quality=4 media=iso_a4_210x297mm page-ranges=1-2" "$(cat "$W/pdf/log")"
"$LP" -s -d archive "$W/one.txt"
wait_for "it has all of document 2" cat "$W/pdf/log"
assert_eq "a text becomes a PDF there" "%PDF-1.7" "$(head -n 1 "$W/pdf/2")"

# Drawn here, for a printer that takes none. What was a text before looks the same again.
"$LP" -s -t dots "$P/pages.pdf"
wait_for "it has all of document 4" cat "$W/office/log"
assert_eq "a PDF for a printer that takes none" "1: PWG 2480 x 3508, gray, 300 dpi, 595 x 842 points, one side, turned [1, 1], quality 4, 2 pages, iso_a4_210x297mm; ink from 17,18 to 80,88 mm" "$("$W/bin/raster" "$W/office/4" | head -n 1)"
"$LP" -s -d photos -P 2 -o print-scaling=fit tests/pdf/files/paper.pdf
wait_for "it has all of document 2" cat "$W/photo/log"
assert_eq "one page, as large as the paper" "2480 x 3508, colour, 300 dpi, one side, quality 4, 1 pages" "$("$W/bin/raster" "$W/photo/2" | sed 's/^1: Apple //; s/;.*//')"
"$LP" -s -d archive -o print-scaling=fit "$P/pages.pdf"
wait_for "it has all of document 3" cat "$W/pdf/log"
assert_contains "a printer that takes PDF gets another one when the size is not the same" "%PDF-1.7" "$(cmp -s "$P/pages.pdf" "$W/pdf/3" || head -n 1 "$W/pdf/3")"
assert_eq "one with a password" "lp: Office Laser: locked-aes-256.pdf: it is locked with a password" "$("$LP" tests/pdf/files/locked-aes-256.pdf 2>&1)"
printf '%%PDF-1.4\nnothing' > "$W/empty.pdf"
assert_eq "one without pages" "lp: Office Laser: empty.pdf: there are no pages in it" "$("$LP" "$W/empty.pdf" 2>&1)"
assert_eq "a printer that needs a driver" "lp: Needs Driver: the printer takes none of the formats that this can make, so it needs a driver, and there are none here" "$("$LP" -d needs "$W/one.txt" 2>&1)"
assert_eq "a file that is not there" "lp: /none: No such file or directory" "$("$LP" /none 2>&1)"
assert_contains "a program is not printed" "only texts, pictures and PDF files can be printed" "$("$LP" "$LP" 2>&1)"
assert_eq "a printer that is not there" "lp: there is no printer nobody, only Office Laser, Photos, Archive, Needs Driver" "$("$LP" -d nobody "$W/one.txt" 2>&1)"
assert_eq "paper that it does not have" "lp: Office Laser: the printer has no paper a3" "$("$LP" -o media=a3 "$W/one.txt" 2>&1)"
assert_contains "words that mean nothing" "unknown option colour" "$("$LP" -o colour=1 "$W/one.txt" 2>&1)"
assert_contains "pages that are none" "3-1 are no pages" "$("$LP" -P 3-1 "$W/one.txt" 2>&1)"

"$PRINTERS" set office size=a5 quality=best
assert_contains "what is used when nothing is said" 'size = "iso_a5_148x210mm"' "$(cat "$HOME/.config/omg/printers.toml")"
assert_contains "it has to be something that the printer has" "size can be A4, Letter, A5, not a3" "$("$PRINTERS" set office size=a3 2>&1)"
assert_contains "a page to try it" "request id is Office_Laser-" "$("$PRINTERS" test office 2>&1)"
wait_for "it has all of document 5" cat "$W/office/log"
assert_contains "is on that paper" "PWG 3496 x 4961, gray, 600 dpi" "$("$W/bin/raster" "$W/office/5")"
"$PRINTERS" set office size= quality=
"$PRINTERS" identify
assert_contains "it makes itself known" "Identify-Printer" "$(cat "$W/office/log")"
assert_eq "a printer that has no light" "printers: Photos: it cannot make itself known" "$("$PRINTERS" identify photos 2>&1)"
assert_eq "another usual one" "system default destination: Photos" "$("$PRINTERS" default photos; "$LPSTAT" -d)"
assert_eq "or what a variable says" "system default destination: Archive" "$(PRINTER=Archive "$LPSTAT" -d)"
"$PRINTERS" default "Office Laser"
"$PRINTERS" remove "Needs Driver"
assert_eq "one less" "device for Office_Laser: ipp://127.0.0.1:$OFFICE_PORT/ipp/print
device for Photos: ipp://127.0.0.1:$PHOTO_PORT/ipp/print
device for Archive: ipp://127.0.0.1:$PDF_PORT/ipp/print" "$("$LPSTAT" -v)"
assert_eq "nobody else can read what is printed" "700" "$(stat -c %a "$W/queue")"
wait_for_all

# === When something is wrong ================================================
section "Printing: when something is wrong"
# A printer and a queue of their own, so that the numbers begin at 1.
export OMG_PRINT_STATE="$W/trouble-queue"
T="$W/trouble"
printer_start trouble office
URI="ipp://127.0.0.1:$PORT/ipp/print"
"$PRINTERS" add "$URI" Trouble > /dev/null
export LPDEST=Trouble
mood() { echo "$1" > "$T/mood"; }
# More than what fits into a connection that nobody reads from: pages of noise.
awk 'BEGIN { srand(7); for (y = 0; y < 640; y++) { s = ""; for (x = 0; x < 80; x++) s = s sprintf("%c", 33 + int(rand() * 90)); print s } }' > "$W/long.txt"

mood paper
"$LP" -s "$W/long.txt"
wait_for "no paper" "$LPSTAT"
assert_eq "no paper: it waits, and says so" "sending there is no paper in it" "$(state 1)"
assert_eq "so does the printer" "printer Trouble is stopped.
	there is no paper in it" "$("$LPSTAT" -p trouble)"
echo "behind it" | "$LP" -s
assert_eq "another one waits behind it" "waiting " "$(state 2)"
"$CANCEL" 1
assert_eq "taken back in the middle" "cancelled " "$(state 1)"
assert_contains "the printer knows it" "Cancel-Job job-id=1" "$(cat "$T/log")"
mood ""
wait_for "done" state 2
assert_eq "and the next one is printed" "done " "$(state 2)"

mood cut
"$LP" -s "$W/long.txt"
wait_for "done" state 3
assert_eq "it hangs up in the middle: sent once more" "it hangs up, it has all of document 4, done " "$(grep -o "it hangs up" "$T/log"), $(grep -o "it has all of document 4" "$T/log"), $(state 3)"
mood busy
"$LP" -s "$W/one.txt"
wait_for "busy" state 4
assert_eq "busy" "waiting it is busy" "$(state 4)"
mood ""
wait_for "done" state 4
assert_eq "until it is not" "done " "$(state 4)"
mood jam
"$LP" -s "$W/one.txt"
wait_for "failed" state 5
assert_eq "it gives up" "failed the printer gave up: the paper is torn" "$(state 5)"
mood damaged
"$LP" -s "$W/one.txt"
wait_for "failed" state 6
assert_eq "it does not like the document" "failed the document is damaged" "$(state 6)"
mood held
"$LP" -s "$W/one.txt"
wait_for "release" state 7
assert_eq "a printer with a code" "printing somebody has to release it at the printer" "$(state 7)"
mood forget
wait_for "done" state 7
assert_eq "a printer that forgets what is done" "done " "$(state 7)"
mood garbage
assert_contains "something that is no printer" "printers: Trouble: " "$("$PRINTERS" show trouble 2>&1)"
mood ""

# Switched off, and the sender is gone as well, as after a restart.
kill "$PRINTER_PID"
wait "$PRINTER_PID" 2> /dev/null
assert_eq "a printer that is switched off gets jobs all the same" "request id is Trouble-8 (1 file(s))" "$("$LP" "$W/one.txt" 2>&1)"
wait_for "answer" state 8
assert_eq "they wait" "waiting the printer does not answer" "$(state 8)"
kill -9 "$(ps -eo pid,args | awk -v u="$URI" '$3 == "--sender" && $4 == u { print $1 }')"
printer_run trouble office
sleep 0.3
"$LPSTAT" > /dev/null
wait_for "done" state 8
assert_eq "and are printed when it is there again" "done " "$(state 8)"

# The desktop does this when somebody logs in.
kill "$PRINTER_PID"
wait "$PRINTER_PID" 2> /dev/null
"$LP" -s "$W/one.txt"
wait_for "answer" state 9
kill -9 "$(ps -eo pid,args | awk -v u="$URI" '$3 == "--sender" && $4 == u { print $1 }')"
printer_run trouble office
sleep 0.3
assert_eq "omg-print sends what was left behind" "" "$("$W/bin/omg-print" --go-on 2>&1)"
wait_for "done" state 9
assert_eq "all of it" "done " "$(state 9)"

BEFORE=$(grep -c "it has all" "$T/log")
JOBS=""
for i in 1 2 3 4 5 6 7 8; do
    echo "$i" | "$LP" -s &
    JOBS="$JOBS $!"
done
wait $JOBS
wait_for_all
assert_eq "eight at once are all printed" "8" "$(for i in 10 11 12 13 14 15 16 17; do echo "$(state "$i")"; done | grep -c done)"
assert_eq "each of them once" "8" "$(($(grep -c "it has all" "$T/log") - BEFORE))"
assert_eq "cancel says what is over" "cancel: Trouble-10 is done already
cancel: there is no job 99" "$("$CANCEL" 10 99 2>&1)"
mood stuck
"$LP" -s "$W/one.txt"
"$CANCEL" -a
assert_eq "nothing is left after cancel -a" "" "$("$LPSTAT")"
wait_for_all
assert_eq "and nobody stays behind" "" "$(ls "$OMG_PRINT_STATE" | grep sender)"
assert_eq "all questions to the printers were good" "" "$(cat "$W"/{office,photo,pdf,driver,trouble}/log | grep "WRONG\|broken")"

# TLS, with a certificate that the printer has made itself.
if command -v openssl > /dev/null && command -v python3 > /dev/null; then
    for name in old new; do
        openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 3 -subj "/CN=Made Up $name" -keyout "$W/$name.key" -out "$W/$name.pem" 2> /dev/null
    done
    # tls_start <certificate> [port]: sets TLS_PORT and TLS_PID
    tls_start() {
        local try
        for try in 1 2 3 4 5; do
            TLS_PORT=${2:-$((20000 + RANDOM % 12000))}
            python3 tests/scan/tls.py "$PDF_PORT" "$W/$1.pem" "$W/$1.key" "$TLS_PORT" > "$W/tls.out" 2>&1 &
            TLS_PID=$!
            wait_for . cat "$W/tls.out"
            [ "$(cat "$W/tls.out")" = ready ] && break
            kill "$TLS_PID" 2> /dev/null
        done
    }
    sum_of() { openssl x509 -in "$W/$1.pem" -noout -fingerprint -sha256 | sed 's/.*=//' | tr A-F a-f; }
    tls_start old
    assert_eq "a printer that speaks TLS" "Safe: ipps://127.0.0.1:$TLS_PORT/ipp/print" "$("$PRINTERS" add "ipps://127.0.0.1:$TLS_PORT/ipp/print" Safe 2>&1)"
    BEFORE=$(grep -c "it has all" "$W/pdf/log")
    tls_id="$("$LP" -d safe "$W/one.txt" 2>&1 | sed 's/.*Safe-\([0-9]*\) .*/\1/')"
    wait_for "done" state "$tls_id"
    assert_eq "prints" "done  1" "$(state "$tls_id") $(($(grep -c "it has all" "$W/pdf/log") - BEFORE))"
    kill "$TLS_PID"
    wait "$TLS_PID" 2> /dev/null
    tls_start new "$TLS_PORT"
    tls_id="$("$LP" -d safe "$W/one.txt" 2>&1 | sed 's/.*Safe-\([0-9]*\) .*/\1/')"
    wait_for "certificate" state "$tls_id"
    assert_eq "another certificate at the same place: it waits, and says why" "waiting the printer shows another certificate than before, so nothing is sent to it" "$(state "$tls_id")"
    assert_contains "so does lpstat" "printer Safe does not answer: the printer shows another certificate" "$("$LPSTAT" -p safe)"
    assert_eq "and nothing was sent" "1" "$(($(grep -c "it has all" "$W/pdf/log") - BEFORE))"
    assert_eq "until somebody says that it is right" "Safe is the one with the certificate $(sum_of new)" "$("$PRINTERS" trust safe 2>&1)"
    "$LPSTAT" > /dev/null
    wait_for "done" state "$tls_id"
    assert_eq "then it is printed" "done " "$(state "$tls_id")"
    assert_eq "one without TLS has nothing to trust" "Archive does not show a certificate, or one that an authority has signed" "$("$PRINTERS" trust archive 2>&1)"
    kill "$TLS_PID"
    "$PRINTERS" remove Safe
else
    echo "  - TLS is not tested: that needs openssl and python3"
fi

# === On USB =================================================================
section "Printing: on USB"
# usb_ways <moods>: a printer that is odd in these ways, with everything of its own
usb_ways() {
    local dir="$W/usb-${1//:/-}"
    mkdir -p "$dir/cables"
    PRINTER_PIDS="" printer_start "usb-${1//:/-}" office
    OMG_PRINT_USB="$dir/cables" timeout 100 "$W/bin/usb_test" ways "$dir" "$PORT" "$W/bin/usb_printers" "$W/bin/stand_in" "$1" > "$dir/said.txt" 2>&1
    echo "exit code $?" >> "$dir/said.txt"
    kill "$PRINTER_PID"
}
USB_WAYS=("" one three alt second chunks endless empty crumbs full early left halfway proud deaf nameless twin slow one:deaf left:halfway:proud one:halfway:proud alt:chunks:empty:three)
JOBS=""
for way in "${USB_WAYS[@]}"; do
    usb_ways "$way" &
    JOBS="$JOBS $!"
    while [ "$(jobs -rp | grep -cFx "$(printf '%s\n' $JOBS)")" -ge 4 ]; do sleep 0.1; done
done
wait $JOBS
for way in "${USB_WAYS[@]}"; do
    assert_eq "a printer on USB${way:+ that is \"$way\"}" "exit code 0" "$(grep "FAILED\|rror\|exit code" "$W/usb-${way//:/-}/said.txt" | cut -c1-300)"
done
mkdir -p "$W/usb-by-itself"
while IFS= read -r line; do
    case "$line" in
        *FAILED*|*Error*|*Traceback*|*"exit code "[1-9]*) fail "the service: ${line%%: FAILED*}" "$line" ;;
        *) pass "the service: $line" ;;
    esac
done < <("$W/bin/cable_test" "$W/usb-by-itself" 2> "$W/usb-by-itself.txt"; echo "it got to the end, exit code $?")
assert_eq "whoever speaks with one that is nobody's printer" "" "$(cat "$W"/usb-*/log | grep "WRONG\|broken")"

# Two that say the same about themselves, behind one service, which is told when something
# changes. The first is printed on with the commands.
U="$W/usb"
mkdir -p "$U/sys" "$OMG_PRINT_USB"
mkfifo "$U/news"
printer_start usb-first office; FIRST_PORT=$PORT
printer_start usb-second photo; SECOND_PORT=$PORT
printf '#!/bin/bash\necho\nexec cat "%s"\n' "$U/news" > "$U/news.sh"
printf '#!/bin/bash\ncase "$1" in */005|*/007) port=%s ;; *) port=%s ;; esac\nexec "%s" "printer:twin:port=$port" "$1"\n' "$FIRST_PORT" "$SECOND_PORT" "$W/bin/stand_in" > "$U/talk.sh"
chmod +x "$U"/*.sh
"$W/bin/usb_printers" --dir "$OMG_PRINT_USB" --talk "$U/talk.sh" --news "$U/news.sh" --sys "$U/sys" --dev /none 2> "$U/said.txt" &
USB_PID=$!
exec 7> "$U/news"
"$W/bin/usb_test" plug "$U/sys" 1-2 5 twin; echo >&7
wait_for made-up-1000 ls "$OMG_PRINT_USB"
"$W/bin/usb_test" plug "$U/sys" 1-3 6 twin; echo >&7
wait_for made-up-1000-2 ls "$OMG_PRINT_USB"
assert_eq "two of the same kind, one with the name of another on the network" "  Office Laser (USB)  on USB  Made Up 1000
  Photo & Ink         on USB  Made Up 1000" "$("$PRINTERS" 2> /dev/null | tail -n 2)"
assert_eq "it can have a name of my choice" "Cable: ipp+usb://made-up-1000/ipp/print" "$("$PRINTERS" add "Office Laser (USB)" Cable 2>&1)"
assert_eq "and is there once" "Office Laser, Photos, Archive, Trouble, Cable, Photo & Ink" "$("$LP" -d nobody "$W/one.txt" 2>&1 | sed 's/.*only //')"
assert_eq "nobody else gets to it" "srw-rw----" "$(stat -c %A "$OMG_PRINT_USB/made-up-1000")"
export OMG_PRINT_STATE="$W/usb-queue"
echo "over the cable" | "$LP" -s -d cable
wait_for "done" state 1
assert_eq "it is printed" "done , it has all of document 1" "$(state 1), $(grep -o "it has all of document 1" "$W/usb-first/log")"
echo paper > "$W/usb-first/mood"
"$LP" -s -d cable "$W/long.txt"
wait_for "no paper" state 2
assert_eq "without paper the other interface says so" "sending there is no paper in it" "$(state 2)"
"$CANCEL" 2
echo > "$W/usb-first/mood"
"$W/bin/usb_test" pull "$U/sys" 1-2; echo >&7
"$W/bin/usb_test" pull "$U/sys" 1-3; echo >&7
echo "later" | "$LP" -s -d cable 2>&1
wait_for "answer" state 3
assert_eq "pulled out: what is printed waits" "waiting the printer does not answer" "$(state 3)"
assert_eq "and there is nothing left of it" "" "$(ls "$OMG_PRINT_USB")"
assert_contains "one hears why" "does not answer: it is not plugged in, or switched off" "$("$LPSTAT" -p cable)"
"$W/bin/usb_test" plug "$U/sys" 2-1 7 twin; echo >&7
wait_for "done" state 3
assert_eq "it goes on when it is there again, in another place" "done " "$(state 3)"
kill "$USB_PID"
wait "$USB_PID"
assert_eq "the service ends when it is told to" "0 " "$? $(ls "$OMG_PRINT_USB")"
assert_eq "without a word" "" "$(cat "$U/said.txt")"
exec 7>&-
wait_for_all
"$OMG_NATIVE" --build --raw tools/usb/raw/news.omg "$W/bin/omg-usb-news" > /dev/null 2>&1
assert_eq "the program that hears of news says that it listens, and ends with its input" "1" "$(sleep 0.5 | "$W/bin/omg-usb-news" | wc -l)"

# === The window =============================================================
# With printers, a home and a queue of its own.
section "Printing: the window"
printer_start desk office; DESK_PORT=$PORT
printer_start ink photo; INK_PORT=$PORT
mkdir -p "$W/desk-home"
own_home() { env -u OMG_SCALE -u OMG_THEME -u LPDEST HOME="$W/desk-home" OMG_PRINT_STATE="$W/desk-queue" OMG_FONTS=tools/draw/fonts "$@"; }
while IFS= read -r line; do
    case "$line" in
        *FAILED*|*Error*|*Traceback*|*"exit code "[1-9]*) fail "the window: ${line%%: FAILED*}" "$line" ;;
        *) pass "the window: $line" ;;
    esac
done < <(own_home "$W/bin/dialog_test" "$W/pages" "$DESK_PORT" "$INK_PORT" "$LP" "$W/desk" 2>&1; echo "it got to the end, exit code $?")
show_window() {
    local pid
    own_home "$W/bin/omg-print" "$W/one.txt" > "$W/window.out" 2>&1 < /dev/null &
    pid=$!
    sleep 2
    assert_eq "the program opens its window and goes on" "running" "$(kill -0 $pid 2> /dev/null && echo running; cat "$W/window.out")"
    kill $pid 2> /dev/null
    wait $pid 2> /dev/null
}
with_display show_window

# === Others =================================================================
section "Printing: with the programs of others"
if command -v pdftotext > /dev/null && command -v pdffonts > /dev/null; then
    assert_contains "poppler reads the letters of a PDF" "Größe Ελλάδα Россия" "$(pdftotext -layout "$P/pages.pdf" - 2>&1)"
    assert_contains "also from right to left" "שלום" "$(pdftotext "$P/pages.pdf" - 2>&1)"
    assert_eq "and finds all fonts in it" "" "$(pdffonts "$P/pages.pdf" 2>&1 | tail -n +3 | awk '{ if ($(NF-4) != "yes" || $(NF-3) != "yes" || $(NF-2) != "yes") print }')"
else
    echo "  - poppler is not installed"
fi

for pid in $PRINTER_PIDS; do kill "$pid" 2> /dev/null; done
wait 2> /dev/null
