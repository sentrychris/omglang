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
#   protocol  a program that speaks the protocol itself: who is let in,
#             what is refused, what a shell can see and do, and thousands
#             of random requests that must not hurt anybody else.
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
    sed -e "s|ECHO|$DT/echo|" -e "s|LOGS|$DT|" -e "s|PROTOCOL|$DT/protocol.sh|" -e "s|INNER|$DT/inner.sh|" \
        "tests/desktop/$1.script" > "$DT/$1.script"
    "${@:2}" --script "$DT/$1.script" 2>&1 | grep -v '^DISPLAY=' > "$DT/$1.out"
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

section "Desktop: the window server (tools/desktop/server)"

if [ "$(uname -s)" != Linux ] || [ "$(uname -m)" != x86_64 ]; then
    echo "  (skipped: the window server runs on Linux only)"
else
    mkdir -p "$DT"
    # Its secrets go there, and the letters are the same everywhere.
    export XDG_RUNTIME_DIR="$DT" OMG_FONTS="$REPO_ROOT/tools/draw/fonts"

    assert_eq "omg --check finds nothing wrong" "" \
        "$("$OMG_NATIVE" --check tools/desktop/server/server.omg 2>&1; "$OMG_NATIVE" --check tests/desktop/protocol.omg 2>&1)"
    dt_build server tools/desktop/server/server.omg
    dt_build echo tests/desktop/echo.omg
    dt_build protocol tests/desktop/protocol.omg

    dt_run user "$DT/server"
    assert_eq "a user with two windows: what the server says" \
        "$(cat tests/desktop/user.expected)" "$(cat "$DT/user.out")"
    assert_eq "what the first program was told" "$(cat tests/desktop/one.expected)" "$(dt_told "$DT/one")"
    assert_eq "what the second program was told" "$(cat tests/desktop/two.expected)" "$(dt_told "$DT/two")"

    printf '#!/bin/sh\nexec "%s" > "%s" 2>&1\n' "$DT/protocol" "$DT/protocol.said" > "$DT/protocol.sh"
    chmod +x "$DT/protocol.sh"
    dt_run protocol "$DT/server"
    assert_eq "the protocol: what a program gets for an answer" \
        "$(cat tests/desktop/protocol.expected)" "$(cat "$DT/protocol.said")"
    assert_eq "the protocol: what the server says" \
        "$(sort tests/desktop/protocol-server.expected)" "$(sort "$DT/protocol.out")"

    printf '#!/bin/sh\nexec "%s" --window --size 640x400 --run "%s" inner 200 100 208040 "%s"\n' \
        "$DT/server" "$DT/echo" "$DT/inner" > "$DT/inner.sh"
    chmod +x "$DT/inner.sh"
    dt_run nested "$DT/server"
    assert_eq "a desktop in a window of the desktop" \
        "OMG desktop: 640x400 at 192,141 front" "$(cat "$DT/nested.out")"
    assert_eq "keys, clicks and the clipboard go through both" \
        "$(cat tests/desktop/inner.expected)" "$(dt_told "$DT/inner")"

    # The interpreter runs it too, only slower.
    rm -f "$DT/one" "$DT/two"
    dt_run user "$OMG_NATIVE" tools/desktop/server/server.omg
    assert_eq "the same user, with the server interpreted" \
        "$(cat tests/desktop/user.expected)" "$(cat "$DT/user.out")"
    assert_eq "secrets are for this user only, and gone afterwards" "700 " \
        "$(stat -c %a "$DT/omg-desktop") $(ls "$DT/omg-desktop")"
fi
