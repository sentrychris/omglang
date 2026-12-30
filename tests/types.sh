#!/bin/bash
# Types that are written in a program, and what `omg --check` finds out
# about kinds of values without running it (src/types.omg, src/flow.omg),
# about what will go away (src/outdated.omg) and about lines that do nothing (src/idle.omg).
# What a type does while a program runs is in tests/conformance/types.omg.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"
source tests/conformance/check.sh

section "Types: omg --check"

# types_marks PROGRAM FILES: each line that is marked in one of them is
# reported, in the words beside it, and no other line.
types_marks() {
    local said want="" file
    said=$("$OMG_NATIVE" --check "tests/types/$1" 2>&1 | tr -d '\r' \
        | sed 's/^File ".*[\/]\([a-z]*\)\.omg", line \([0-9]*\): /\1 \2 /' | sort -u)
    for file in ${2//.omg/}; do
        want+=$(tr -d '\r' < "tests/types/$file.omg" | grep -n '    # ' | grep -v '# nothing: ' \
            | sed "s/^\([0-9]*\):.*    # /$file \1 /")$'\n'
    done
    assert_eq "every mistake in tests/types/$1, and nothing else" "$(printf '%s' "$want" | sort -u)" "$said"
}
types_marks wrong.omg wrong.omg
types_marks flow.omg "flow.omg garage.omg"
types_marks ties.omg "ties.omg"
types_marks right.omg right.omg
types_marks operators.omg operators.omg
types_marks generators.omg generators.omg
types_marks names.omg names.omg
types_marks copies.omg copies.omg
types_marks lists.omg lists.omg
types_marks shapes.omg shapes.omg
types_marks late.omg late.omg
"$OMG_NATIVE" --check tests/types/wrong.omg >/dev/null 2>&1
assert_eq "a wrong type makes --check fail" 1 $?
types_marks outdated.omg outdated.omg
"$OMG_NATIVE" --check tests/types/outdated.omg >/dev/null 2>&1
assert_eq "what is outdated does not" 0 $?
types_marks idle.omg idle.omg
"$OMG_NATIVE" --check tests/types/idle.omg >/dev/null 2>&1
assert_eq "nor do lines that do nothing" 0 $?
assert_eq "the library has all the procs that change nothing" "" \
    "$("$OMG_NATIVE" tests/types/idle_names.omg 2>&1 | tr -d '\r')"

# Real programs are right, so there is nothing to say about them. Those of the
# tests use the rest of tools/ with other values than the programs do; the ones in
# tests/process ask the system for what is wrong on purpose.
types_work="$TMPDIR_TEST/check"
for types_file in src/omg.omg tools/browser/browser.omg std/*.omg std/tls/*.omg examples/*.omg tests/*/*_test.omg \
    $(find tools -name '*.omg' -not -path 'tools/os/kernel/*' -exec grep -lE '^main\(' {} +); do
    case "$types_file" in tests/process/*) continue ;; esac
    printf '%s\t%s\t--check\t%s\n' "$types_work/${types_file//\//-}" "$OMG_NATIVE" "$types_file"
done > "$types_work.list"
run_many "$types_work.list"
types_said=""
for types_file in "$types_work"/*; do
    run_of "$types_file"
    conf_text types_one "$types_file/out"
    conf_text types_more "$types_file/err"
    [ "$CONF_RC" = 0 ] && [ -z "$types_one$types_more" ] || types_said="$types_said${types_file##*/} ends with $CONF_RC: ${types_one:0:300}${types_more:0:300}"$'\n'
done
assert_eq "nothing about the programs in this repository" "" "$types_said"

section "Types: the tables behind it"

# What operators and builtins take, against what they do take.
types_tables="tests/types/tables.omg"
types_answer="tables: 1642 compared, 0 wrong"
assert_eq "as machine code" "$types_answer" "$("$OMG_NATIVE" $types_tables README.md 2>&1 | tr -d '\r')"
assert_eq "on the VM" "$types_answer" "$("$OMG_NATIVE" --vm $types_tables README.md 2>&1 | tr -d '\r')"
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js $types_tables "$TMPDIR_TEST/tables.js" >/dev/null
    assert_eq "as JavaScript" "$types_answer" "$(node "$TMPDIR_TEST/tables.js" README.md 2>&1 | tr -d '\r')"
fi

section "Types: tail calls"

# A call in a `return` is still a tail call where the result cannot be of
# another type, and is none where it has to be tested.
cat > "$TMPDIR_TEST/tail.omg" <<'EOF'
;;;omg
proc count(n: Int, so_far: Int): Int {
    if n == 0 {
        return so_far
    }
    return count(n - 1, so_far + 1)
}
proc text(n) {
    return n > 0 ? n : "none"
}
proc number(n): Int {
    return text(n)
}
emit count(200000, 0)
emit number(3)
try {
    emit number(0)
} except err {
    emit err
}
EOF
types_want="200000
3
TypeError: the result of number() must be Int, not String"
assert_eq "as machine code" "$types_want" "$("$OMG_NATIVE" "$TMPDIR_TEST/tail.omg" 2>&1 | tr -d '\r')"
assert_eq "on the VM" "$types_want" "$("$OMG_NATIVE" --vm "$TMPDIR_TEST/tail.omg" 2>&1 | tr -d '\r')"
