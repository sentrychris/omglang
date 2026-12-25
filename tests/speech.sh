#!/bin/bash
# The voice, tools/speech.
#
# tests/speech/speech_test.omg does the testing: words against the CMU
# Pronouncing Dictionary, numbers and signs against how somebody would say
# them, and the sound itself. How well it is understood was measured by
# hand: tests/speech/README.md.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

SP_W="$TMPDIR_TEST/speech"
mkdir -p "$SP_W"

section "The voice (tools/speech)"

if build_for_test tests/speech/speech_test.omg "$SP_W/speech_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi
sp_out=$("$SP_W/speech_test" $QUICK 2>&1 | tr -d '\r')
sp_summary=$(printf '%s\n' "$sp_out" | sed -n 's/^PASS \[speech\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$sp_summary" ]; then
    pass "words, texts, sound, and texts made of anything: $sp_summary checks"
else
    fail "words, texts, sound, and texts made of anything" "$(printf '%s\n' "$sp_out" | tail -n 25)"
fi

if build_for_test tools/speech/say.omg "$SP_W/omg-say" >/dev/null 2>&1; then
    pass "omg-say builds"
else
    fail "omg-say builds"
fi
sp_say() { "$SP_W/omg-say" "$@" 2>&1 | tr -d '\r'; }
sp_say --wav "$SP_W/a.wav" "Dinner is ready."
printf 'Dinner is ready.' | sp_say --wav "$SP_W/b.wav"
assert_eq "it writes a file of sound: 16 bits, one channel, 16000 a second" "RIFF WAVEfmt  1 1 16000 32000 2 16 data" \
    "$(head -c 4 "$SP_W/a.wav") $(tail -c +9 "$SP_W/a.wav" | head -c 8) $(od -An -tu2 -j 20 -N 4 "$SP_W/a.wav" | xargs) $(od -An -tu4 -j 24 -N 8 "$SP_W/a.wav" | xargs) $(od -An -tu2 -j 32 -N 4 "$SP_W/a.wav" | xargs) $(tail -c +37 "$SP_W/a.wav" | head -c 4)"
assert_eq "... whose head says how much there is" "$(($(wc -c < "$SP_W/a.wav") - 44)) $(($(wc -c < "$SP_W/a.wav") - 8))" \
    "$(od -An -tu4 -j 40 -N 4 "$SP_W/a.wav" | xargs) $(od -An -tu4 -j 4 -N 4 "$SP_W/a.wav" | xargs)"
if cmp -s "$SP_W/a.wav" "$SP_W/b.wav"; then
    pass "what comes in is read like an argument"
else
    fail "what comes in is read like an argument"
fi
assert_eq "an option without its value" "say: --pace needs a value" "$(sp_say --pace)"
assert_eq "one that is no number" "say: --pitch needs a number, not high" "$(sp_say --pitch high Hello)"
assert_eq "one that there is not" "say: there is no option --loud" "$(sp_say --loud Hello)"
