#!/bin/bash
# Scanning (tools/scan): scan and scanners.
#
#   1. The parts by themselves (tests/scan/parts.omg).
#   2. The commands with scanners that are made up (tests/scan/scanner.omg): one with glass
#      and a feeder for both sides, one with only glass, one with only a feeder, and two that
#      describe themselves in other ways.
#   3. What scanners do to people: no paper, paper that is stuck, others who scan, hanging up,
#      silence, and Ctrl+C in the middle.
#   4. Finding them: on the network, with a made-up service of names, and on USB, without a
#      cable, behind the service of tools/print/usb.
#   5. The window (tests/scan/dialog_test.omg), without a screen, and then the program.
#   6. The files read by poppler, and the made-up scanner used by SANE, where these are
#      installed.
#
# Nothing here has ever been near a real scanner.
#
# Linux only, like OMG OS programs.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "Scanning (tools/scan)"

if [ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ]; then
    echo "  - skipped (Linux only)"
    end_suite
fi

W="$TMPDIR_TEST/scan"
mkdir -p "$W/bin" "$W/parts" "$W/home" "$W/out" "$W/tmp"
export HOME="$W/home" OMG_NAMES_PORT=9 TMPDIR="$W/tmp" LANG=C.UTF-8
unset XDG_CONFIG_HOME SCANNER LC_ALL LC_PAPER DISPLAY
export OMG_PRINT_USB="$W/cables"

build_part() {
    "$OMG_NATIVE" --check "$1.omg" > "$2.check" 2>&1
    "$OMG_NATIVE" --build "$1.omg" "$2" > "$2.build" 2>&1
}
PARTS=(tools/scan/scan tools/print/print tools/print/usb/usb_printers tests/scan/{parts,scanner,dialog_test} tests/print/{names,printer,usb_test} tests/usb/stand_in)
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
mv "$W/bin/scan" "$W/bin/omg-scan"
ln -s omg-scan "$W/bin/scan"
ln -s omg-scan "$W/bin/scanners"
# Who copies has what prints beside it.
mv "$W/bin/print" "$W/bin/omg-print"
ln -s omg-print "$W/bin/printers"
SCAN="$W/bin/scan" SCANNERS="$W/bin/scanners"

# === The parts ==============================================================
# Each line is a check of its own.
while IFS= read -r line; do
    case "$line" in
        *FAILED*|*Error*|*Traceback*|*"exit code "[1-9]*) fail "by itself: ${line%%: FAILED*}" "$line" ;;
        *) pass "by itself: $line" ;;
    esac
done < <("$W/bin/parts" "$W/parts" 2>&1; echo "it got to the end, exit code $?")

# === The commands ===========================================================
# scanner_start <name> <kind> <sheets>: a scanner with its files in $W/<name>. Sets PORT and
# SCANNER_PID.
scanner_start() {
    local try i
    mkdir -p "$W/$1"
    echo "$3" > "$W/$1/paper"
    for try in 1 2 3 4 5; do
        PORT=$((20000 + RANDOM % 12000))
        "$W/bin/scanner" "$PORT" "$W/$1" "$2" > "$W/$1.out" 2>&1 < /dev/null &
        SCANNER_PID=$!
        for ((i = 0; i < 100; i++)); do
            grep -q ready "$W/$1/log" 2> /dev/null && return 0
            kill -0 "$SCANNER_PID" 2> /dev/null || break
            sleep 0.1
        done
    done
    return 1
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
# How large the pages of a PDF are, and how they are turned.
pages_of() { grep -a -o '/MediaBox \[[^]]*\]\( /Rotate [0-9]*\)\?' "$1" | sed 's/.MediaBox//' | paste -sd ';'; }

section "Scanning: the commands"
scanner_start all all 0; ALL="escl://127.0.0.1:$PORT/eSCL"
scanner_start flat glass 0; FLAT="escl://127.0.0.1:$PORT/eSCL"
scanner_start stack feeder 2; STACK="escl://127.0.0.1:$PORT/eSCL"
scanner_start word word 2; WORD="escl://127.0.0.1:$PORT/eSCL"
scanner_start fine fine 0; FINE="escl://127.0.0.1:$PORT/eSCL"
O="$W/out"
assert_contains "without a scanner" "scan: no scanner is found, neither on this network nor on USB" "$("$SCAN" "$O/none.pdf" 2>&1)"
assert_eq "one is added by its address, with the name that it has" "Made Up Scan 3000 & Co: $ALL" "$("$SCANNERS" add "$ALL")"
assert_eq "and is the usual one, as there is no other" "scan: page 1: 210 x 297 mm, 300 dpi, colour
$O/one.pdf: 1 page" "$("$SCAN" "$O/one.pdf" 2>&1)"
assert_eq "it is as large as the paper" " [0 0 595.2 841.92]" "$(pages_of "$O/one.pdf")"
"$SCANNERS" add "$FLAT" Flat > /dev/null
"$SCANNERS" add "$STACK" Stack > /dev/null
"$SCANNERS" add "$WORD" Word > /dev/null
"$SCANNERS" add "$FINE" Fine > /dev/null
assert_contains "with several it has to be said which" "there is more than one scanner: Made Up Scan 3000 & Co, Flat, Stack, Word, Fine. Name one with -d" "$("$SCAN" "$O/none.pdf" 2>&1)"
"$SCANNERS" default "made up"
assert_eq "or which one is the usual one" "Made Up Scan 3000 & Co" "$("$SCANNERS" default)"
assert_contains "the list says so" "* Made Up Scan 3000 & Co  ready            Made Up Scan 3000 & Co" "$("$SCANNERS" 2> /dev/null)"
assert_eq "a file that is there stays as it is" "scan: $O/one.pdf is there already; -f overwrites it" "$("$SCAN" "$O/one.pdf" 2>&1)"
assert_eq "unless one wants that" "$O/one.pdf: 1 page" "$("$SCAN" -f "$O/one.pdf" 2> /dev/null)"
echo 3 > "$W/all/paper"
assert_eq "paper in the feeder is taken first, all of it" "$O/three.pdf: 3 pages" "$("$SCAN" "$O/three.pdf" 2> /dev/null)"
echo 2 > "$W/all/paper"
assert_eq "both sides, in gray, coarser" "scan: page 1: 210 x 297 mm, 100 dpi, gray
scan: page 2: 210 x 297 mm, 100 dpi, gray
scan: page 3: 210 x 297 mm, 100 dpi, gray
scan: page 4: 210 x 297 mm, 100 dpi, gray
$O/both.pdf: 4 pages" "$("$SCAN" -s both -g -r 100 "$O/both.pdf" 2>&1)"
assert_eq "a small sheet, turned" " [0 0 419.52 297.6] /Rotate 90" "$("$SCAN" -q -s glass -p 148x105 -t 90 "$O/card.pdf"; pages_of "$O/card.pdf")"
assert_eq "as pictures, with numbers" "$O/p-1.png to $O/p-2.png: 2 pages" "$(echo 2 > "$W/all/paper"; "$SCAN" -r 75 "$O/p.png" 2> /dev/null)"
assert_eq "again under this name: those that are there stay" "scan: $O/p-1.png is there already and stays
$O/p 2-1.png to $O/p 2-2.png: 2 pages" "$(echo 2 > "$W/all/paper"; "$SCAN" -r 75 "$O/p.png" 2>&1 | grep -v "^scan: page")"
assert_eq "too many dots for PNG: it says so before paper moves" "scan: Fine: A page with so many dots is too large for a PNG picture. PDF and JPEG have room for it. 0" \
    "$("$SCAN" -d fine -r 1200 "$O/fine.png" 2>&1) $(grep -c "^POST" "$W/fine/log")"
echo letter > "$W/all/mood"
echo 2 > "$W/all/paper"
assert_eq "with -w the words are read, whatever language they are in" "scan: page 1: 210 x 297 mm, 200 dpi, gray
scan: page 2: 210 x 297 mm, 200 dpi, gray
scan: page 1: 5 lines read
scan: page 2: 5 lines read
$O/letter.pdf: 2 pages" "$("$SCAN" -w -r 200 "$O/letter.pdf" 2>&1)"
echo wrong > "$W/all/mood"
assert_eq "a sheet that lies the wrong way round is turned" "scan: page 1: 5 lines read, turned by 180 degrees  [0 0 595.08 841.68] /Rotate 180" \
    "$("$SCAN" -w -r 200 "$O/wrong.pdf" 2>&1 | grep -v -e mm -e "1 page$") $(pages_of "$O/wrong.pdf")"
assert_eq "unless somebody says how" " [0 0 595.08 841.68]" "$("$SCAN" -q -w -t 0 -r 200 "$O/as-is.pdf"; pages_of "$O/as-is.pdf")"
echo > "$W/all/mood"
assert_eq "words need a PDF" "scan: -w is for a PDF, a picture has no place for words" "$("$SCAN" -w "$O/letter.png" 2>&1 | head -n 1)"
if command -v pdftotext > /dev/null; then
    assert_contains "others find them too" "Visitors can climb the stairs every Sunday between two and five." "$(pdftotext "$O/letter.pdf" - | tr '\n' ' ')"
    assert_contains "in every language" "Mörtel gemischt oder Suppe gebracht haben. Am Sonntag kann man" "$(pdftotext "$O/letter.pdf" - | tr '\n' ' ')"
    assert_contains "and on a page that was turned" "The lamp on the north pier was lit again on Tuesday." "$(pdftotext "$O/wrong.pdf" - | tr '\n' ' ')"
fi
mkdir "$O/folder.pdf"
assert_contains "what cannot be saved is not thrown away" "; the page is in $W/tmp/scan-" "$("$SCAN" -f -q "$O/folder.pdf" 2>&1)"
assert_eq "but there for whoever wants it" "1.jpg" "$(ls "$W/tmp"/scan-*)"
rm -r "$W/tmp"/scan-*
assert_eq "a JPEG picture is what the scanner sent" "JFIF" "$("$SCAN" -q -s glass "$O/p.jpg"; head -c 10 "$O/p.jpg" | tail -c 4)"
assert_eq "a name for whoever says none" "Scan $(date +%F).pdf, Scan $(date +%F) 2.pdf" "$(cd "$O" && "$SCAN" -q && "$SCAN" -q && ls | grep '^Scan' | sort -r | paste -sd , | sed 's/,/, /')"
assert_eq "one with only a feeder" "$O/stack.pdf: 2 pages" "$("$SCAN" -d stack "$O/stack.pdf" 2> /dev/null)"
assert_eq "has no glass" "scan: Stack: the scanner has no glass" "$("$SCAN" -d stack -s glass "$O/none.pdf" 2>&1)"
assert_eq "and cannot turn sheets over" "scan: Stack: the scanner cannot scan both sides" "$("$SCAN" -d stack -s both "$O/none.pdf" 2>&1)"
assert_eq "one with only glass" "scan: Flat: the scanner has no feeder" "$("$SCAN" -d flat -s feeder "$O/none.pdf" 2>&1)"
assert_eq "one that says in a word that it does both sides" "$O/word.pdf: 4 pages" "$("$SCAN" -d word -s both "$O/word.pdf" 2> /dev/null)"
assert_contains "one that can do any resolution" "444 dpi" "$("$SCAN" -d fine -r 444 "$O/fine.pdf" 2>&1)"
assert_contains "or its finest" "1200 dpi" "$("$SCAN" -d fine -r 5000 -p 20x20 "$O/finest.pdf" 2>&1)"
assert_eq "paper that is too large" "scan: Flat: this paper is too large for the scanner" "$("$SCAN" -d flat -p a3 "$O/none.pdf" 2>&1)"
assert_contains "another ending" "the name has to end in .pdf, .jpg or .png" "$("$SCAN" "$O/none.txt" 2>&1)"
assert_eq "a folder that is not there" "scan: there is no folder $O/none" "$("$SCAN" "$O/none/a.pdf" 2>&1)"
assert_contains "a scanner that is not there" "there is no scanner nobody, only Made Up Scan 3000 & Co, Flat, Stack, Word, Fine" "$("$SCAN" -d nobody "$O/none.pdf" 2>&1)"
assert_eq "what is known about one" "Name:       Flat
Model:      Made Up Scan 3000 & Co
Address:    $FLAT
State:      ready
Scans from: the glass
            up to 216 x 297 mm: A4, Letter, A5, A6, Photo, 10 × 15 cm, Bank card
            in colour: 75, 100, 200, 300, 600 dpi
            in gray: 75, 100, 200, 300, 600 dpi" "$("$SCANNERS" show flat)"
"$SCANNERS" remove flat
assert_eq "one less" "Made Up Scan 3000 & Co Stack Word Fine" "$(sed -n 's/^\[scanner\.\(.*\)\]$/\1/p' "$HOME/.config/omg/scanners.toml" | tr -d '"' | xargs)"

# === When something is wrong ================================================
section "Scanning: when something is wrong"
T="$W/trouble"
scanner_start trouble all 0
export SCANNER="escl://127.0.0.1:$PORT/eSCL"
# trouble <mood> <sheets> <arguments...>: what is said then, without the address in front
trouble() {
    echo "$1" > "$T/mood"
    echo "$2" > "$T/paper"
    echo 3 > "$T/busy"
    shift 2
    rm -f "$O/t.pdf" "$T/last"          # it knows nothing of the scan before
    timeout 60 "$SCAN" "$@" "$O/t.pdf" 2>&1 | sed "s|scan: $SCANNER: |scan: |; s|$O/||; /^scan: page/d"
}
assert_eq "no paper in the feeder" "scan: There is no paper in the feeder." "$(trouble "" 0 -s feeder)"
assert_eq "somebody else scans: it waits" "scan: the scanner is busy
scan: the scanner is busy
scan: the scanner is busy
t.pdf: 1 page" "$(trouble busy 0)"
assert_contains "one that has to wake up" "t.pdf: 2 pages" "$(trouble sleepy 2)"
assert_eq "paper is stuck: what was good is kept" "t.pdf: 1 page
scan: Paper is stuck in the feeder." "$(trouble jam 3)"
assert_eq "it does not work at all" "scan: The scanner has stopped. It may say why on its own display." "$(trouble stopped 0)"
assert_eq "somebody stops it there" "t.pdf: 1 page
scan: It was cancelled at the scanner." "$(trouble cancelled 3)"
assert_eq "it hangs up" "scan: The connection ended in the middle of a page." "$(trouble cut 2)"
assert_eq "nobody is there" "scan: escl://127.0.0.1:9/eSCL: 127.0.0.1 port 9: Connection refused" "$("$SCAN" -d escl://127.0.0.1:9/eSCL "$O/t.pdf" 2>&1)"
assert_eq "also when its jobs are called a little differently here and there" "t.pdf: 1 page
scan: It was cancelled at the scanner." "$(trouble "slash cancelled" 3)"
for way in late shy "slash shy" inside chunks until relative away endless; do
    assert_eq "one that is \"$way\"" "t.pdf: 2 pages" "$(trouble "$way" 2)"
done
assert_eq "one that says nothing about how it is" "t.pdf: 1 page" "$(trouble mute 0)"
assert_eq "one that never answers when there is no other page" "t.pdf: 1 page" "$(trouble hangs 0)"
assert_eq "a PDF where a picture should be" "scan: The scanner sent something that is no picture." "$(trouble pdf 0)"
assert_eq "nonsense" "scan: What answers there is no scanner." "$(trouble garbage 0)"
# A password. `answers NAME PASSWORD...` is who answers the questions, as with ssh.
answers() {
    printf '%s\n' "$@" > "$W/answers"
    printf '#!/bin/bash\necho "$1" >> "%s"\nhead -n 1 "%s"\nsed -i 1d "%s"\n' "$W/questions" "$W/answers" "$W/answers" > "$W/askpass.sh"
    chmod +x "$W/askpass.sh"
    : > "$W/questions"
    : > "$T/log"
}
who() { SSH_ASKPASS="$W/askpass.sh" SSH_ASKPASS_REQUIRE=force trouble "$@"; }
assert_eq "a password, and nobody there who knows it" "scan: others in this network could read the password, because the scanner does not encrypt it
scan: The scanner wants a password." "$(SSH_ASKPASS_REQUIRE=never setsid -w bash -c "$(declare -f trouble); $(declare -p T O SCAN SCANNER); trouble password 0" < /dev/null)"
answers ada engine
assert_eq "a password that everybody in the network can read" "scan: others in this network could read the password, because the scanner does not encrypt it
t.pdf: 2 pages" "$(who password 2)"
assert_eq "is asked for once" "Name for $SCANNER, if it wants one: |Password for $SCANNER: " "$(paste -sd '|' "$W/questions")"
for way in digest sha; do
    answers ada engine
    assert_eq "one that nobody can read ($way)" "t.pdf: 3 pages" "$(who $way 3)"
    assert_eq "is right at once, also when the scanner wants its newest word" "2 0" "$(grep -c . "$W/questions") $(grep -c "wrong password" "$T/log")"
done
answers ada engine
assert_eq "one that nobody could read is not sent so that everybody can" "scan: others in this network could read the password, because the scanner does not encrypt it
scan: The scanner does not take this password. x3 0" "$(who "digest turns" 0 | uniq -c | sed 's/^ *1 //; s/^ *\([0-9]*\) \(.*\)/\2 x\1/') $(grep -c "for all to read" "$T/log")"
answers ada motor ada engine
assert_eq "a wrong one, and then the right one" "scan: The scanner does not take this password.
t.pdf: 1 page" "$(who digest 0)"
answers ada a ada b ada c ada d
assert_eq "it is not asked for without an end" "scan: The scanner does not take this password. x4 2" "$(who digest 0 | uniq -c | sed 's/^ *\([0-9]*\) \(.*\)/\2 x\1/') $(grep -c . "$W/answers")"
answers ada engine
assert_eq "one that everybody may ask what it can do" "t.pdf: 1 page" "$(who "digest job" 0)"
assert_eq "one that wants something unknown" "scan: The scanner wants a password in a way that is not known here." "$(who strange 0)"
assert_eq "no password in an address" "no name and no password belong in the address of a scanner, it asks for them" "$("$SCAN" -d escl://ada:engine@127.0.0.1/eSCL "$O/t.pdf" 2>&1 | sed 's/.*eSCL: //')"
assert_eq "and it is written down nowhere" "" "$(grep -rl -e engine -e YWRhOmVuZ2luZQ "$HOME" "$W/tmp")"

# TLS, with a certificate that the scanner has made itself.
if command -v openssl > /dev/null && command -v python3 > /dev/null; then
    for name in old new; do
        openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 3 -subj "/CN=Made Up $name" -keyout "$W/$name.key" -out "$W/$name.pem" 2> /dev/null
    done
    # tls_start <certificate> [port]: sets TLS_PORT and TLS_PID
    tls_start() {
        local try
        for try in 1 2 3 4 5; do
            TLS_PORT=${2:-$((20000 + RANDOM % 12000))}
            python3 tests/scan/tls.py "$PORT" "$W/$1.pem" "$W/$1.key" "$TLS_PORT" > "$W/tls.out" 2>&1 &
            TLS_PID=$!
            wait_for . cat "$W/tls.out"
            [ "$(cat "$W/tls.out")" = ready ] && break
            kill "$TLS_PID" 2> /dev/null
        done
        echo "$TLS_PORT" > "$T/tls"
    }
    sum_of() { openssl x509 -in "$W/$1.pem" -noout -fingerprint -sha256 | sed 's/.*=//' | tr A-F a-f; }
    NOTED="$HOME/.config/omg/certificates.toml"
    tls_start old
    : > "$T/log"
    assert_eq "one that sends everybody to TLS" "t.pdf: 2 pages" "$(trouble tls 2)"
    assert_eq "gets nothing without it but the first question" "1 0" "$(grep -c '^[A-Z]* [^ ]*$' "$T/log") $(grep -A1 '^[A-Z]* [^ ]*$' "$T/log" | grep -c "^  2")"
    assert_eq "its certificate is written down" "[\"127.0.0.1:$TLS_PORT\"] sha256 = \"$(sum_of old)\"" "$(xargs -d '\n' < "$NOTED")"
    assert_eq "with the address" "Address:     escls://127.0.0.1:$TLS_PORT/eSCL
Certificate: $(sum_of old)" "$("$SCANNERS" show | grep -e Address -e Certificate)"
    answers ada engine
    assert_eq "a password goes the same way, and others cannot read it" "t.pdf: 1 page" "$(who "tls password" 0)"
    answers ada engine
    assert_eq "but not without TLS any more" "scan: The scanner wants the password without TLS, which it had before. It is not sent." "$(who password 0 | grep -v "others in")"
    assert_eq "really not" "0" "$(grep -c "the wrong\|  200" "$T/log")"
    kill "$TLS_PID"
    wait "$TLS_PID" 2> /dev/null
    # Another device at the same place
    tls_start new "$TLS_PORT"
    assert_eq "another certificate at the same place" "scan: The scanner shows another certificate than before." "$(trouble tls 0)"
    assert_eq "the list says it too" "has another certificate" "$("$SCANNERS" add "escls://127.0.0.1:9/eSCL" 2> /dev/null; printf '\n[scanner.Changed]\nuri = "%s"\n' "$SCANNER" >> "$HOME/.config/omg/scanners.toml"; "$SCANNERS" 2> /dev/null | sed -n 's/.*Changed *\(has another certificate\).*/\1/p')"
    assert_eq "until somebody says that it is right" "$SCANNER is the one with the certificate $(sum_of new)" "$("$SCANNERS" trust "$SCANNER" 2>&1)"
    assert_eq "then it scans" "t.pdf: 1 page" "$(trouble tls 0)"
    kill "$TLS_PID"
    wait "$TLS_PID" 2> /dev/null
    before="$(cat "$NOTED")"
    assert_contains "nobody is there who could show one" "Connection refused" "$("$SCANNERS" trust "$SCANNER" 2>&1)"
    assert_eq "then nothing is forgotten" "$before" "$(cat "$NOTED")"
    "$SCANNERS" remove Changed
else
    echo "  - TLS is not tested: that needs openssl and python3"
fi
echo single > "$T/mood"
rm -f "$O/t.pdf"
: > "$T/log"
"$SCAN" -s glass "$O/t.pdf" > "$W/stopped.txt" 2>&1 &
pid=$!
wait_for slowly cat "$T/log"
kill -INT "$pid"
began=$(date +%s%N)
wait "$pid"
assert_eq "Ctrl+C in the middle of a page: it lets go, so that the scanner hears that it is to stop" "at once" \
    "$([ $(($(date +%s%N) - began)) -lt 4000000000 ] && echo at once || echo too late)"
echo late > "$T/mood"
echo 5 > "$T/paper"
: > "$T/log"
rm -f "$O/t.pdf"
"$SCAN" "$O/t.pdf" > "$W/stopped.txt" 2>&1 &
pid=$!
wait_for "NextDocument" cat "$T/log"
kill -INT "$pid"
wait "$pid"
assert_eq "Ctrl+C in the middle" "1 scan: $SCANNER: stopped" "$? $(tail -n 1 "$W/stopped.txt")"
assert_contains "ends the job at the scanner too" "DELETE /eSCL/ScanJobs/" "$(cat "$T/log")"
echo > "$T/mood"
unset SCANNER
assert_eq "nothing is left behind" "" "$(ls "$W/tmp"; ls "$O" | grep part)"

# === Finding them ===========================================================
section "Scanning: finding them"
{
    echo "Attic|_uscan._tcp|127.0.0.1|$(sed 's/.*:\([0-9]*\).*/\1/' <<< "$ALL")|rs=eSCL|ty=Made Up|note=2nd floor"
    echo "Attic|_uscans._tcp|127.0.0.1|443|rs=eSCL|ty=Made Up|note=2nd floor"
    echo "Below|_uscan._tcp|127.0.0.1|$(sed 's/.*:\([0-9]*\).*/\1/' <<< "$STACK")|rs=/eSCL/|ty=Made Up"
    echo "Roof: left|_uscan._tcp|127.0.0.1|$(sed 's/.*:\([0-9]*\).*/\1/' <<< "$STACK")|rs=/eSCL/|ty=Made Up"
    echo "Safe|_uscans._tcp|safe.local|443|rs=eSCL"
} > "$W/there.txt"
"$W/bin/names" "$W/there.txt" > "$W/names.out" 2>&1 < /dev/null &
NAMES_PID=$!
wait_for port cat "$W/names.out"
export OMG_NAMES_PORT="$(sed -n 's/^port //p' "$W/names.out")"
mv "$HOME/.config/omg/scanners.toml" "$W/scanners.toml"
assert_eq "those on the network, each once" "  Attic       on this network  2nd floor
  Below       on this network
  Roof: left  on this network
  Safe        on this network" "$("$SCANNERS" 2>&1)"
echo 1 > "$W/stack/paper"
assert_eq "one of them is used by the beginning of its name" "$O/below.pdf: 1 page" "$("$SCAN" -d bel "$O/below.pdf" 2> /dev/null)"
assert_eq "and becomes the usual one" "Attic $ALL" "$("$SCANNERS" default attic; "$SCANNERS" default) $(sed -n 's/^uri = "\(.*\)"$/\1/p' "$HOME/.config/omg/scanners.toml")"
assert_eq "a name that looks like an address" "Roof: left: $STACK" "$("$SCANNERS" add "Roof: left" 2>&1)"
kill "$NAMES_PID"
export OMG_NAMES_PORT=9

# === Copies =================================================================
section "Scanning: copies"
export OMG_PRINT_STATE="$W/queue"
printer_start() {
    local try
    mkdir -p "$W/$1"
    for try in 1 2 3 4 5; do
        PRINTER_PORT=$((20000 + RANDOM % 12000))
        "$W/bin/printer" "$PRINTER_PORT" "$W/$1" "$2" > "$W/$1.out" 2>&1 < /dev/null &
        wait_for ready cat "$W/$1/log" && return 0
    done
}
PRINTERS="$W/bin/printers"
mv "$W/bin/omg-print" "$W/bin/away"
assert_eq "without the program that prints" "scan: there is no omg-print on this machine, which prints" "$(PATH=/none "$SCAN" -d "$ALL" -c 2>&1)"
mv "$W/bin/away" "$W/bin/omg-print"
assert_contains "there is no printer, which it says before paper moves" "scan: it cannot be printed: no printer is chosen" "$("$SCAN" -d "$ALL" -c 2>&1)"
printer_start copies office
"$PRINTERS" add "ipp://127.0.0.1:$PRINTER_PORT/ipp/print" Office > /dev/null
echo 0 > "$W/all/paper"
assert_eq "what lies on the glass, twice" "request id is Office-1 (1 file(s))" "$(cd "$O" && "$SCAN" -d "$ALL" -c -n 2 -r 100 2> /dev/null)"
wait_for "it has all of document 1" cat "$W/copies/log"
assert_contains "the printer gets it" "copies=2" "$(cat "$W/copies/log")"
echo 2 > "$W/all/paper"
assert_eq "from both sides to both sides, and into a file too" "request id is Office-2 (1 file(s))
$O/copied.pdf: 4 pages" "$("$SCAN" -d "$ALL" -c -s both -g -r 100 -P office "$O/copied.pdf" 2> /dev/null)"
wait_for "it has all of document 2" cat "$W/copies/log"
assert_contains "on both sides" "sides=two-sided-long-edge" "$(cat "$W/copies/log")"
printer_start plain photo
"$PRINTERS" add "ipp://127.0.0.1:$PRINTER_PORT/ipp/print" Photos > /dev/null
echo 1 > "$W/all/paper"
assert_eq "a printer that cannot do that" "scan: Photos prints on one side only" "$("$SCAN" -d "$ALL" -q -c -s both -r 100 -P photos 2>&1)"
assert_eq "without copies there is nothing to count" "scan: -P and -n are for copies, with -c" "$("$SCAN" -d "$ALL" -n 2 "$O/none.pdf" 2>&1 | head -n 1)"
assert_eq "nothing is saved that nobody wanted, and nothing is left" "" "$(ls "$W/tmp"; ls "$O" | grep -e Copy -e none)"
unset OMG_PRINT_STATE

# On USB, behind the service that looks after printers there: one that prints and scans, and
# one that only scans.
U="$W/usb"
mkdir -p "$U/sys" "$OMG_PRINT_USB" "$W/office"
mkfifo "$U/news"
for try in 1 2 3 4 5; do
    PRINTER_PORT=$((20000 + RANDOM % 12000))
    "$W/bin/printer" "$PRINTER_PORT" "$W/office" office > "$W/office.out" 2>&1 < /dev/null &
    wait_for ready cat "$W/office/log" && break
done
scanner_start usb all 0; USB_PORT=$PORT
printf '#!/bin/bash\necho\nexec cat "%s"\n' "$U/news" > "$U/news.sh"
printf '#!/bin/bash\ncase "$1" in */005) at=%s ;; *) at=%s ;; esac\nexec "%s" "printer:twin:$at" "$1"\n' "port=$PRINTER_PORT:scans=$USB_PORT" "port=$USB_PORT" "$W/bin/stand_in" > "$U/talk.sh"
chmod +x "$U"/*.sh
"$W/bin/usb_printers" --dir "$OMG_PRINT_USB" --talk "$U/talk.sh" --news "$U/news.sh" --sys "$U/sys" --dev /none 2> "$U/said.txt" &
USB_PID=$!
exec 7> "$U/news"
"$W/bin/usb_test" plug "$U/sys" 1-2 5 twin; echo >&7
wait_for made-up-1000 ls "$OMG_PRINT_USB"
"$W/bin/usb_test" plug "$U/sys" 1-3 6 twin; echo >&7
wait_for made-up-1000-2 ls "$OMG_PRINT_USB"
rm "$HOME/.config/omg/scanners.toml"
assert_eq "two on USB, of which one is a printer too" "  Made Up 1000  on USB
  Office Laser  on USB           2nd floor" "$("$SCANNERS" 2>&1)"
assert_eq "a page over the cable" "$O/usb.pdf: 1 page" "$("$SCAN" -d escl+usb://made-up-1000/eSCL "$O/usb.pdf" 2> /dev/null)"
"$SCANNERS" add "$ALL" "Office Laser" > /dev/null
assert_contains "one on USB that is called like another one" "Office Laser (USB)" "$("$SCANNERS" 2>&1)"
"$W/bin/usb_test" pull "$U/sys" 1-2; echo >&7
"$W/bin/usb_test" pull "$U/sys" 1-3; echo >&7
kill "$USB_PID"
wait "$USB_PID"
exec 7>&-

# === The window =============================================================
# With a scanner and a home of its own.
section "Scanning: the window"
scanner_start desk all 0
mkdir -p "$W/desk-home"
own_home() { env -u OMG_SCALE -u OMG_THEME HOME="$W/desk-home" OMG_FONTS=tools/draw/fonts "$@"; }
while IFS= read -r line; do
    case "$line" in
        *FAILED*|*Error*|*Traceback*|*"exit code "[1-9]*) fail "the window: ${line%%: FAILED*}" "$line" ;;
        *) pass "the window: $line" ;;
    esac
done < <(own_home "$W/bin/dialog_test" "$W/parts" "$PORT" "$W/desk" 2>&1; echo "it got to the end, exit code $?")
show_window() {
    local pid
    own_home "$W/bin/omg-scan" > "$W/window.out" 2>&1 < /dev/null &
    pid=$!
    sleep 2
    assert_eq "the program opens its window and goes on" "running" "$(kill -0 $pid 2> /dev/null && echo running; cat "$W/window.out")"
    stop_program $pid
}
with_display show_window
assert_eq "the window leaves nothing behind" "" "$(ls "$W/tmp")"

# === Others =================================================================
section "Scanning: with the programs of others"
if command -v pdfimages > /dev/null && command -v pdftoppm > /dev/null; then
    assert_eq "poppler finds the pictures, as fine as they were scanned" "826 1169 gray 1 8 jpeg 100;826 1169 gray 1 8 jpeg 100;826 1169 gray 1 8 jpeg 100;826 1169 gray 1 8 jpeg 100" \
        "$(pdfimages -list "$O/both.pdf" 2>&1 | awk 'NR > 2 { print $4, $5, $6, $7, $8, $9, $13 }' | paste -sd ';')"
    pdfimages -j -f 1 -l 1 "$W/parts/three.pdf" "$W/first"
    assert_eq "a picture is in the PDF as the scanner sent it" "same" "$(cmp "$W/first-000.jpg" "$W/parts/page.jpg" && echo same)"
    # Where the first black dot of a page is.
    black() {
        pdftoppm -gray -r 8 -f "$2" -l "$2" "$1" | od -An -v -tu1 -w1 | awk '
            n < 4 { if ($1 == 10 || $1 == 32) { if (word != "") { n++; if (n == 2) wide = word; if (n == 3) high = word; word = "" } } else word = word sprintf("%c", $1); next }
            $1 < 10 { print (at % wide < wide / 2 ? "left" : "right"), (at < wide * high / 2 ? "above" : "below"); exit }
            { at++ }'
    }
    assert_eq "pages are turned as they should be" "left above, right above, right below" "$(black "$W/parts/three.pdf" 1), $(black "$W/parts/three.pdf" 2), $(black "$W/parts/three.pdf" 3)"
else
    echo "  - poppler is not installed"
fi
# This one is not about tools/scan, but about the made-up scanner: is it like real ones?
if command -v scanimage > /dev/null && ls /usr/lib/*/sane/libsane-airscan.so* > /dev/null 2>&1; then
    mkdir -p "$W/sane"
    echo airscan > "$W/sane/dll.conf"
    printf '[devices]\n"Made Up" = http://%s, eSCL\n[options]\ndiscovery = disable\nws-discovery = off\n' "${ALL#escl://}" > "$W/sane/airscan.conf"
    export SANE_CONFIG_DIR="$W/sane"
    sane() { timeout 60 scanimage -d "airscan:e0:Made Up" "$@" 2>&1; }
    sane --source Flatbed --mode Color --resolution 100 --format=pnm > "$W/sane.ppm"
    assert_eq "SANE scans from the glass of the made-up one" "P6 850 1169" "$(head -n 3 "$W/sane.ppm" | grep -a -v "^#" | head -n 2 | xargs)"
    echo 2 > "$W/all/paper"
    (cd "$W/sane" && sane --source "ADF Duplex" --mode Gray --resolution 100 --format=pnm --batch=p%d.pgm > /dev/null)
    assert_eq "and both sides of what is in its feeder" "p1.pgm p2.pgm p3.pgm p4.pgm" "$(cd "$W/sane" && ls *.pgm | xargs)"
else
    echo "  - SANE with its driver for eSCL is not installed"
fi

assert_eq "whoever speaks with a scanner says nothing wrong" "" "$(cat "$W"/*/log | grep "WRONG\|broken")"

for pid in $(jobs -rp); do kill "$pid" 2> /dev/null; done
wait 2> /dev/null
