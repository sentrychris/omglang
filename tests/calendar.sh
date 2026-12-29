#!/bin/bash
# Calendars and address books (tools/calendar).
#
#   1. The formats iCalendar and vCard, repetitions and time zones, and events that are changed
#      at random (tests/calendar/calendar_test.omg).
#   2. What is on the disk, invitations and addresses (tests/calendar/invite_test.omg).
#   3. Two computers and a server, as a server should be and with less in it
#      (tests/calendar/sync_test.omg, server.py).
#   4. Servers that break or do not mean well (tests/calendar/moods.omg).
#
#   5. The program in the background and the command, omg-agenda (tests/calendar/service_test.omg).
#   6. The windows, tools/apps/calendar and tools/apps/contacts, with the mouse and the keys of a
#      user, one who does anything, and one who adds an account (tests/calendar/window_test.omg,
#      contacts_test.omg). For a longer hunt:
#      HOME=/tmp/empty OMG_FONTS=tools/draw/fonts ./window_test FOLDER --random SEED STEPS
#
# Nothing here has ever been near the account of a person. Beside this it was compared by hand
# with other programs and tried with three other servers (tools/calendar/README.md).
#
# Linux only, like OMG OS programs. The server needs Python and openssl.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "Calendars and address books (tools/calendar)"

if ! omg_linux; then
    echo "  - skipped (Linux only)"
    end_suite
fi

W="$TMPDIR_TEST/calendar"
mkdir -p "$W/bin" "$W/home"
export HOME="$W/home" TZ=Europe/Berlin LANG=C.UTF-8
# nobody is asked but the servers of this test
unset http_proxy https_proxy HTTPS_PROXY all_proxy ALL_PROXY
unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_RUNTIME_DIR OMG_AGENDA OMG_CALENDARS OMG_CALENDAR_ACCOUNTS OMG_KEYS DISPLAY LC_ALL

PARTS=(calendar_test invite_test sync_test trouble_test moods service_test window_test contacts_test)
"$OMG_NATIVE" --build tools/calendar/agenda.omg "$W/bin/omg-agenda" > "$W/bin/agenda.build" 2>&1 &
JOBS="$!"
for each in calendar contacts; do
    "$OMG_NATIVE" --check "tools/apps/$each/$each.omg" > "$W/bin/$each.check" 2>&1 &
    JOBS="$JOBS $!"
done
"$OMG_NATIVE" --build tools/apps/contacts/contacts.omg "$W/bin/omg-contacts" > "$W/bin/contacts.build" 2>&1 &
JOBS="$JOBS $!"
"$OMG_NATIVE" --build tools/apps/calendar/calendar.omg "$W/bin/omg-calendar" > "$W/bin/calendar.build" 2>&1 &
JOBS="$JOBS $!"
"$OMG_NATIVE" --build tools/desktop/server/server.omg "$W/bin/omg-desktop" > "$W/bin/desktop.build" 2>&1 &
JOBS="$JOBS $!"
for part in "${PARTS[@]}"; do
    ("$OMG_NATIVE" --check "tests/calendar/$part.omg" > "$W/bin/$part.check" 2>&1
    "$OMG_NATIVE" --build "tests/calendar/$part.omg" "$W/bin/$part" > "$W/bin/$part.build" 2>&1) &
    JOBS="$JOBS $!"
done
wait $JOBS
for each in calendar contacts; do
    assert_eq "omg --check finds nothing wrong with the window of the $each" "" "$(cat "$W/bin/$each.check")"
done
for part in "${PARTS[@]}"; do
    assert_eq "omg --check finds nothing wrong with $part" "" "$(cat "$W/bin/$part.check")"
    assert_contains "$part builds" "built" "$(cat "$W/bin/$part.build")"
done

# cal_said <what> <file>: did all checks of a program pass?
cal_said() {
    local summary
    summary=$(sed -n 's/^PASS \[[a-z]*\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p' "$2")
    if [ -n "$summary" ]; then pass "$1: $summary checks"; else fail "$1" "$(tail -n 20 "$2")"; fi
}

# cal_with <name> <words for the server> <command>...: runs it with a server of its own.
# FOLDER, PORT and PASSWORD in it are filled in. What it says goes to $W/<name>.out.
cal_with() {
    local d="$W/$1" out="$W/$1.out" words="$2" i args=() a
    shift 2
    mkdir -p "$d/home"
    mkfifo "$d/end"
    python3 -I tests/calendar/server.py "$d" $words < "$d/end" > "$d/server" 2>&1 &
    local server=$!
    exec 7> "$d/end"
    for i in $(seq 200); do [ -f "$d/port" ] && break; sleep 0.1; done
    for a in "$@"; do
        a="${a//FOLDER/$d}"
        a="${a//PORT/$(cat "$d/port")}"
        args+=("${a//PASSWORD/$(cat "$d/pw")}")
    done
    HOME="$d/home" timeout 120 "${args[@]}" > "$out" 2>&1
    exec 7>&-
    wait $server
}

"$W/bin/calendar_test" > "$W/formats.out" 2>&1 &
JOBS="$!"
# the command
(export HOME="$W/command" OMG_AGENDA="$W/command/door" TZ=UTC
mkdir -p "$HOME"
for words in "2027-03-05" "add Tea 2027-03-05 16:00 17:30" "add Holiday 2027-03-05" "2027-03-05 2" "add x 2027-02-29" "add x 2027-03-05 25:00" "import tests/calendar/some.ics tests/lib.sh" "2027-03-08" "tasks" "task Milk" "task Taxes 2099-03-09" "task Bo 2099-03-09 16:00" "task" "tasks" "2099-03-09" "done a" "done milk" "done milk" "find taxes" "calendars" "export nothing" "sync"; do
    echo "> $words"
    "$W/bin/omg-agenda" $words 2>&1 | sed '/^usage/,$d'
done
"$W/bin/omg-agenda" export calendar | tr -d '\r' | grep -c "^BEGIN:VEVENT") > "$W/command.out" 2>&1 &
JOBS="$JOBS $!"
"$W/bin/invite_test" > "$W/invite.out" 2>&1 &
JOBS="$JOBS $!"
# only the fonts that come with OMG, and nobody's own scale or theme
export OMG_FONTS="$REPO_ROOT/tools/draw/fonts"
unset OMG_SCALE OMG_THEME OMG_LANGUAGE
# The programs themselves, on a screen that nobody sees: they take what they are given, and one
# that is started again hands it to the one that is open.
mkdir -p "$W/programs/home" "$W/programs/run"
printf '#!/bin/sh\n{ echo "$@"; cat; } > "$OMG_OUTLINE-printed"\n' > "$W/bin/omg-print"
chmod +x "$W/bin/omg-print"
sed "s|TEST|$W/programs|g; s|BIN|$W/bin|g; s|HERE|$REPO_ROOT|g" tests/calendar/programs.script > "$W/programs/script"
HOME="$W/programs/home" XDG_RUNTIME_DIR="$W/programs/run" OMG_AGENDA="$W/programs/run/agenda" OMG_OUTLINE="$W/programs/said" \
    "$W/bin/omg-desktop" --script "$W/programs/script" 2>&1 | grep -v "^DISPLAY=" > "$W/programs/out" &
JOBS="$JOBS $!"
for words in "window" "window --random 31 1500" "window --random 32 1500" "contacts" "contacts --random 33 1500" "contacts --pictures $W/bin/omg-contacts"; do
    set -- $words
    d="$W/$1${3:+-${3##*/}}"
    mkdir -p "$d/files" "$d/home"
    HOME="$d/home" "$W/bin/$1_test" "$d/files" "${@:2}" > "$d/out" 2>&1 &
    JOBS="$JOBS $!"
done
if command -v python3 > /dev/null && command -v openssl > /dev/null; then
    # what a server can do, and what it cannot
    KINDS=("" "--without sync" "--without etag" "--without mark,digest" "--without sync,multiget,mark" "--mood pieces" "--mood old" "--mood stale" "--without etag,sync,mark,multiget,digest")
    for i in "${!KINDS[@]}"; do
        (cal_with "usual$i" "${KINDS[$i]}" "$W/bin/sync_test" FOLDER/w http://localhost:PORT/ ada PASSWORD
        cal_with "random$i" "${KINDS[$i]}" "$W/bin/sync_test" FOLDER/w http://localhost:PORT/ ada PASSWORD --random "$((i + 1))" 100) &
        JOBS="$JOBS $!"
    done
    MOODS=(garbage entities deep huge cut silent circle away wrong page names busy full)
    for mood in "${MOODS[@]}"; do
        cal_with "$mood" "--mood $mood" "$W/bin/moods" "$mood" FOLDER PORT &
        JOBS="$JOBS $!"
    done
    # with a proxy that does not exist: a server on this computer is asked without it
    OMG_AGENDA="$W/trouble/door" http_proxy=http://127.0.0.1:1 cal_with trouble "" "$W/bin/trouble_test" FOLDER PORT &
    JOBS="$JOBS $!"
    cal_with good "" "$W/bin/moods" "" FOLDER PORT &
    JOBS="$JOBS $!"
    cal_with secure "--tls" "$W/bin/moods" "" FOLDER PORT &
    JOBS="$JOBS $!"
    OMG_AGENDA="$W/service/door" cal_with service "" "$W/bin/service_test" "$W/bin/omg-agenda" FOLDER PORT &
    JOBS="$JOBS $!"
    OMG_AGENDA="$W/account/door" cal_with account "" "$W/bin/window_test" FOLDER --server "$W/bin/omg-agenda" PORT PASSWORD &
    JOBS="$JOBS $!"
    cal_with open "--tls --mood open" "$W/bin/moods" open FOLDER PORT &
    JOBS="$JOBS $!"
fi
wait $JOBS
# the windows have started it, and it stays as long as somebody is logged in
pkill -f -x -- "$W/bin/omg-agenda --serve"

cal_said "iCalendar, vCard, repetitions, time zones, and events changed at random" "$W/formats.out"
cal_said "on the disk, addresses, invitations, times in words" "$W/invite.out"
assert_eq "the command omg-agenda" "$(cat tests/calendar/command.txt)" "$(cat "$W/command.out")"
assert_eq "a day that is none" "omg-calendar: 2027-02-30 is not a date such as 2027-03-05" "$("$W/bin/omg-calendar" --day 2027-02-30 2>&1)"
assert_eq "the calendar and the contacts start, and take what they are given" "calendar contacts" "$(xargs < "$W/programs/out")"
assert_eq "what is printed is a whole PDF file" "%PDF-1.7 %%EOF" "$(sed -n '2p;$p' "$W/programs/said-printed" | xargs)"
cal_said "the calendar with the mouse and the keys" "$W/window/out"
for n in 31 32; do cal_said "  and somebody who does anything" "$W/window-$n/out"; done
cal_said "the contacts with the mouse and the keys" "$W/contacts/out"
cal_said "  and somebody who does anything" "$W/contacts-33/out"
cal_said "  and pictures" "$W/contacts-omg-contacts/out"
if [ -z "${KINDS+x}" ]; then
    echo "  - the rest is skipped (it needs python3 and openssl)"
    end_suite
fi
for i in "${!KINDS[@]}"; do
    cal_said "two computers and a server${KINDS[$i]:+ (${KINDS[$i]#--})}" "$W/usual$i.out"
    cal_said "  the same at random" "$W/random$i.out"
done
for mood in "${MOODS[@]}" open; do cal_said "a server that breaks or does not mean well ($mood)" "$W/$mood.out"; done
cal_said "a server where one thing goes wrong, and what somebody does at the same moment" "$W/trouble.out"
cal_said "reminders, and servers in the background" "$W/service.out"
cal_said "an account that is added in the window" "$W/account.out"
cal_said "an account on a server" "$W/good.out"
cal_said "the same with TLS, and a certificate that nobody vouches for" "$W/secure.out"

end_suite
