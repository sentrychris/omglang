#!/bin/bash
# Which systems does a change have to be tested on? Reads the names of
# the changed files, one to a line, and prints a JSON list for the
# matrix in .github/workflows/ci.yml: machines, and which part of the tests
# each of them does (tests/run.sh --part).
#
# Linux and Windows on x86-64 always. macOS machines are scarce: a job
# can wait a quarter of an hour for one and then be given up. So macOS is
# left out, and Linux on ARM with it, when every changed file is one that
# no check reads any differently there: pages, OMG OS (an x86-64 image,
# built and booted by the Linux job on x86-64), measurements, and the
# editor extension, which has a job of its own. Anything not on the list
# brings both back, and so does an empty list. On main everything is
# tested everywhere: what was left out is made up for after the merge.
#
# Usage: git diff --name-only BASE HEAD | scripts/ci-systems.sh
#        scripts/ci-systems.sh --rest    those that are left out then
set -u

# machines <system> <how many>: that many share the tests on it.
machines() {
    local i
    for ((i = 1; i <= $2; i++)); do
        [ "$i" = 1 ] || printf ', '
        printf '{"os": "%s", "part": "%s"}' "$1" "$i/$2"
    done
}
some="$(machines ubuntu-latest 3), $(machines windows-latest 3)"
rest="$(machines ubuntu-24.04-arm 2), $(machines macos-latest 2)"
all="[$some, $rest]"
some="[$some]"
if [ "${1:-}" = --rest ]; then echo "[$rest]"; exit 0; fi

seen=
while IFS= read -r file; do
    [ -n "$file" ] || continue
    seen=1
    case "$file" in
        *.md|LICENSE|_config.yml) ;;
        tools/os/*|tests/os.sh|tests/os/*|tests/os-*|tests/fixtures/os/*) ;;
        benchmarks/*|vscode/*|web/*) ;;
        # Read the rest, or git gets a broken pipe when the list is long.
        *) cat > /dev/null; echo "$all"; exit 0 ;;
    esac
done
if [ -n "$seen" ]; then echo "$some"; else echo "$all"; fi
