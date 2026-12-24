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
