#!/bin/bash
# What waits for ever on a real Mac. Not to be joined.
set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain
cd "$REPO_ROOT"
section "What waits for ever"
W="$(cd "$(mktemp -d /tmp/zz.XXXXXX)" && pwd -P)"
uname -a
make_them() {   # FILE PATTERN-OF-CALLS
    local t
    for t in $3; do
        case $1 in
        tasks_test) awk -v t="$t()" '/^test_[a-z_]*\(\)$/ && $0 != t { next } { print }' tests/process/$1.omg > "$W/$t.omg";;
        *) sed "s/for test in \[.*\] {/for test in [$t] {/" tests/process/$1.omg > "$W/$t.omg";;
        esac
        for way in built c; do
            mkdir -p "$W/$t.$way.d"
            if [ $way = c ]; then CFLAGS=-O0 "$OMG_NATIVE" --build --target c "$W/$t.omg" "$W/$t.$way" > "$W/$t.$way.log" 2>&1 || { echo "  $t $way: not built"; head -5 "$W/$t.$way.log"; continue; }
            else "$OMG_NATIVE" --build --debug "$W/$t.omg" "$W/$t.$way" > "$W/$t.$way.log" 2>&1 || { echo "  $t $way: not built"; head -5 "$W/$t.$way.log"; continue; }; fi
            ( "$W/$t.$way" "$W/$t.$way.d" "$W/$t.$way" > "$W/$t.$way.log" 2>&1; echo "exit $?" >> "$W/$t.$way.log" ) &
        done
    done
}
make_them tasks_test x "$(grep -o '^test_[a-z_]*()$' tests/process/tasks_test.omg | tr -d '()' | tr '\n' ' ')"
make_them workers_test x "test_copies test_ends test_orphans test_handles test_crew test_servers"
sleep 40
for f in "$W"/*.log; do
    n=$(basename "$f" .log)
    if tail -1 "$f" | grep -q "^exit 0"; then echo "  $n: $(grep -c '^ok' "$f"), $(tail -2 "$f" | head -1)"; continue; fi
    echo "=== $n"; tail -8 "$f"
    for p in $(pgrep -f "^$W/$n "); do echo "--- process $p"; lsof -p "$p" 2>/dev/null | grep -v "/usr\|cwd\|txt" | head -12; sample "$p" 1 -mayDie 2>/dev/null | sed -n '/Call graph/,/Total number/p' | head -40; done
done
for p in $(pgrep -f "^$W/"); do kill -9 "$p"; done
rm -rf "$W"
fail "zz" "to show the log" "x"
summary 2>/dev/null
