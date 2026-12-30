#!/bin/bash
# suites.sh LOG SUITE...: run suites of the committed branch in /tmp/wt with the newest toolchain
L=$1; shift; cd /tmp/wt; git checkout -q -- . ; git clean -fdq tests docs; git checkout -q --detach claude/project-thread-pchjq3 && rm -rf bin && cp -r /tmp/tc3/. bin 2>/dev/null || { mkdir -p bin; cp -r /tmp/tc3/. bin/; }
exec tests/run.sh "$@" > $L 2>&1
