#!/bin/bash
# The manual: the pages of the standard library in docs/std are what the comments in
# std/ say, every example in those comments gives what stands behind it, and the programs
# in the guide run and print what its pages say. tools/doc does all of it.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "The manual (docs/std, docs/guide)"

MANUAL_W="$TMPDIR_TEST/manual"
mkdir -p "$MANUAL_W"
manual_doc() { "$OMG_NATIVE" tools/doc/omg-doc.omg "$@" 2>&1; }

manual_std=$(ls std/*.omg)
# std/ffi needs machine code or C.
manual_others=$(printf '%s\n' $manual_std | grep -vxF std/ffi.omg)
# Their commands are for a shell of Unix.
manual_pages=$(ls docs/guide/*.md)

manual_check() {
    if "$@" > "$MANUAL_W/$1" 2>&1; then echo ok > "$MANUAL_W/$1.ended"; fi
}

pages_are_made() { manual_doc --is-made docs/std --contents tools/doc/std.toml $manual_std; }
examples_native() { manual_doc --test $manual_std; }
examples_vm() { manual_doc --with "$OMG_NATIVE --vm" --test $manual_others; }
guide_native() { manual_doc --test $manual_pages; }
guide_vm() { manual_doc --with "$OMG_NATIVE --vm" --test $manual_pages; }

# As JavaScript, a program for each module, in a folder of its own.
examples_js() {
    local file name code=0
    mkdir -p "$MANUAL_W/js"
    manual_doc --programs "$MANUAL_W/js" $manual_others > /dev/null || return 1
    for file in $manual_others; do
        name=$(basename "$file" .omg)
        mkdir -p "$MANUAL_W/js/$name"
        "$OMG_NATIVE" --emit-js "$MANUAL_W/js/${name}_examples.omg" "$MANUAL_W/js/$name.js" || { code=1; continue; }
        (cd "$MANUAL_W/js/$name" && TMPDIR="$MANUAL_W/js/$name" node "../$name.js" "$file" .) || code=1
    done
    return $code
}

manual_says() {
    case "$1" in
        pages_are_made) echo "docs/std is what the comments in std/ say" ;;
        examples_native) echo "the examples in std/ give what they say" ;;
        examples_vm) echo "the examples in std/, on the interpreter" ;;
        examples_js) echo "the examples in std/, as JavaScript" ;;
        guide_native) echo "the programs of the guide do what it says" ;;
        guide_vm) echo "the programs of the guide, on the interpreter" ;;
    esac
}
manual_checks="pages_are_made examples_native examples_vm"
if command -v node > /dev/null 2>&1; then manual_checks="$manual_checks examples_js"; fi
if [ -z "$OMG_WINDOWS" ]; then manual_checks="$manual_checks guide_native guide_vm"; fi

for check in $manual_checks; do manual_check "$check" & done
wait
for check in $manual_checks; do
    if [ -f "$MANUAL_W/$check.ended" ]; then
        pass "$(manual_says "$check")"
    else
        fail "$(manual_says "$check")" "$(tail -n 40 "$MANUAL_W/$check")"
    fi
done
