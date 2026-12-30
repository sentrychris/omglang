#!/bin/bash
# Top-level test runner. Sources the suites, several at a time,
# aggregates pass/fail counts, prints a summary, and returns non-zero
# if anything failed.
#
# Usage:
#   tests/run.sh                 Run every suite
#   tests/run.sh builtins        Run a single suite (no .sh extension)
#   tests/run.sh language        Those that test the language, std/ and the toolchain;
#                                `programs` are the others: OMG OS, its desktop, tools/
#   tests/run.sh --part 1/2      The first half of them, for the first of two
#                                computers that share the work; also with names
#   tests/run.sh --list          Say which suites that would be, and run none
#   tests/run.sh --group conformance   Say whether a suite is one of language or programs
#   OMG_TEST_JOBS=1 tests/run.sh One thing at a time (normally as many
#                                as there are processors)
#
# Exit codes:
#   0  all tests passed
#   1  one or more tests failed
#   2  prerequisite missing (the native toolchain)

set -u
cd "$(dirname "$0")/.."

# GitHub's machines start programs with SIGPIPE ignored, and then the first
# command of `sort | head` may complain that nobody reads any more, once in
# many runs and in the middle of what a test compares. A shell cannot take
# that back, but it can be started without it, as at a terminal.
case "$(uname -s) $(trap -p PIPE)" in
    "Linux trap"* | "Darwin trap"*)
        if [ -z "${OMG_TEST_AGAIN:-}" ] && command -v perl > /dev/null; then
            export OMG_TEST_AGAIN=1
            exec perl -e '$SIG{PIPE} = "DEFAULT"; exec @ARGV' "$BASH" "$PWD/tests/run.sh" "$@"
        fi
        ;;
esac

# Suites that can run beside each other. They write only to their own
# $TMPDIR_TEST and to files nobody else uses, and each listens on ports
# of its own. Those that take longest, by tests/seconds.txt, are started first.
BESIDE=(
    browser
    curves
    trust
    tls
    apps
    fuzz
    ffi
    video
    builtins
    driver
    fmt
    repl
    syntax
    types
    kinds
    regression
    cycles
    memory
    sound
    usb
    wifi
    bluetooth
    shell
    unix
    ssh
    folders
    tools
    http
    server
    fetch
    websocket
    zones
    db
    draw
    audio
    ui
    edit
    code
    lsp
    debugger
    term
    files
    settings
    login
    software
    desktop
    desktop-shell
    reader
    speech
    braille
    typing
    drag
    init
    cron
    vi
    git
    monitor
    help
    pictures
    documents
    writer
    pdf
    music
    films
    gameboy
    h265
    heaac
    space
    planned
    tryout
    calculator
    sheet
    power
    touchpad
    crash
    archives
    pack
    keep
    library
    kept
    parts
    keys
    lang
    mail
    calendar
    installer
    sticks
    backup
    print
    scan
    ocr
    camera
    foreign
    gb
    gba
    process
    pkg
    raw
    macos
    handheld-saves
    handheld-card
    gdb
    os
    os-boot
    os-arm
    os-system
    os-unix
    os-develop
    os-install
    os-sticks
    os-stick
    os-backup
    os-check
    os-self
    os-net
    os-ssh
    os-processors
    names
    timed
    web
    scripts
    docs
    manual
    spec
    long
    release
    install
)

# Suites that run after those, one at a time: the first two keep every
# processor busy themselves, `bench` measures, and `rebuild` replaces
# bin/omg, which all the others use.
ALONE=(
    conformance
    parity
    bench
    rebuild
)

# tests/sanitize.sh runs only when it is asked for by name.

# The suites that test programs written in OMG, by the word `programs`. All others are
# `language`, also one that nobody has thought about here: those are run on every system
# before the merge when a change is one to the language (scripts/ci-systems.sh).
PROGRAMS=" archives audio backup bluetooth braille browser calculator calendar camera code
    crash cron desktop desktop-shell documents drag draw edit files films folders foreign
    gameboy gb gba git h265 handheld-card handheld-saves heaac help init installer keep keys
    lang login mail monitor music names ocr os os-arm os-backup os-boot os-check os-develop
    os-install os-net os-processors os-self os-ssh os-stick os-sticks os-system os-unix parts
    pdf pictures planned power print reader scan settings sheet shell software sound space
    speech ssh sticks term timed touchpad tryout typing ui unix usb vi video wifi writer "
# group_of <suite>: language or programs
group_of() { case "$PROGRAMS" in *[[:space:]]"$1"[[:space:]]*) echo programs ;; *) echo language ;; esac; }

# Allow filtering: `tests/run.sh builtins repl`.
FILTER=()
PART=""
LIST=""
while [ $# -gt 0 ]; do
    case "$1" in
        --list) LIST=1 ;;
        --group) group_of "${2:-}"; exit 0 ;;
        --part)
            PART="${2:-}"
            [ $# -lt 2 ] || shift
            if ! [[ "$PART" =~ ^([1-9][0-9]?)/([1-9][0-9]?)$ ]] || [ "${BASH_REMATCH[1]}" -gt "${BASH_REMATCH[2]}" ]; then
                echo "--part needs something like 1/2"
                exit 2
            fi
            ;;
        -v|--verbose) ;;  # accepted for old habits; nothing is hidden any more
        -h|--help)
            sed -n '2,/^$/s/^# \{0,1\}//p' "$0"
            exit 0
            ;;
        language|programs)
            for suite in "${BESIDE[@]}" "${ALONE[@]}"; do
                [ "$(group_of "$suite")" != "$1" ] || FILTER+=("$suite")
            done
            ;;
        everything) FILTER+=("${BESIDE[@]}" "${ALONE[@]}") ;;
        *) FILTER+=("$1") ;;
    esac
    shift
done

# Keep the chosen suites, each in the group it belongs to.
if [ ${#FILTER[@]} -gt 0 ]; then
    beside=() alone=()
    for suite in "${FILTER[@]}"; do
        if [ ! -f "tests/$suite.sh" ]; then
            echo "No such suite: $suite"
            exit 2
        fi
        case " ${ALONE[*]} " in
            *" $suite "*) alone+=("$suite") ;;
            *) beside+=("$suite") ;;
        esac
    done
    BESIDE=(${beside[@]+"${beside[@]}"})
    ALONE=(${alone[@]+"${alone[@]}"})
fi

# Source the helper library before any suite so our colour vars and
# counters are initialised exactly once.
source tests/lib.sh

prefix="${OMG_OS_REQUIRE_QEMU:+machines/}"
if [ -n "$PART" ]; then
    mine=" $(part_of "$PART" "$prefix" ${BESIDE[@]+"${BESIDE[@]}"} ${ALONE[@]+"${ALONE[@]}"} | tr '\n' ' ')"
    beside=() alone=()
    for suite in ${BESIDE[@]+"${BESIDE[@]}"}; do case "$mine" in *" $suite "*) beside+=("$suite") ;; esac; done
    for suite in ${ALONE[@]+"${ALONE[@]}"}; do case "$mine" in *" $suite "*) alone+=("$suite") ;; esac; done
    BESIDE=(${beside[@]+"${beside[@]}"})
    ALONE=(${alone[@]+"${alone[@]}"})
fi
[ ${#BESIDE[@]} -lt 2 ] || BESIDE=($(longest_first "$prefix" "${BESIDE[@]}"))
if [ -n "$LIST" ]; then
    printf '%s\n' ${BESIDE[@]+"${BESIDE[@]}"} ${ALONE[@]+"${ALONE[@]}"}
    rm -rf "$TMPDIR_TEST"
    exit 0
fi

require_native_toolchain

# A suite on its own, or one of ALONE, that calls `exit` would take the
# end of this script with it, and what has failed: see `end_suite`.
FINISHED=""
ended() {
    local code=$?
    # A subshell that is killed right after it began still has this trap, and would take
    # away the files of all the others. (bash 3.2 has no BASHPID.)
    [ "${BASHPID:-$$}" = "$$" ] || return
    rm -rf "$TMPDIR_TEST"
    if [ -z "$FINISHED" ] && [ "$code" = 0 ]; then
        echo -e "${RED}A suite stopped before its end${NC}, $FAIL_COUNT of $TEST_COUNT tests had failed"
        exit 1
    fi
}
trap ended EXIT
trap 'for pid in $SIDE_PIDS; do end_tree "$pid" >/dev/null; done; exit 130' INT TERM

START=$(date +%s)
echo "OMG test suite"
echo "  repo:    $REPO_ROOT"
echo "  tempdir: $TMPDIR_TEST"
[ -z "$PART" ] || echo "  part:    $PART"

# These put hundreds of programs through the C compiler, which takes most of their time over the -O3
# that people get. With -O0 and only the procs that are called (tests/quick.h) it is a fraction of that.
# OMG_TEST_C=full keeps -O3: CI does so on Linux with x86-64 and on macOS, and all other suites always do.
QUICK_C=" conformance builtins ffi regression "
# On Windows gcc reads the system's headers once, and not again for each program.
if [ -n "$OMG_WINDOWS" ] && [ "$(omg_c_compiler)" = gcc ]; then
    for suite in ${BESIDE[@]+"${BESIDE[@]}"} ${ALONE[@]+"${ALONE[@]}"}; do
        case "$QUICK_C cycles fuzz " in *" $suite "*) ;; *) continue ;; esac
        cp tests/quick.h "$TMPDIR_TEST/quick.h"
        if gcc -O0 -w -x c-header "$TMPDIR_TEST/quick.h" -o "$TMPDIR_TEST/quick.h.gch"; then
            export OMG_QUICK_H="$TMPDIR_TEST/quick.h"
        fi
        source tests/lib.sh
        break
    done
fi
run_suite() {
    CHECK_AT=$SECONDS
    if [ "${OMG_TEST_C:-}" != full ] && [[ "$QUICK_C" == *" $1 "* ]]; then local -x CFLAGS="${CFLAGS:-$QUICK_C_FLAGS}"; fi
    source "tests/$1.sh"
    own_mistakes "$1"
}

# What a suite prints is shown when it has finished, in the order above.
# A suite on its own prints as it goes. Those of ALONE are watched by `side_by_side` like all others.
if [ $((${#BESIDE[@]} + ${#ALONE[@]})) -eq 1 ]; then
    run_suite ${BESIDE[@]+"${BESIDE[@]}"} ${ALONE[@]+"${ALONE[@]}"}
else
    [ ${#BESIDE[@]} -eq 0 ] || side_by_side run_suite "${BESIDE[@]}"
    for suite in ${ALONE[@]+"${ALONE[@]}"}; do side_by_side run_suite "$suite"; done
    show_times suite "$SIDE_TIMES"
    [ -z "${OMG_TEST_TIMES:-}" ] || printf '%s' "$SIDE_TIMES" | sort -rn > "$OMG_TEST_TIMES"
fi
# Those of suites that ran side by side are gone, and copied if need be.
[ "$FAIL_COUNT" = 0 ] || keep_logs "$TMPDIR_TEST" alone

finish_tests
