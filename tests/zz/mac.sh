#!/bin/bash
# What a real Mac does with too many files, in confined programs, and with a local name nobody listens at. Not to be joined.
set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain
cd "$REPO_ROOT"
section "Too many files"
W="$(cd "$(mktemp -d /tmp/zz.XXXXXX)" && pwd -P)"
uname -a; ulimit -n; ulimit -Hn
"$OMG_NATIVE" --build tests/zz/many.omg "$W/many" >/dev/null && ("$W/many" & p=$!; sleep 15; kill $p 2>/dev/null; true)
CFLAGS=-O0 "$OMG_NATIVE" --build --target c tests/zz/many.omg "$W/manyc" >/dev/null && ("$W/manyc" & p=$!; sleep 15; kill $p 2>/dev/null; true)
"$OMG_NATIVE" --build tests/zz/names.omg "$W/names" >/dev/null && ("$W/names" & p=$!; sleep 10; kill $p 2>/dev/null; true)
CFLAGS=-O0 "$OMG_NATIVE" --build --target c tests/zz/names.omg "$W/namesc" >/dev/null && ("$W/namesc" & p=$!; sleep 10; kill $p 2>/dev/null; true)
for t in tasks_test workers_test renew_test handed_test copies_test; do
    "$OMG_NATIVE" --build tests/process/$t.omg "$W/$t" >/dev/null; mkdir -p "$W/$t.d"
    ("$W/$t" "$W/$t.d" "$W/$t" > "$W/$t.log" 2>&1; echo "exit $?" >> "$W/$t.log") &
done
sleep 45
for t in tasks_test workers_test renew_test handed_test copies_test; do echo "== $t: $(grep -c '^ok' "$W/$t.log")"; grep -v '^ok' "$W/$t.log" | tail -12; grep '^ok' "$W/$t.log" | tail -1; done
pkill -9 -f "^$W/"
rm -rf "$W"
fail "zz" "to show the log" "x"
summary 2>/dev/null
