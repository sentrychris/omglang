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

CYC="tests/regression/cycle_memory.omg"
CYC_W="$TMPDIR_TEST/cycles"
mkdir -p "$CYC_W"

section "Values that hold each other are freed"
cyc_shapes="tree button counter even_odd lists local_class ring window thrown"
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

section "Nothing else is, with a search at every seventh chance"

# cyc_agrees LABEL FILES RUN...: `RUN... FILE` prints what it should for
# these of the language's tests and for the shapes above. deep_values has
# lists that are 500,000 deep, and going through them so often takes too long.
cyc_agrees() {
    local label="$1" files="$2" file want bad="" n=0
    shift 2
    for file in $files; do
        want="${file%.omg}.expected"
        [ -f "$want" ] && [ "$file" != tests/conformance/deep_values.omg ] || continue
        n=$((n + 1))
        "$@" "$file" 2>&1 </dev/null | tr -d '\r' | cmp -s - "$want" || bad+=" $(basename "$file" .omg)"
    done
    assert_eq "$label: $n of the language's tests" "" "$bad"
    assert_eq "$label: each shape" "$(printf '%s\n' $cyc_shapes)"$'\n[]' "$("$@" "$CYC" 30 2>&1 | tr -d '\r')"
}

if [ "$(omg_default_target)" != c ]; then
    # A toolchain whose programs have such a runtime, and omg itself too.
    mkdir -p "$CYC_W/often/bin"
    cp "$OMG_NATIVE" "$CYC_W/often/bin/"
    cp -r "${OMG_NATIVE%/*}/x64" "${OMG_NATIVE%/*}/std" "$CYC_W/often/bin/"
    cyc_core="$CYC_W/often/bin/x64/core.omg"
    awk '
        /^    if rt_cycles_due \{$/ { print "    rt_chances := rt_chances + 1"; print "    if rt_chances % 7 == 0 {"; n++; next }
        /^    if rt_miscounted \{$/ { print; print "        os_die(\"a count is too small\\n\")"; next }
        /^alloc rt_miscounted := 0$/ { print "alloc rt_chances := 0" }
        { print }
        END { exit n < 5 }
    ' "${OMG_NATIVE%/*}/x64/core.omg" > "$cyc_core"
    assert_eq "the runtime has the places that this looks for" 0 $?
    cyc_omg="$CYC_W/often/bin/$(basename "$OMG_NATIVE")"
    cyc_built() {
        local file="$1"
        shift
        "$cyc_omg" --build "$file" "$CYC_W/one" >/dev/null 2>&1 && "$CYC_W/one" "$@"
    }
    cyc_agrees "machine code" "$(echo tests/conformance/*.omg)" cyc_built
fi

if [ -n "$(omg_c_compiler)" ]; then
    cyc_through_c() {
        local file="$1"
        shift
        "$OMG_NATIVE" --emit-c "$file" "$CYC_W/one.c" >/dev/null 2>&1 &&
            "$(omg_c_compiler)" -O0 -w -DOMG_SEARCH_EVERY=7 "$CYC_W/one.c" -o "$CYC_W/one_c" $CYC_LIBS && "$CYC_W/one_c" "$@"
    }
    CYC_LIBS="-lm -ldl"
    [ -n "$OMG_WINDOWS" ] && CYC_LIBS="-static -lm -lws2_32"
    cyc_agrees "through C" "$(echo tests/conformance/{closures,class,oop}*.omg)" cyc_through_c
fi
