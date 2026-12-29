#!/bin/bash
# The code editor, tools/apps/code.
#
# tests/code/code_test.omg does the testing, without a window: it uses the
# editor with the keys and the mouse of a user, and the editor talks to the real
# language server, debugger and git of this repository (tests/code/README.md).

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

CO_W="$TMPDIR_TEST/code"
CO_P="$CO_W/programs"

# co_build <what it is called> <source> [--raw]
co_build() {
    local name="$1" from="$2"
    shift 2
    if "$OMG_NATIVE" --build "$@" "$from" "$CO_P/$name" > "$CO_W/$name.log" 2>&1; then
        pass "$name builds"
    else
        fail "$name builds" "$(cat "$CO_W/$name.log")"
    fi
}
co_builds() {
    case "$1" in
        omg-lsp) co_build "$1" tools/lsp/lsp.omg ;;
        omg-debug) co_build "$1" tools/debugger/debug.omg ;;
        omg-trace) co_build "$1" tools/debugger/raw/trace.omg --raw ;;
        omg-pkg) co_build "$1" tools/pkg/pkg.omg ;;
        omg-code) co_build "$1" tools/apps/code/code.omg ;;
        git) co_build "$1" tools/unix/git.omg ;;
        code_test) co_build "$1" tests/code/code_test.omg ;;
    esac
}

# co_test <test>: in a folder of its own, with a home and a bin in there. Only the fonts
# that come with OMG, and nobody's own scale, theme, language or settings.
co_test() {
    local dir="$CO_W/$1" what words=("$1") summary
    case "$1" in
        parts) what="trees, patterns, and what git and searches say, each by itself" ;;
        words) what="what is said while somebody writes: problems, names, repairs, uses" ;;
        shelves) what="files, folders, search in all of them, texts that come back" ;;
        runs) what="building, running and terminals" ;;
        steps) what="breakpoints, steps, variables and errors in the debugger" ;;
        commits) what="commits, branches and what has changed" ;;
        losses) what="nothing is lost, and no folder starts a program" ;;
        looks) what="small windows, large letters, dark, from right to left" ;;
        random) what="a user who does things at random" words=(random "${OMG_TEST_SEED:-1}" "$CO_STEPS") ;;
    esac
    mkdir -p "$dir/home"
    env -u OMG_SCALE -u OMG_THEME -u OMG_LANGUAGE -u LC_ALL -u XDG_CONFIG_HOME -u XDG_STATE_HOME -u XDG_DATA_HOME \
        LANG=C PATH="$CO_P:$PATH" HOME="$dir/home" OMG_TRASH="$dir/bin" OMG_LANGUAGES="$REPO_ROOT/tools/lang/data" OMG_FONTS=tools/draw/fonts \
        "$CO_P/code_test" "$dir" "$CO_P" "${words[@]}" > "$dir.txt" 2>&1
    summary=$(sed -n 's/^PASS \[code\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p' "$dir.txt")
    if [ -n "$summary" ]; then pass "$what: $summary checks"; else fail "$what" "$(tail -n 25 "$dir.txt" | cut -c1-1000)"; fi
}

# The program itself. It writes down what is open once its window is.
co_window() {
    local dir="$CO_W/window" pid n
    mkdir -p "$dir/home" "$dir/project"
    printf ';;;omg\nemit 1\n' > "$dir/project/named.omg"
    env -u OMG_SCALE -u OMG_THEME -u XDG_CONFIG_HOME -u XDG_STATE_HOME HOME="$dir/home" OMG_FONTS=tools/draw/fonts \
        "$CO_P/omg-code" "$dir/project" "$dir/project/named.omg:2" > "$dir/said.txt" 2>&1 &
    pid=$!
    for n in $(seq 100); do
        grep -rqs 'named\.omg' "$dir/home/.local/state" && break
        sleep 0.1
    done
    sleep 0.5
    assert_eq "the program opens a window with its file" "running, named.omg" \
        "$(kill -0 $pid 2>/dev/null && printf 'running, '; grep -rhos 'named\.omg' "$dir/home/.local/state" | head -n 1)$(cat "$dir/said.txt")"
    kill $pid 2>/dev/null
    wait $pid 2>/dev/null
}

section "Code editor (tools/apps/code)"

if ! omg_linux || [ "$(omg_default_target)" != linux-x64 ]; then
    echo "  (skipped: its debugger holds programs on Linux on x86-64 only)"
else
    mkdir -p "$CO_P" "$CO_W/first"
    ln -s "$(cd "$(dirname "$OMG_NATIVE")" && pwd)/$(basename "$OMG_NATIVE")" "$CO_P/omg"
    side_by_side co_builds omg-code code_test git omg-lsp omg-debug omg-pkg omg-trace
    CO_STEPS=400
    CO_TESTS=(steps random words runs commits losses shelves looks parts)
    printf ';;;omg\nemit 1\n' > "$CO_W/first/first.omg"
    if [[ "$("$CO_P/omg-debug" -c go "$CO_W/first/first.omg" 2>&1 < /dev/null)" == *"the system does not let this user"* ]]; then
        echo "  (without the debugger: no program may hold another one here)"
        CO_TESTS=(words runs commits losses shelves looks parts)
    fi
    side_by_side co_test "${CO_TESTS[@]}"
    with_display co_window
fi
