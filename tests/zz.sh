#!/bin/bash
# How stacks grow on a real Windows. Not to be joined.
set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain
cd "$REPO_ROOT"
section "How stacks grow"
W="$TMPDIR_TEST/zz"; mkdir -p "$W"
cmd //c ver 2>/dev/null
CCX=$(command -v gcc || command -v x86_64-w64-mingw32-gcc); "$CCX" --version | head -1
"$CCX" -O1 tests/zz/grow.c -o "$W/grow.exe" && for v in A B C D E F G H I J K L M; do for k in 8 40 200; do "$W/grow.exe" $v $k 2>&1; echo "   $v $k: exit $?"; done; done
"$OMG_NATIVE" --build tests/zz/deep.omg "$W/deep.exe"
for n in 10 100 150 200 250 300 500 1000 10000; do "$W/deep.exe" $n; echo "  $n: exit $?"; done
for o in 0 1; do CFLAGS=-O$o "$OMG_NATIVE" --build --target c tests/zz/deep.omg "$W/deepc$o.exe"
for n in 100 1000 2000 4000 8000; do "$W/deepc$o.exe" $n 2>&1 | tail -1; done; done
fail "zz" "to show the log" "x"
summary 2>/dev/null
