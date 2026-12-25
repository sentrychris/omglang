#!/bin/bash
# The calculator, tools/apps/calculator.
#
# tests/calculator/calculator_test.omg does the testing, without a
# window: sums against the answers of Python, and the program with the
# keys and the mouse of a user (tests/calculator/README.md).

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

CA_W="$TMPDIR_TEST/calculator"
mkdir -p "$CA_W/files"

section "Calculator (tools/apps/calculator)"

if build_for_test tests/calculator/calculator_test.omg "$CA_W/calculator_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi
# Only the fonts that come with OMG, and nobody's own scale or theme.
ca_out=$(env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts "$CA_W/calculator_test" "$CA_W/files" $QUICK 2>&1 | tr -d '\r')
ca_summary=$(printf '%s\n' "$ca_out" | sed -n 's/^PASS \[calculator\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$ca_summary" ]; then
    pass "sums, functions, the window and a random user: $ca_summary checks"
else
    fail "sums, functions, the window and a random user" "$(printf '%s\n' "$ca_out" | tail -n 25)"
fi

# Without a window: a sum as an argument.
if build_for_test tools/apps/calculator/calculator.omg "$CA_W/omg-calculator" >/dev/null 2>&1; then
    pass "omg-calculator builds"
else
    fail "omg-calculator builds"
fi
ca() { "$CA_W/omg-calculator" "$@" 2>&1 | tr -d '\r'; }
assert_eq "a sum as an argument" "98" "$(ca '2(3 + 4)^2')"
assert_eq "... or as several" "12" "$(ca 3 '*' 4)"
assert_eq "... which begins with a minus" "-4" "$(ca -2^2)"
assert_eq "... to 50 digits" "1.4142135623730950488016887242096980785696718753769" "$(ca --digits 50 'sqrt 2')"
assert_eq "... as a fraction" "5/6" "$(ca --exact 1/2 + 1/3)"
assert_eq "... in radians" "1" "$(ca --radians 'sin(pi / 2)')"
ca_said=$("$CA_W/omg-calculator" "1 / 0" 2>&1 >/dev/null | tr -d '\r')
assert_eq "what cannot be worked out is told on stderr" "omg-calculator: Nothing can be divided by zero." "$ca_said"
if "$CA_W/omg-calculator" "1 +" >/dev/null 2>&1; then
    fail "... and the exit code says so"
else
    pass "... and the exit code says so"
fi

# The program with its window: does it open it, and stay?
ca_window() {
    local pid out
    OMG_CALCULATOR_STATE="$CA_W/state.json" OMG_FONTS=tools/draw/fonts "$CA_W/omg-calculator" > "$CA_W/out.txt" 2>&1 &
    pid=$!
    sleep 1.5
    out=$(kill -0 $pid 2>/dev/null && echo running; cat "$CA_W/out.txt")
    assert_eq "omg-calculator opens a window and goes on" "running" "$out"
    kill $pid 2>/dev/null
    wait $pid 2>/dev/null
}
with_display ca_window
