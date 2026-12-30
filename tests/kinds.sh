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
    # stdlib_long, which go through millions of them, take minutes. Those of
    # the others that take longest begin.
    corpus_place "$KINDS_DIR/place"
    kinds_seen=" deep_values stdlib_long "
    kinds_long=(operators_errors bytes_shared stdlib_time copying stdlib_files int_edges large_lists dict_holes)
    for kinds_file in "${kinds_long[@]/#/tests/conformance/}" tests/conformance/*.omg; do
        kinds_file="${kinds_file%.omg}.omg"
        case "$kinds_seen" in *" $(basename "$kinds_file" .omg) "*) continue ;; esac
        [ -f "$kinds_file" ] || continue
        kinds_seen="$kinds_seen$(basename "$kinds_file" .omg) "
        while [ "$(jobs -rp | wc -l)" -ge 4 ]; do wait_for_one; done
        kinds_watch "$kinds_file" &
    done
    wait
    kinds_wrong=$(grep -a -m 3 '^KINDS:' "$KINDS_DIR"/*.said "$KINDS_DIR"/*.out | sed 's|.*/||' | head -n 20)
    assert_eq "nothing wrong is said of the programs in tests/conformance" "" "$kinds_wrong"
    kinds_part=$(cat "$KINDS_DIR"/*.said | awk '{said += $1; all += $3} END {print (all > 0 && said * 2 > all) ? "yes" : "only of " said " in " all}')
    assert_eq "something is said of more than half of what leaves a value" "yes" "$kinds_part"
    kinds_watch tests/conformance/sure_kinds.omg wrong
    kinds_wrong=$(grep -a -c '^KINDS:' "$KINDS_DIR/sure_kinds.out")
    assert_eq "a wrong word is noticed" "yes" "$([ "$kinds_wrong" -gt 0 ] && echo yes)"
else
    fail "the watcher builds" "$(tail -n 5 "$KINDS_DIR/build.log")"
fi

section "Kinds: questions for classes with operators"

# A class can say what `+` means (ADR 80), and then the program asks in front of every
# `+` if there is an object. Where kinds.omg sees that there is none, nobody asks.
# Prints how many questions there are in the proc of a program that has the parameter n.
asks_of() {
    "$OMG_NATIVE" --emit-js "$1" "$KINDS_DIR/asks.js" >/dev/null
    awk '/^function omg_p[0-9]*\(v_n\)/{inside = 1; seen = 1} inside && /omg_has_object\(/{n += 1} /^}/{inside = 0} END {print seen ? n + 0 : "no such proc"}' "$KINDS_DIR/asks.js"
}
cat > "$KINDS_DIR/asks.omg" <<'OMG'
;;;omg
class V {
    proc init(x) { self.x := x }
    proc __add__(o) { return V(self.x + o.x) }
    proc __eq__(o) { return self.x == o.x }
    proc __str__() { return "V" }
    proc __getitem__(i) { return self.x }
}
proc sum(n) {
    alloc all := [i * 2 for i in 0..n]
    alloc table := {a: 1.5}
    alloc text := ""
    alloc s := 0
    for i in 0..n {
        s := s + all[i] + table["a"]
        if all[i] == 4 { text := text + "x" + i }
    }
    emit text
    return s
}
emit sum(10)
OMG
assert_eq "no question among numbers, texts and lists of them" "0" "$(asks_of "$KINDS_DIR/asks.omg")"
sed -i.bak 's/alloc s := 0/alloc s := n > 100 ? V(1) : 0/' "$KINDS_DIR/asks.omg"
assert_eq "one for each sum that an object can be in" "2" "$(asks_of "$KINDS_DIR/asks.omg")"
# What a program without such a class becomes is not touched at all.
kinds_asks=$("$OMG_NATIVE" --disasm tests/conformance/oop.omg | grep -c 'HasObject\|__omg_op_\|__omg_method')
assert_eq "none in a program without a class with operators" "0" "$kinds_asks"
