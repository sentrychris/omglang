#!/bin/bash
# Values that hold each other (rt_collect in x64/core.omg, omg_collect in
# omg_rt.h). That they are freed, and that nothing else is: for the second
# the language's tests run with runtimes that search all the time instead of
# seldom, and end the program when a count turns out to be too small. Through
# C it is a few of them; tests/sanitize.sh has them all.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"
source tests/conformance/check.sh

CYC="tests/regression/cycle_memory.omg"
CYC_WEBS="tests/regression/webs_of_values.omg"
CYC_STANDING="tests/regression/standing_memory.omg"
CYC_W="$TMPDIR_TEST/cycles"
mkdir -p "$CYC_W"

section "Values that hold each other are freed"
cyc_shapes="tree button counter even_odd lists local_class ring window thrown waited"
cyc_freed="$(printf '%s: freed\n' $cyc_shapes)"$'\n[]'
cyc_run() {
    local label="$1"
    shift
    assert_eq "$label" "$cyc_freed" "$("$@" 2>&1 | tr -d '\r')"
}
"$OMG_NATIVE" --build "$CYC" "$CYC_W/built" >/dev/null 2>&1
cyc_run "in a built program" "$CYC_W/built"
cyc_run "on the VM" "$OMG_NATIVE" --vm "$CYC" 15000
if [ -n "$(omg_c_compiler)" ] && [ "$(omg_default_target)" != c ]; then
    "$OMG_NATIVE" --build "$CYC" "$CYC_W/through_c" --target c >/dev/null 2>&1
    cyc_run "through C" "$CYC_W/through_c"
fi

cyc_standing="standing inside failed told_to_end values own owner group_of_waiting at_once"
for cyc_target in $(omg_default_target) c; do
    [ "$cyc_target" != c ] || [ -n "$(omg_c_compiler)" ] || continue
    "$OMG_NATIVE" --build "$CYC_STANDING" "$CYC_W/standing_$cyc_target" --target "$cyc_target" >/dev/null 2>&1
    assert_eq "and what coroutines hold ($cyc_target)" "$(printf '%s: freed\n' $cyc_standing)"$'\n[]' \
        "$("$CYC_W/standing_$cyc_target" 2>&1 | tr -d '\r')"
    [ "$(omg_default_target)" != c ] || break
done
assert_eq "and what coroutines hold (VM)" "$(printf '%s: freed\n' $cyc_standing)"$'\n[]' \
    "$("$OMG_NATIVE" --vm "$CYC_STANDING" 15000 2>&1 | tr -d '\r')"

cyc_webs="[416624, 1240, 5691]"
"$OMG_NATIVE" --build "$CYC_WEBS" "$CYC_W/webs" >/dev/null 2>&1
assert_eq "webs of 400,000 values that change at random stay whole" "$cyc_webs" \
    "$("$CYC_W/webs" 3 1000000 2>&1 | tr -d '\r')"

# Closures so large that their pages are larger than others.
cyc_large() {
    local k
    echo "proc make(i) {"
    for k in $(seq 1 600); do echo "    alloc v$k := i + $k"; done
    echo "    alloc me := none"
    echo "    proc sum() { alloc all := me == none ? 1 : 0"
    for k in $(seq 1 600); do echo "        all := all + v$k"; done
    echo "        return all }"
    echo "    me := sum"
    echo "    return sum"
    echo "}"
    echo "alloc some := list_repeat(none, 7)"
    echo "for i in 0..400 {"
    echo "    some[i % 7] := [make(i), i]"
    echo "    for one in some { if one != none { facts one[0]() == 600 * one[1] + 180300 } }"
    echo "}"
    echo "emit length(some)"
}
cyc_large > "$CYC_W/large.omg"

section "Nothing else is, with a search at every seventh chance"

# cyc_agrees LABEL FILES RUN...: `RUN... FILE` prints what it should for the shapes above, and what
# `cyc_work FOLDER FILE` has as commands (tests/run_many.omg) does so for these of the language's tests. deep_values has
# lists that are 500,000 deep, and going through them so often takes too long.
cyc_agrees() {
    local label="$1" files="" file name all
    all=$(mktemp -d "$CYC_W/all.XXXXXX")
    for file in $2; do
        [ -f "${file%.omg}.expected" ] && [ "$file" != tests/conformance/deep_values.omg ] || continue
        files="$files $file" name=${file##*/}
        cyc_work "$all/${name%.omg}" "$file"
    done > "$all.list"
    shift 2
    run_many "$all.list" "$CYC_W/place"
    # shellcheck disable=SC2086
    assert_eq "$label: $(echo $files | wc -w | tr -d ' ') of the language's tests" "" "$(not_as_expected "$all" $files)"
    assert_eq "$label: each shape" "$(printf '%s\n' $cyc_shapes)"$'\n[]' "$("$@" "$CYC" 30 2>&1 | tr -d '\r')"
    assert_eq "$label: large closures" 7 "$("$@" "$CYC_W/large.omg" 2>&1 | tr -d '\r')"
    assert_eq "$label: webs that change at random" "[8314, 215, 1537]" "$("$@" "$CYC_WEBS" 1 20000 2>&1 | tr -d '\r')"
}

corpus_place "$CYC_W/place"
CYC_T=$'\t' CYC_EXE="${OMG_WINDOWS:+.exe}"
if [ "$(omg_default_target)" != c ]; then
    # A toolchain whose programs have such a runtime, and omg itself too.
    mkdir -p "$CYC_W/often/bin"
    cp "$OMG_NATIVE" "$CYC_W/often/bin/"
    cp -r "${OMG_NATIVE%/*}/x64" "${OMG_NATIVE%/*}/std" "$CYC_W/often/bin/"
    cyc_core="$CYC_W/often/bin/x64/core.omg"
    awk '
        /^    if rt_cycles_due \{$/ {
            print "    rt_chances := rt_chances + 1"
            print "    if rt_chances % 7 == 0 {"
            print "        rt_cycles_due := 1 + rt_chances // 7 % 3"
            n++; next
        }
        # Every other page is old after its first search, however much of it is
        # in use, and pages become old without a search as well.
        /^    return spare < NODE_PAGE >> 3$/ { print "    return (page >> 14) & 1"; n++; next }
        /^alloc AGE_OLD := 2$/ { print "alloc AGE_OLD := 1"; n++; next }
        /^alloc NODE_FIRST := / { print "alloc NODE_FIRST := 40000"; n++; next }
        /^    if rt_miscounted \{$/ { print; print "        os_die(\"a count is too small\\n\")"; next }
        /^alloc rt_miscounted := 0$/ { print "alloc rt_chances := 0" }
        { print }
        END { exit n < 8 }
    ' "${OMG_NATIVE%/*}/x64/core.omg" > "$cyc_core"
    assert_eq "the runtime has the places that this looks for" 0 $?
    cyc_omg="$CYC_W/often/bin/$(basename "$OMG_NATIVE")"
    cyc_built() {
        local file="$1"
        shift
        "$cyc_omg" --build "$file" "$CYC_W/one" >/dev/null 2>&1 && (cd "$CYC_W/place" && "$CYC_W/one" "$@")
    }
    cyc_work() { echo "$1$CYC_T$cyc_omg$CYC_T--build$CYC_T$2$CYC_T$1/one$CYC_EXE$CYC_T;$CYC_T$1/one$CYC_EXE"; }
    cyc_agrees "machine code" "$(echo tests/conformance/*.omg)" cyc_built
    assert_eq "machine code: what coroutines hold" "$(printf '%s\n' $cyc_standing)"$'\n[]' \
        "$(cyc_built "$REPO_ROOT/$CYC_STANDING" 30 2>&1 | tr -d '\r')"
fi

if [ -n "$(omg_c_compiler)" ]; then
    cyc_through_c() {
        local file="$1"
        shift
        "$OMG_NATIVE" --emit-c "$file" "$CYC_W/one.c" >/dev/null 2>&1 &&
            "$(omg_c_compiler)" $QUICK_C_FLAGS -w -DOMG_SEARCH_EVERY=7 "$CYC_W/one.c" -o "$CYC_W/one_c" $CYC_LIBS && "$CYC_W/one_c" "$@"
    }
    CYC_LIBS="-lm -ldl"
    [ -n "$OMG_WINDOWS" ] && CYC_LIBS="-static -lm -lws2_32"
    cyc_work() {
        local cc
        cc="$(omg_c_compiler)$CYC_T${QUICK_C_FLAGS// /$CYC_T}$CYC_T-w$CYC_T-DOMG_SEARCH_EVERY=7$CYC_T$1/one.c$CYC_T-o$CYC_T$1/one$CYC_EXE$CYC_T${CYC_LIBS// /$CYC_T}"
        echo "$1$CYC_T$OMG_NATIVE$CYC_T--emit-c$CYC_T$2$CYC_T$1/one.c$CYC_T;$CYC_T$cc$CYC_T;$CYC_T$1/one$CYC_EXE"
    }
    cyc_agrees "through C" "$(echo tests/conformance/{closures,class,oop}*.omg)" cyc_through_c
fi
