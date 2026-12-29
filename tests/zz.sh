#!/bin/bash
# Many connections on a real Windows. Not to be joined.
set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain
cd "$REPO_ROOT"
section "Many connections"
W="$(cd "$(mktemp -d /tmp/zz.XXXXXX)" && pwd -P)"
mkdir "$W/old"; cp -r bin/* "$W/old/"; cp tests/zz/old-windows.txt "$W/old/x64/windows.omg"; cp tests/zz/old-coroutines.txt "$W/old/x64/coroutines.omg"
O="$(basename "$OMG_NATIVE")"
"$OMG_NATIVE" --build tests/zz/client.omg "$W/client.exe" && "$OMG_NATIVE" --build tests/zz/hello.omg "$W/new.exe" && "$W/old/$O" --build tests/zz/hello.omg "$W/old.exe" || exit 1
"$OMG_NATIVE" --build tests/zz/idle.omg "$W/idle.exe" >/dev/null
(cd tests/zz && go build -o "$W/go.exe" hello.go)
port=21000
one() { name=$1; shift; port=$((port + 1)); echo "  $name"; "$@" $port 1 > "$W/log" 2>&1 & p=$!; timeout 60 "$W/client.exe" $port 50 1000 5000 10000 || head -5 "$W/log"; kill $p 2>/dev/null; wait $p 2>/dev/null; }
one "OMG before" "$W/old.exe"
one "OMG now" "$W/new.exe"
one "Go" "$W/go.exe"
one "Node" node tests/zz/hello.js
one "Python" python tests/zz/hello.py
one "OMG now" "$W/new.exe"
echo "  in one program"; timeout 60 "$W/idle.exe" 50 1000 5000
"$OMG_NATIVE" --build tests/process/tasks_test.omg "$W/tt.exe" >/dev/null; mkdir -p "$W/d"; for i in 1 2 3 4 5; do timeout 60 "$W/tt.exe" "$(cygpath -m "$W/d")" "$(cygpath -m "$W/tt.exe")" | grep -v "^ok"; done
rm -rf "$W"
fail "zz" "to show the log" "x"
summary 2>/dev/null
