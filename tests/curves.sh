#!/bin/bash
# The curves P-256, P-384 and P-521 and RSA in std/tls (p256.omg, p384.omg, p521.omg, rsa.omg and
# what is under them).
#
# tests/curves/README.md says what each program there asks. The vectors of Project
# Wycheproof go through the same code, in tests/browser.sh, and a few answers
# are in tests/conformance/tls_*.omg.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

CV_W="$TMPDIR_TEST/curves"
mkdir -p "$CV_W/openssl" "$CV_W/steps"

section "Curves and RSA (std/tls)"

# cv_right <what> <what the program printed>: all of N answers were right
cv_right() {
    local last
    last=$(printf '%s\n' "$2" | tr -d '\r' | tail -n 1)
    if [[ "$last" =~ ^[a-z]+:\ ([0-9]+)\ of\ ([0-9]+)\ right$ ]] && [ "${BASH_REMATCH[1]}" = "${BASH_REMATCH[2]}" ] &&
        [ "${BASH_REMATCH[1]}" -gt 0 ]; then
        pass "$1: ${BASH_REMATCH[1]} answers"
    else
        fail "$1" "$(printf '%s\n' "$2" | tr -d '\r' | tail -n 15 | cut -c1-400)"
    fi
}

# Is every file under std/tls/fields what the generator writes?
mkdir -p "$CV_W/fields"
"$OMG_NATIVE" tools/dev/mkfields.omg "$CV_W/fields" > "$CV_W/fields.txt" 2>&1
assert_eq "std/tls/fields is what tools/dev/mkfields.omg writes" "" \
    "$(for f in "$CV_W"/fields/*.omg std/tls/fields/*.omg; do
        tr -d '\r' < "$f" | cmp -s - <(tr -d '\r' < "std/tls/fields/${f##*/}") && [ -f "$CV_W/fields/${f##*/}" ] || echo "${f##*/} differs"
    done 2>&1)"

cv_right "the numbers, against slower ones" "$("$OMG_NATIVE" tests/curves/numbers_test.omg 300 2>&1)"
cv_right "... on the VM" "$("$OMG_NATIVE" --vm tests/curves/numbers_test.omg 2 2>&1)"
cv_right "points and signatures, against slower ones" "$("$OMG_NATIVE" tests/curves/points_test.omg 4 2>&1)"

# the same answers from every back end
"$OMG_NATIVE" tests/curves/answers.omg 2>&1 | tr -d '\r' > "$CV_W/answers.txt"
assert_eq "answers, with all three curves and RSA" "13 lines, 3 of them true" \
    "$(wc -l < "$CV_W/answers.txt" | tr -d ' ') lines, $(grep -c '^true$' "$CV_W/answers.txt") of them true"
assert_eq "... the same on the VM" "" "$("$OMG_NATIVE" --vm tests/curves/answers.omg 2>&1 | tr -d '\r' | diff - "$CV_W/answers.txt" 2>&1)"
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js tests/curves/answers.omg "$CV_W/answers.js" > "$CV_W/js.log" 2>&1
    assert_eq "... and in JavaScript" "" "$(node "$CV_W/answers.js" 2>&1 | tr -d '\r' | diff - "$CV_W/answers.txt" 2>&1)"
fi
if [ -n "$(omg_c_compiler)" ] && [ -z "$OMG_WINDOWS" ]; then
    { "$OMG_NATIVE" --emit-c tests/curves/answers.omg "$CV_W/answers.c" &&
        "$(omg_c_compiler)" -O0 -w "$CV_W/answers.c" -o "$CV_W/answers-c" -lm -ldl; } > "$CV_W/c.log" 2>&1
    assert_eq "... and through C" "" "$("$CV_W/answers-c" 2>&1 | diff - "$CV_W/answers.txt" 2>&1)"
fi

# Both ways with another implementation. `openssl` on macOS is LibreSSL, which
# knows other options.
if [ -z "$OMG_WINDOWS" ] && openssl version 2>/dev/null | grep -q '^OpenSSL [3-9]'; then
    cv_right "keys, secrets and signatures there and back with openssl" \
        "$("$OMG_NATIVE" tests/curves/openssl_test.omg "$CV_W/openssl" 6 2>&1)"
fi

# How many instructions the machine takes for each of several secrets: always the same
# number. Only where there is a valgrind, which counts them.
if omg_linux && [ "$(uname -m)" = x86_64 ] && command -v valgrind >/dev/null 2>&1; then
    "$OMG_NATIVE" --build tests/curves/steps.omg "$CV_W/steps/steps" > "$CV_W/steps.log" 2>&1
    "$CV_W/steps/steps" make "$CV_W/steps" >> "$CV_W/steps.log" 2>&1
    # cv_steps <file with the secret> <argument>...: how many
    cv_steps() {
        cp "$1" "$CV_W/steps/secret"
        shift
        valgrind --tool=callgrind --callgrind-out-file=/dev/null "$CV_W/steps/steps" "$1" "$CV_W/steps/secret" "${@:2}" 2>&1 |
            sed -n 's/^==[0-9]*== Collected : \([0-9]*\)$/\1/p'
    }
    for curve in p256 p384 p521; do
        for what in agree public sign; do
            assert_eq "$curve, $what: as many steps for each of six secrets" 1 \
                "$(for f in "$CV_W/steps/$curve".{one,few,many,chance0,chance1,chance2}; do
                    cv_steps "$f" "$what" "$curve" "$CV_W/steps/$curve.public"
                done | sort | uniq -c | awk '$1 == 6' | wc -l | tr -d ' ')"
        done
    done
    assert_eq "RSA: as many steps for each of three keys" 1 \
        "$(for f in "$CV_W/steps"/rsa.{0,1,2}; do cv_steps "$f" rsa; done | sort | uniq -c | awk '$1 == 3' | wc -l | tr -d ' ')"
fi
