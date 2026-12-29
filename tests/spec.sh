#!/bin/bash
# The rules of the language, docs/spec: each rule has an example, every example does what the
# page says in each way to run a program, and the grammar fits the parser. How the
# pages are read: tests/spec/README.md.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "The rules of the language (docs/spec)"

SPEC_PAGES=$(ls docs/spec/*.md)

# Which programs have been made by chance: with another number they are others.
SPEC_SEED="${OMG_SPEC_SEED:-1}"

spec_check() {
    local out="$TMPDIR_TEST/out" what
    case "$1" in
        rules)
            what="every rule has a name of its own and an example"
            "$OMG_NATIVE" tests/spec/examples.omg rules $SPEC_PAGES ;;
        run:*)
            what="the examples in $(basename "${1##*:}"): $(echo "$1" | cut -d: -f2)"
            "$OMG_NATIVE" tests/spec/examples.omg run "$(echo "$1" | cut -d: -f2)" "$TMPDIR_TEST/examples" "${1##*:}" < /dev/null ;;
        files)
            what="the grammar has every program in std/, examples/, src/ and the conformance tests"
            "$OMG_NATIVE" tests/spec/grammar.omg files $(ls std/*.omg examples/*.omg examples/*/*.omg src/*.omg src/*/*.omg tests/conformance/*.omg) ;;
        made)
            what="programs made from the grammar are to the compiler what they are to the grammar"
            "$OMG_NATIVE" tests/spec/grammar.omg made 4000 "$SPEC_SEED" ;;
        changed)
            what="and so are programs with a word too many, too few or in a wrong place"
            "$OMG_NATIVE" tests/spec/grammar.omg changed 10000 "$SPEC_SEED" std/*.omg tests/conformance/*.omg ;;
        limits)
            what="programs as large as the page about memory promises"
            "$OMG_NATIVE" tests/spec/limits.omg "$TMPDIR_TEST/limits" ;;
    esac > "$out" 2>&1
    if [ $? -eq 0 ]; then pass "$what"; else fail "$what" "$(tail -n 60 "$out")"; fi
}

spec_checks="rules files made changed limits"
spec_ways="run vm"
if [ -n "$(omg_c_compiler)" ]; then spec_ways="$spec_ways c"; fi
if command -v node > /dev/null 2>&1; then spec_ways="$spec_ways js"; fi
for way in $spec_ways; do
    for page in $SPEC_PAGES; do
        if grep -q '^```omg' "$page"; then spec_checks="$spec_checks run:$way:$page"; fi
    done
done
side_by_side spec_check $spec_checks

end_suite
