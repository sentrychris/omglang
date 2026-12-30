#!/bin/bash
# Does the runtime of machine code look after its memory? The language's tests
# run with one that notes what it hands out and gets back (memory/checked.omg),
# and so does the compiler: `omg` is built with that runtime as well.
# tests/sanitize.sh is the same for the runtime in C.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

if [ "$(omg_default_target)" = c ]; then
    echo "  (skipped: --build goes through C here)"
    return 0 2>/dev/null || exit 0
fi

cd "$REPO_ROOT"
MEM_W="$TMPDIR_TEST/memory"
MEM_EXE="$(basename "$OMG_NATIVE")"

# mem_toolchain DIR: one whose programs look after their memory.
mem_toolchain() {
    mkdir -p "$1"
    cp "$OMG_NATIVE" "$1/$MEM_EXE"
    cp -r "${OMG_NATIVE%/*}/x64" "${OMG_NATIVE%/*}/std" "$1/"
    bash tests/memory/apply.sh "$1/x64"
}

section "What the runtime sees when it does something wrong"
cat > "$TMPDIR_TEST/mem_small.omg" <<'OMG'
proc last(items) { return items[length(items) - 1] }
alloc one := ["a" + args[0], [2, 2.5]]
alloc two := one + [{k: to_bytes([1, 2]), l: one}]
one := none
two := two[1:]
emit length(last(two))
two := none
OMG
# mem_wrong LABEL FROM TO WHAT: the runtime with FROM, which is there once or
# more, replaced by TO once. Its program says "memory: WHAT".
mem_wrong() {
    local dir="$MEM_W/wrong" said
    rm -f "$dir/x64/core.omg"
    awk -v from="$2" -v to="$3" '
        !done && (at = index($0, from)) { $0 = substr($0, 1, at - 1) to substr($0, at + length(from)); done = 1 }
        { print }
        END { exit !done }
    ' "$MEM_W/right/x64/core.omg" > "$dir/x64/core.omg" || { fail "$1" "the runtime has no such place: $2"; return; }
    "$dir/$MEM_EXE" --build "$TMPDIR_TEST/mem_small.omg" "$dir/small" >/dev/null 2>&1
    said="$("$dir/small" 2>&1 | tr -d '\r' | sed -n 's/^memory: \(.*\), at [0-9-]*$/\1/p')"
    assert_eq "$1" "$4" "$said"
}
mem_toolchain "$MEM_W/right"
cp -r "$MEM_W/right" "$MEM_W/wrong"
"$MEM_W/right/$MEM_EXE" --build "$TMPDIR_TEST/mem_small.omg" "$MEM_W/right/small" >/dev/null 2>&1
assert_eq "nothing, when it does not" 2 "$("$MEM_W/right/small" 2>&1 | tr -d '\r')"
mem_wrong "a block that is freed twice" \
    "rt_free(items, cap * 16)" "rt_free(items, cap * 16) rt_free(items, cap * 16)" "a block is freed twice"
mem_wrong "one that is freed with another size" \
    "rt_entries_free(entries, cap)" "rt_entries_free(entries, cap + 1)" "a block is freed with another size than it has"
mem_wrong "one that is written to after it was freed" \
    "rt_free(v, L_SIZE)" "rt_free(v, L_SIZE) __poke64(v + 8, 0)" "a block was written to after it was freed"
mem_wrong "something that is written behind the end of one" \
    "(nbytes & -8), 0)" "(nbytes & -8) + 16, 0)" "something was written behind the end of a block"
mem_wrong "a list that is written to after it was freed" \
    "rt_node_free(rt_bins + BIN_LIST, v)" "rt_node_free(rt_bins + BIN_LIST, v) __poke64(v, 0)" \
    "a list, dict, closure or cell was written to after it was freed"
mem_wrong "a value that is held and not counted" \
    "            __poke64(v, __peek64(v) + 1)" "            __poke64(v, __peek64(v) + 0)" "a value is held that was freed"
mem_wrong "a value that is counted and not held" \
    "rt_drop_held(t, __peek64(it))" "rt_drop(0, 0)" "nobody holds this value, and it is still there"

section "The language's tests look after their memory"
mem_one() {
    local file="$1" want="${1%.omg}.expected" name dir
    name="$(basename "$file" .omg)"
    dir="$MEM_W/one/$name"
    [ -f "$want" ] || return 0
    mkdir -p "$dir"
    "$MEM_W/right/$MEM_EXE" --build "$file" "$dir/built" >/dev/null 2>&1
    (cd "$MEM_W/place" && "$dir/built") > "$dir/out" 2>&1 </dev/null
    tr -d '\r' < "$dir/out" | cmp -s - "$want" ||
        { echo "$name: $(grep -a -B1 '^memory: ' "$dir/out" | head -c 300 | tr '\n' ' ')"; }
    rm -f "$dir/built" "$dir/built.exe"
}
export -f mem_one
export MEM_W MEM_EXE
corpus_place "$MEM_W/place"
mem_bad="$(ls tests/conformance/*.omg | xargs -P "${OMG_TEST_JOBS:-$(nproc 2>/dev/null || echo 4)}" -I{} bash -c 'mem_one {}')"
assert_eq "$(ls tests/conformance/*.expected | wc -l | tr -d ' ') programs of the language's tests, built" "" "$mem_bad"

mkdir -p "$MEM_W/one"
"$MEM_W/right/$MEM_EXE" --build tests/regression/webs_of_values.omg "$MEM_W/one/webs" >/dev/null 2>&1
assert_eq "and values that hold each other, changed at random" "[208510, 759, 3414]" \
    "$("$MEM_W/one/webs" 4 500000 2>&1 | tr -d '\r')"
"$MEM_W/right/$MEM_EXE" --build tests/regression/random_objects.omg "$MEM_W/one/objects" >/dev/null 2>&1
assert_eq "and objects and classes" "[47919, 1014, 60]" "$("$MEM_W/one/objects" 5 100000 2>&1 | tr -d '\r')"

# A search for values that hold each other goes on in small steps while the program runs.
# Here one is done at each single place where it may be, and all values are looked at
# after it (memory/often.awk).
section "With a step of a search at every place where one can be"
mem_often() {
    mkdir -p "$1"
    cp "$OMG_NATIVE" "$1/$MEM_EXE"
    cp -r "${OMG_NATIVE%/*}/x64" "${OMG_NATIVE%/*}/std" "$1/"
    awk -v every=1 -f tests/memory/often.awk "${OMG_NATIVE%/*}/x64/core.omg" > "$1/x64/core.omg" || return 1
    bash tests/memory/apply.sh "$1/x64"
}
mem_often "$MEM_W/often"
assert_eq "the runtime has the places that this looks for" 0 $?
# mem_webs FILE SEED STEPS: what it prints there.
mem_webs() {
    [ -x "$MEM_W/one/often_$1" ] ||
        "$MEM_W/often/$MEM_EXE" --build "tests/regression/$1.omg" "$MEM_W/one/often_$1" >/dev/null 2>&1
    "$MEM_W/one/often_$1" "${@:2}" 2>&1 | tr -d '\r' | tail -1
}
assert_eq "values that hold each other, changed at random" "[2538, 210, 472]" "$(mem_webs webs_of_values 1 6000)"
assert_eq "coroutines among them, which go on in between" "[1450, 43]" "$(mem_webs standing_webs 1 4000)"
assert_eq "each shape" "[]" "$(mem_webs cycle_memory 30)"
assert_eq "each shape with coroutines" "[]" "$(mem_webs standing_memory 30)"
# And is a search noticed that frees what is still in use?
awk '/^        if more != 0 \{$/ { print "        if more < 0 {"; n++; next } { print } END { exit n != 1 }' \
    "$MEM_W/often/x64/core.omg" > "$MEM_W/wrong_core.omg"
assert_eq "the test of a group is where this looks for it" 0 $?
mv "$MEM_W/wrong_core.omg" "$MEM_W/often/x64/core.omg"
rm -f "$MEM_W/one/often_"*
assert_eq "a search that does not test is noticed" "a value is held that was freed" \
    "$("$MEM_W/often/$MEM_EXE" --build tests/regression/webs_of_values.omg "$MEM_W/one/often" >/dev/null 2>&1
        "$MEM_W/one/often" 1 6000 2>&1 | tr -d '\r' | sed -n 's/^memory: \(.*\), at [0-9-]*$/\1/p')"

if [ "$(uname -s)" = Linux ]; then
    # The program keeps a block of 40 million bytes for the next one of that size. Under
    # a limit of 140 million there is only room for the last one when that goes back.
    section "What a program keeps goes back before memory is short"
    cat > "$TMPDIR_TEST/mem_limit.omg" <<'OMG'
for i in 0..6 {
    alloc x := bytes_repeat(i, 40000000)
    x := none
}
alloc last := bytes_repeat(2, 100000000)
emit length(last)
OMG
    "$OMG_NATIVE" --build "$TMPDIR_TEST/mem_limit.omg" "$MEM_W/one/limit" >/dev/null 2>&1
    assert_eq "one of 100 million bytes after some of 40 million" 100000000 "$( (ulimit -v 140000; "$MEM_W/one/limit") 2>&1)"
fi

section "The compiler looks after its memory"
mkdir -p "$MEM_W/omg"
cp -r "$MEM_W/right/x64" "$MEM_W/right/std" "$MEM_W/omg/"
"$MEM_W/right/$MEM_EXE" --build src/omg.omg "$MEM_W/omg/$MEM_EXE" >/dev/null 2>&1
mem_own="$("$MEM_W/omg/$MEM_EXE" --compile src/omg.omg "$MEM_W/own.omgb" 2>&1 | tr -d '\r')"
"$OMG_NATIVE" --compile src/omg.omg "$MEM_W/want.omgb" >/dev/null 2>&1
assert_eq "it compiles itself" "" "$(printf '%s' "$mem_own" | grep '^memory: ')$(cmp "$MEM_W/own.omgb" "$MEM_W/want.omgb" 2>&1)"
mem_ways() {
    local file
    for file in basics closures oop errors modules default_values; do
        [ -f "tests/conformance/$file.omg" ] || continue
        "$MEM_W/omg/$MEM_EXE" "$@" "tests/conformance/$file.omg" 2>&1 </dev/null | tr -d '\r' |
            cmp -s - "tests/conformance/$file.expected" || echo "$file"
    done
}
assert_eq "it runs programs in its own process" "" "$(mem_ways)"
assert_eq "and on the VM" "" "$(mem_ways --vm)"
cp src/bytecode.omg "$MEM_W/laid_out.omg"
mem_shown="$("$MEM_W/omg/$MEM_EXE" --check tests/conformance/oop.omg 2>&1; "$MEM_W/omg/$MEM_EXE" --fmt "$MEM_W/laid_out.omg" 2>&1;
    "$MEM_W/omg/$MEM_EXE" --emit-c src/bytecode.omg "$MEM_W/x.c" 2>&1; "$MEM_W/omg/$MEM_EXE" --emit-js src/bytecode.omg "$MEM_W/x.js" 2>&1)"
assert_eq "it checks, lays out and translates programs" "" "$(printf '%s' "$mem_shown" | grep -a '^memory: ')"
