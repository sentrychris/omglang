#!/bin/bash
# The benchmark programs (benchmarks/) still build, run and give the
# right answers. Nothing here looks at the times: a shared machine is no
# place to judge those.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "Benchmarks: every program gives its answer (benchmarks/)"

bench_out=$("$OMG_NATIVE" benchmarks/run.omg --omg "$OMG_NATIVE" --runs 1 --ways vm runtime 2>&1 | tr -d '\r')
for bench_file in benchmarks/runtime/*.omg; do
    bench_name=$(basename "$bench_file" .omg)
    if printf '%s\n' "$bench_out" | grep -q "^$bench_name vm "; then
        pass "$bench_name"
    else
        fail "$bench_name" "$(printf '%s\n' "$bench_out" | grep "$bench_name" | head -3)"
    fi
done

bench_out=$("$OMG_NATIVE" benchmarks/run.omg --omg "$OMG_NATIVE" --against "$OMG_NATIVE" \
    --runs 1 --ways vm hello-build calls 2>&1 | tr -d '\r')
assert_contains "two toolchains side by side" "speedup" "$bench_out"
assert_contains "the compile group writes a program" " B " "$bench_out"

# A toolchain that takes a second longer over everything, and one that
# can do nothing.
printf '#!/bin/sh\nsleep 1\nexec "%s" "$@"\n' "$OMG_NATIVE" >"$TMPDIR_TEST/slow-omg"
printf '#!/bin/sh\nexit 1\n' >"$TMPDIR_TEST/no-omg"
chmod +x "$TMPDIR_TEST/slow-omg" "$TMPDIR_TEST/no-omg"

# bench_compare NEW OTHER: one program on both, and what moved.
bench_compare() {
    "$OMG_NATIVE" benchmarks/run.omg --omg "$1" --against "$2" \
        --runs 1 --ways vm calls --moved 10 2>&1 | tr -d '\r'
}
assert_contains "a slower toolchain is noticed" "slower      calls vm" \
    "$(bench_compare "$TMPDIR_TEST/slow-omg" "$OMG_NATIVE")"
assert_contains "a faster one too" "faster      calls vm" \
    "$(bench_compare "$OMG_NATIVE" "$TMPDIR_TEST/slow-omg")"
assert_contains "one that cannot run a program is not compared" "(left out: the other toolchain" \
    "$(bench_compare "$OMG_NATIVE" "$TMPDIR_TEST/no-omg")"
assert_contains "a wrong answer is a failure" "1 failed" \
    "$(bench_compare "$TMPDIR_TEST/no-omg" "$OMG_NATIVE")"

# One program beside its C version, or alone where there is no gcc.
bench_out=$("$OMG_NATIVE" benchmarks/languages.omg --runs 1 --languages c objects \
    --save "$TMPDIR_TEST/languages.json" 2>&1 | tr -d '\r')
assert_contains "OMG beside another language" "| objects " "$bench_out"
assert_contains "and its numbers in a file" '"program": "objects"' "$(cat "$TMPDIR_TEST/languages.json")"
