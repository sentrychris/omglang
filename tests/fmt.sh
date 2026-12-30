#!/bin/bash
# The one way to write a program: src/format.omg, which `omg --fmt`, the language server and
# tools/dev/omg-fmt.omg use (ADR 104).
#
# tests/fmt/cases.txt says what it makes of what. New syntax gets a case there. Then every
# program of the language's tests, of std/ and of the examples gets other spaces and empty lines, and has to
# come out the same. OMG_TEST_EVERY=1 does that with all programs of the repository.
# The command itself is tested in tests/driver.sh.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

FMT_W="$TMPDIR_TEST/fmt"
mkdir -p "$FMT_W"

section "Formatter (src/format.omg)"

if build_for_test tests/fmt/fmt_test.omg "$FMT_W/fmt_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi

# Says what `$1` is and whether the test that wrote file $2 has passed.
fmt_says() {
    local summary
    summary=$(tr -d '\r' < "$2" | sed -n 's/^PASS \[fmt\]: \([0-9]*\)\/[0-9]* checks passed$/\1/p' | awk '{ n += $1 } END { print n }')
    if [ -n "$summary" ] && ! grep -q "^FAILED\| failed\|Traceback" "$2"; then
        pass "$1: $summary checks"
    else
        fail "$1" "$(tail -n 25 "$2" | cut -c1-600)"
    fi
}

"$FMT_W/fmt_test" tests/fmt/cases.txt > "$FMT_W/cases.out" 2>&1
fmt_says "what comes out of what" "$FMT_W/cases.out"

if [ "${OMG_TEST_EVERY:-}" = 1 ]; then
    find src std examples tests tools benchmarks -name '*.omg' > "$FMT_W/files"
else
    find std examples tests/conformance tests/types tests/raw -name '*.omg' > "$FMT_W/files"
fi
for fmt_i in 0 1 2 3; do
    awk "NR % 4 == $fmt_i" "$FMT_W/files" | xargs "$FMT_W/fmt_test" --spaces "10$fmt_i" > "$FMT_W/spaces$fmt_i.out" 2>&1 &
done
wait
cat "$FMT_W"/spaces?.out > "$FMT_W/spaces.out"
fmt_says "programs with other spaces and empty lines come out the same" "$FMT_W/spaces.out"

for fmt_i in 0 1 2 3; do
    awk "NR % 4 == $fmt_i" "$FMT_W/files" | xargs "$FMT_W/fmt_test" --columns "20$fmt_i" 3 > "$FMT_W/columns$fmt_i.out" 2>&1 &
done
wait
cat "$FMT_W"/columns?.out > "$FMT_W/columns.out"
fmt_says "programs with columns that came by chance stay as they are the second time" "$FMT_W/columns.out"
