#!/bin/bash
# Top-level test runner. Sources the suites, several at a time,
# aggregates pass/fail counts, prints a summary, and returns non-zero
# if anything failed.
#
# Usage:
#   tests/run.sh                 Run every suite
#   tests/run.sh builtins        Run a single suite (no .sh extension)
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
# of its own. The ones that take longest come first, so that they do not
# start last.
BESIDE=(
    browser
    apps
    fuzz
    ffi
    video
    builtins
    driver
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
    shell
    unix
    ssh
    folders
    tools
    http
    zones
    db
    draw
    audio
    ui
    edit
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
    pdf
    music
    films
    gameboy
    h265
    space
    planned
    tryout
    calculator
    power
    touchpad
    crash
    archives
    keep
    parts
    lang
    installer
    sticks
    backup
    print
    scan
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
    os-install
    os-sticks
    os-stick
    os-backup
    os-self
    os-net
    os-ssh
    os-processors
    names
    timed
    web
    scripts
    docs
    release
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

# Allow filtering: `tests/run.sh builtins repl`.
FILTER=()
while [ $# -gt 0 ]; do
    case "$1" in
        -v|--verbose) ;;  # accepted for old habits; nothing is hidden any more
        -h|--help)
            sed -n '2,/^$/s/^# \{0,1\}//p' "$0"
            exit 0
            ;;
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

require_native_toolchain

# A suite on its own, or one of ALONE, that calls `exit` would take the
# end of this script with it, and what has failed: see `end_suite`.
FINISHED=""
ended() {
    local code=$?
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

# What a suite prints is shown when it has finished, in the order above.
# A suite on its own, or one of ALONE, prints as it goes.
run_suite() { source "tests/$1.sh"; }
if [ ${#BESIDE[@]} -eq 1 ]; then
    run_suite "${BESIDE[0]}"
elif [ ${#BESIDE[@]} -gt 1 ]; then
    side_by_side run_suite "${BESIDE[@]}"
fi
for suite in ${ALONE[@]+"${ALONE[@]}"}; do
    run_suite "$suite"
done
# Those of suites that ran side by side are gone, and copied if need be.
[ "$FAIL_COUNT" = 0 ] || keep_logs "$TMPDIR_TEST" alone

finish_tests
