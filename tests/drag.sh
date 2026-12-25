#!/bin/bash
# Dragging from one program to another: the file manager, the text editor
# and the terminal, on the window server of the OMG desktop, with a user
# made of text (tools/desktop/server/script.omg says which steps there
# are). It has no screen, so this runs anywhere on Linux.
#
#   files     a file into the editor and into the terminal, a word from
#             one into the other
#   between   two file managers: moving, copying, Escape, and programs
#             that are killed while something is dragged from them or to
#             them
#
# What each program does with a load is tested without other programs in
# tests/ui, tests/files, tests/edit and tests/term, and what the server
# lets through in tests/desktop/protocol.omg.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

DG="$TMPDIR_TEST/drag"

# dg_build <name> <source>
dg_build() {
    "$OMG_NATIVE" --build "$2" "$DG/$1" > "$DG/$1.log" 2>&1
    if [ -x "$DG/$1" ]; then
        pass "$1 builds"
    else
        fail "$1 builds" "$(cat "$DG/$1.log")"
    fi
}

# dg_run <script> <file> ...: run it, with a home of its own that has
# these files besides two others. What the script has
# printed goes to <script>.out, and what is left in the home then.
dg_run() {
    local t="$DG/$1"
    mkdir -p "$t/home/docs"
    printf 'one two three\n' > "$t/home/a.txt"
    local name
    for name in "${@:2}"; do printf 'this is %s' "$name" > "$t/home/$name"; done
    printf 'deep' > "$t/home/docs/d.txt"
    sed -e "s|START|$DG/start|" -e "s|STOP|$DG/stop|" -e "s|FILES|$DG/omg-files|" -e "s|EDIT\$|$DG/omg-edit|" \
        -e "s|TERM\$|$DG/omg-term|" -e "s|HOME|$t/home|g" "tests/drag/$1.script" > "$t/script"
    env -u XDG_DATA_HOME -u OMG_WINDOW HOME="$t/home" SHELL="$DG/sh" OMG_EDIT_STATE="$t/state" XDG_RUNTIME_DIR="$t" \
        "$DG/server" --size 1700x900 --script "$t/script" > "$t/all" 2>&1
    {
        grep -v '^DISPLAY=' "$t/all" | sed "s|$t/||g"
        (cd "$t/home" && find . -name '.?*' -prune -o -type f -print | LC_ALL=C sort)
    } > "$t/out"
}

section "Dragging between programs (tools/ui, tools/desktop)"

if [ "$(uname -s)" != Linux ] || [ "$(uname -m)" != x86_64 ]; then
    echo "  (skipped: the window server runs on Linux only)"
else
    mkdir -p "$DG"
    # nobody's own settings, and the letters are the same everywhere
    export XDG_CONFIG_HOME=/nowhere OMG_FONTS="$REPO_ROOT/tools/draw/fonts" TZ=UTC
    # a shell that writes down each letter that is typed, and programs that
    # can be found again to end them
    printf '#!/bin/sh\nstty -icanon\nexec cat >> "$HOME/typed"\n' > "$DG/sh"
    printf '#!/bin/sh\nn=$1\nshift\necho $$ > "$HOME/../$n.pid"\nexec "$@"\n' > "$DG/start"
    printf '#!/bin/sh\nkill -9 "$(cat "$HOME/../$1.pid")"\n' > "$DG/stop"
    chmod +x "$DG/sh" "$DG/start" "$DG/stop"

    dg_build server tools/desktop/server/server.omg
    dg_build omg-files tools/apps/files/files.omg
    dg_build omg-edit tools/apps/edit/edit.omg
    dg_build omg-term tools/apps/term/term.omg

    dg_run files "b c.txt" &
    dg_run between b.txt c.txt &
    wait
    assert_eq "files into the editor and the terminal, and a word from one to the other" \
        "$(cat tests/drag/files.expected)" "$(cat "$DG/files/out")"
    assert_eq "between two file managers, also when one of them is killed" \
        "$(cat tests/drag/between.expected)" "$(cat "$DG/between/out")"
fi
