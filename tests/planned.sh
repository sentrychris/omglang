#!/bin/bash
# The window for planned tasks, tools/apps/planned.
#
# tests/planned/planned_test.omg does the testing, without a window on a screen: how a
# crontab and the log are read and written, and then the program with the mouse and the keys
# of a user, together with a service of our own whose clock is moved. At the end somebody
# presses anything. For a longer hunt:
#
#   OMG_FONTS=tools/draw/fonts ./planned_test DIR CROND --random SEED STEPS
#
# Linux only, as the service is.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

PL="$TMPDIR_TEST/planned"

section "Planned tasks (tools/apps/planned)"

assert_eq "omg --check finds nothing wrong" "" "$("$OMG_NATIVE" --check tools/apps/planned/planned.omg 2>&1)"
assert_eq "nor in notify-send" "" "$("$OMG_NATIVE" --check tools/desktop/notify-send.omg 2>&1)"

if [ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ]; then
    echo "  - the rest is skipped (Linux only)"
    end_suite
fi

mkdir -p "$PL/files"
pl_build() {
    "$OMG_NATIVE" --build "$2" "$PL/$1" > "$PL/$1.log" 2>&1 || cat "$PL/$1.log"
}
assert_eq "all programs build" "" "$(
    pl_build crond tools/cron/crond.omg &
    pl_build notify-send tools/desktop/notify-send.omg &
    pl_build omg-planned tools/apps/planned/planned.omg &
    pl_build planned_test tests/planned/planned_test.omg
    wait)"

# Only the fonts that come with OMG, and nobody's own scale or theme.
pl() { env -u OMG_SCALE -u OMG_THEME -u TZ OMG_FONTS=tools/draw/fonts "$@" 2>&1; }

out=$(pl "$PL/planned_test" "$PL/files" "$PL/crond")
summary=$(printf '%s\n' "$out" | sed -n 's/^PASS \[planned\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$summary" ]; then
    pass "the table, the log, the window with a service, and a random user: $summary checks"
else
    fail "the table, the log, the window with a service, and a random user" "$(printf '%s\n' "$out" | tail -n 25)"
fi

# Without DISPLAY a message goes to every desktop that listens. This one says yes to all.
mkdir -p "$PL/home/.omg-desktop"
cat > "$PL/desk.omg" <<'EOF'
;;;omg
alloc l := tcp_listen("unix:" + args[1], 0)
alloc h := tcp_accept(l)
emit bytes_to_string(tcp_read(h, 4096))
tcp_write(h, "{\"ok\": true, \"id\": 1}\n")
EOF
note() { env -u DISPLAY -u XDG_RUNTIME_DIR HOME="$PL/home" timeout 20 "$PL/notify-send" "$@" 2>&1; }
assert_eq "without a desktop there is no message" "notify-send: no desktop is listening" "$(note Tea)"
note --wait --stay -- "-5 degrees" > "$PL/wait.txt" &
sleep 0.5
timeout 20 "$OMG_NATIVE" "$PL/desk.omg" "$PL/home/.omg-desktop/notify-7" > "$PL/desk.txt" 2>&1
wait $!
assert_eq "unless it waits for one" '{"title":"-5 degrees","text":"","for_ms":0}' "$(head -1 "$PL/desk.txt")"
assert_eq "and then it says nothing more" "" "$(cat "$PL/wait.txt")"

# The program itself: does it open its window, and stay?
pl_window() {
    local pid
    HOME="$PL/home" OMG_CRON="$PL/none" OMG_FONTS=tools/draw/fonts "$PL/omg-planned" > "$PL/out.txt" 2>&1 &
    pid=$!
    sleep 2.5
    assert_eq "omg-planned opens a window and goes on" "running" "$(kill -0 $pid 2>/dev/null && echo running; cat "$PL/out.txt")"
    kill $pid 2>/dev/null
    wait $pid 2>/dev/null
}
with_display pl_window
