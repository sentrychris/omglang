#!/bin/bash
# What the system says, to look at.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$TMPDIR_TEST"
section "Probe"
"$OMG_NATIVE" "$REPO_ROOT/tests/probe.omg" > run.txt 2>&1
fail "machine code" "$(cat run.txt)"
"$OMG_NATIVE" --build "$REPO_ROOT/tests/probe.omg" p.exe --target c > c.txt 2>&1 && ./p.exe > c.txt 2>&1
fail "C, where it is another" "$(diff run.txt c.txt | grep '^>')"
"$OMG_NATIVE" --emit-js "$REPO_ROOT/tests/probe.omg" p.js > js.txt 2>&1 && node p.js > js.txt 2>&1
fail "JavaScript, where it is another" "$(diff run.txt js.txt | grep '^>')"
