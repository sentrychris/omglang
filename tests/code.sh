#!/bin/bash
# The code editor, tools/code.
#
# Every tests/code/*_test.omg is a program that tests one part of it, without a window: with the keys and the mouse of a user, and with the
# real language servers, debuggers and git where it needs them (tests/code/README.md). They run side by side.
#
#   tests/code.sh [part ...]       only these, as in: tests/code.sh text workbench

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain
cd "$REPO_ROOT"

CO_W="$TMPDIR_TEST/code"
mkdir -p "$CO_W/bin"
CO_PARTS=("$@")
if [ ${#CO_PARTS[@]} = 0 ]; then
    for f in tests/code/*_test.omg; do f=${f##*/}; CO_PARTS+=("${f%_test.omg}"); done
fi

# co_build <what it is called> <source> [--raw]
co_build() {
    local name="$1" from="$2"
    shift 2
    "$OMG_NATIVE" --build "$@" "$from" "$CO_W/bin/$name" > "$CO_W/$name.log" 2>&1 || echo failed > "$CO_W/$name.failed"
}
# co_part <part>: in a folder and a home of its own. Only the fonts that come with OMG, and nobody's own scale, theme, language or settings.
co_part() {
    local part="$1" home="$CO_W/$1-home"
    co_build "$part-test" "tests/code/${part}_test.omg"
    [ -e "$CO_W/$part-test.failed" ] && return
    mkdir -p "$home"
    # where Windows keeps settings and what programs remember
    [ -z "$OMG_WINDOWS" ] || export APPDATA="$home/roaming" LOCALAPPDATA="$home/local" USERPROFILE="$home"
    env -u OMG_SCALE -u OMG_THEME -u OMG_LANGUAGE -u LC_ALL -u XDG_CONFIG_HOME -u XDG_STATE_HOME -u XDG_DATA_HOME \
        LANG=C PATH="$CO_W/bin:$PATH" HOME="$home" OMG_FONTS="$REPO_ROOT/tools/draw/fonts" OMG_CODE_STRICT=1 OMG_CODE_PROGRAM="$CO_W/bin/omg-code${OMG_WINDOWS:+.exe}" CODE_TEST_DIR="$CO_W/$part-files" OMG="$OMG_NATIVE" \
        "$CO_W/bin/$part-test" > "$CO_W/$part.txt" 2>&1
}

section "Code editor (tools/code)"
co_builds() {
    case "$1" in
        omg-lsp) co_build "$1" tools/lsp/lsp.omg ;;
        omg-debug) co_build "$1" tools/debugger/debug.omg ;;
        omg-code) co_build "$1" tools/code/code.omg ;;
    esac
    if [ -e "$CO_W/$1.failed" ]; then fail "$1 builds" "$(cat "$CO_W/$1.log")"; else pass "$1 builds"; fi
}
co_test() {
    local part="$1" summary
    if [ -n "$OMG_WINDOWS" ] && [ "$part" = terminal ]; then
        echo "  (skipped: terminal: OMG has no way to a console on Windows)"
        return
    fi
    co_part "$part"
    if [ -e "$CO_W/$part-test.failed" ]; then
        fail "$part builds" "$(cat "$CO_W/$part-test.log")"
        return
    fi
    summary=$(sed -n 's/^PASS \[[^]]*\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p' "$CO_W/$part.txt")
    if [ -n "$summary" ]; then pass "$part: $summary checks"; else fail "$part" "$(tail -n 40 "$CO_W/$part.txt" | cut -c1-1000)"; fi
}
side_by_side co_builds omg-lsp omg-debug omg-code
side_by_side co_test "${CO_PARTS[@]}"
