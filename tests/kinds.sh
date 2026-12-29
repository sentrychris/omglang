#!/bin/bash
# What src/backends/kinds.omg says that variables, items and results can hold,
# against what they do hold. The machine code and the C have no tests of their
# own where it says something, so a mistake there would be seen late or never.
# tests/kinds/watch.omg puts one behind every instruction of which something is
# said, and the VM, which knows nothing of all this, runs the result.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "Kinds: what is said against what is there"

KINDS_DIR="$TMPDIR_TEST/kinds"
mkdir -p "$KINDS_DIR"

# kinds_watch FILE [wrong]: run it watched. Leaves NAME.out, NAME.said, NAME.rc.
kinds_watch() {
    local base="$KINDS_DIR/$(basename "$1" .omg)"
    if ! "$KINDS_DIR/watch" "$1" "$base.omgb" tests/kinds/helper.omg ${2:-} >"$base.said" 2>&1; then
        echo "KINDS: cannot be watched: $(tail -n 1 "$base.said")" >"$base.out"
        return
    fi
    (cd "$KINDS_DIR/place" && "$OMG_NATIVE" --vm "$base.omgb") >"$base.out" 2>&1 </dev/null
}

if "$OMG_NATIVE" --build tests/kinds/watch.omg "$KINDS_DIR/watch" >"$KINDS_DIR/build.log" 2>&1; then
    pass "the watcher builds"
    # Four at a time. A call behind each instruction makes deep_values and
    # stdlib_long, which go through millions of them, take minutes.
    corpus_place "$KINDS_DIR/place"
    for kinds_file in tests/conformance/*.omg; do
        case $(basename "$kinds_file") in deep_values.omg | stdlib_long.omg) continue ;; esac
        while [ "$(jobs -rp | wc -l)" -ge 4 ]; do wait_for_one; done
        kinds_watch "$kinds_file" &
    done
    wait
    kinds_wrong=$(grep -a -m 3 '^KINDS:' "$KINDS_DIR"/*.out | sed 's|.*/||' | head -n 20)
    assert_eq "nothing wrong is said of the programs in tests/conformance" "" "$kinds_wrong"
    kinds_part=$(cat "$KINDS_DIR"/*.said | awk '{said += $1; all += $3} END {print (all > 0 && said * 2 > all) ? "yes" : "only of " said " in " all}')
    assert_eq "something is said of more than half of what leaves a value" "yes" "$kinds_part"
    kinds_watch tests/conformance/sure_kinds.omg wrong
    kinds_wrong=$(grep -a -c '^KINDS:' "$KINDS_DIR/sure_kinds.out")
    assert_eq "a wrong word is noticed" "yes" "$([ "$kinds_wrong" -gt 0 ] && echo yes)"
else
    fail "the watcher builds" "$(tail -n 5 "$KINDS_DIR/build.log")"
fi
