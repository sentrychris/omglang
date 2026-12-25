#!/bin/bash
# Which systems does a change have to be tested on? Reads the names of
# the changed files, one to a line, and prints a JSON list for the
# matrix in .github/workflows/ci.yml.
#
# Linux and Windows always. macOS machines are scarce: a job can wait a
# quarter of an hour for one and then be given up. So macOS is left out
# when every changed file is one that no macOS check reads any
# differently: pages, OMG OS (an x86-64 image, built and booted by the
# Linux jobs), measurements, and the editor extension, which has a job
# of its own. Anything not on the list brings macOS back, and so does an
# empty list. A push to main does not ask: it is tested everywhere.
#
# Usage: git diff --name-only BASE HEAD | scripts/ci-systems.sh
set -u

all='["ubuntu-latest", "macos-latest", "windows-latest"]'
some='["ubuntu-latest", "windows-latest"]'

seen=
while IFS= read -r file; do
    [ -n "$file" ] || continue
    seen=1
    case "$file" in
        *.md|LICENSE|_config.yml) ;;
        tools/os/*|tests/os.sh|tests/os/*|tests/os-*|tests/fixtures/os/*) ;;
        benchmarks/*|vscode/*|web/*) ;;
        *) echo "$all"; exit 0 ;;
    esac
done
if [ -n "$seen" ]; then echo "$some"; else echo "$all"; fi
