#!/bin/bash
# Programs of the kind that people run at work, written with nothing but std/: a web service
# with a database, a worker that tells another server what has happened, the import of a price
# list, a tool for logs, a program that sends log lines to a server, a web application where
# people log in and put up files, a program that keeps copies of a folder, one that finds links
# which lead nowhere, and one that writes bills.
# tests/work/all.omg builds them and runs them together.
#
# OMG_WORK=quick takes less data.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

section "programs for work"
work_place="$TMPDIR_TEST/work"
mkdir -p "$work_place"
if [ -n "$OMG_WINDOWS" ]; then work_place="$(cygpath -m "$work_place")"; fi
if "$OMG_NATIVE" "$REPO_ROOT/tests/work/all.omg" "$OMG_NATIVE" "$work_place" ${OMG_WORK:-} > "$TMPDIR_TEST/work.out" 2>&1; then
    pass "$(tail -n 1 "$TMPDIR_TEST/work.out")"
else
    fail "programs for work" "$(cat "$TMPDIR_TEST/work.out"; for f in "$TMPDIR_TEST"/work/*.err; do echo "== ${f##*/}"; tail -n 5 "$f"; done)"
fi
