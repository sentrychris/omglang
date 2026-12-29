#!/bin/bash
# What programs of earlier versions printed they still print
# (docs/adr/0083-what-stays.md, tests/kept/README.md). One way to run them is
# enough here: that all ways do the same is what the conformance suite looks at.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

CONF_DIR="$TMPDIR_TEST"
source tests/conformance/check.sh

# Since decision 103 a text inside a list or a dict is shown in quotes, and `none` as a word.
# Nearly every program shows one somewhere. So those of a version from before it, which say so in
# their list (`*: ...`), are compared without quotes, backslashes and `none` where they
# differ, and only what differs then too needs a line.
KEPT_PLAIN=""
conf_norm() {
    if [ -n "$KEPT_PLAIN" ]; then LC_ALL=C sed 's/none//g' | tr -d '\r"\\'; else tr -d '\r'; fi
}

conf_tidy() {
    conf_said=${conf_said//$'\r'/}
    if [ -n "$KEPT_PLAIN" ]; then conf_said=${conf_said//none/}; conf_said=${conf_said//[\"\\]/}; fi
}

conf_run() {
    (cd "$KEPT" && "$OMG_NATIVE" "$2") >"$CONF_DIR/out" 2>"$CONF_DIR/err"
    CONF_RC=$?
}

# One program: the same as before, or in the list with its reason.
kept_program() {
    local f="$1" name result why shown=""
    CONF_DIR="$TMPDIR_TEST"
    name=${f#tests/conformance/}; name=${name%.omg}
    # Counted here and not by the program's own checks.
    result=$(cd "$KEPT" && conformance_program kept "$KEPT_VERSION" "$f" 2>&1)
    if grep -q '^\*: ' "$REPO_ROOT/tests/kept/$KEPT_VERSION.txt"; then
        case "$result" in *FAIL*|*✗*)
            KEPT_PLAIN=1
            result=$(cd "$KEPT" && conformance_program kept "$KEPT_VERSION" "$f" 2>&1)
            shown=", but for quotes around texts in lists" ;;
        esac
    fi
    why=$(sed -n "s|^$name: ||p" "$REPO_ROOT/tests/kept/$KEPT_VERSION.txt")
    # What only Windows still does as before.
    [ -n "$OMG_WINDOWS" ] || why+=$(sed -n "s|^$name (not on Windows): ||p" "$REPO_ROOT/tests/kept/$KEPT_VERSION.txt")
    case "$result" in
        *FAIL*|*✗*)
            if [ -n "$why" ]; then
                pass "$name of $KEPT_VERSION does something else, on purpose: $why"
            else
                fail "$name of $KEPT_VERSION does what it did (or say in tests/kept/$KEPT_VERSION.txt why not)" "$result"
            fi ;;
        *)
            if [ -n "$why" ]; then
                fail "$name is in tests/kept/$KEPT_VERSION.txt and still does what it did" "take the line out"
            else
                pass "$name of $KEPT_VERSION$shown"
            fi ;;
    esac
}

for archive in tests/kept/*.tar.gz; do
    KEPT_VERSION=$(basename "$archive" .tar.gz)
    KEPT="$TMPDIR_TEST/kept-$KEPT_VERSION"
    section "Programs of $KEPT_VERSION"
    mkdir -p "$KEPT"
    # Through a pipe: tar takes "C:/..." on Windows for the name of a computer.
    (cd "$KEPT" && gzip -dc | tar xf -) < "$archive"
    programs=$(cd "$KEPT" && ls tests/conformance/*.omg tests/conformance/fail/*.omg)
    if [ -z "$programs" ]; then fail "$archive has programs in it" ""; continue; fi
    side_by_side kept_program $programs
    # A line for a program that is not there would never be looked at.
    for name in $(sed -n 's/^\([a-z0-9_/]*\)\( (not on Windows)\)*: .*/\1/p' "tests/kept/$KEPT_VERSION.txt"); do
        [ -f "$KEPT/tests/conformance/$name.omg" ] || fail "$name in tests/kept/$KEPT_VERSION.txt is a program" ""
    done
done

end_suite
