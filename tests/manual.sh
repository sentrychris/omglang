#!/bin/bash
# The manual: the pages of the standard library in docs/std are what the comments in
# std/ say, every example in those comments gives what stands behind it, and the programs
# in the guide and the manual run and print what the pages say. tools/doc does it.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "The manual (docs/std, docs/guide, the pages in docs/)"

MANUAL_W="$TMPDIR_TEST/manual"
mkdir -p "$MANUAL_W"
manual_doc() { "$OMG_NATIVE" tools/doc/omg-doc.omg "$@" 2>&1; }

manual_std=$(ls std/*.omg)
# std/ffi, and std/sqlite which is made of it, need machine code or C.
manual_others=$(printf '%s\n' $manual_std | grep -vxF -e std/ffi.omg -e std/sqlite.omg)
# Its examples start the commands of Unix, and JavaScript starts no programs.
manual_js=$(printf '%s\n' $manual_others | grep -vxF std/process.omg)
manual_here="$manual_std"
if [ -n "$OMG_WINDOWS" ]; then
    manual_here=$(printf '%s\n' $manual_std | grep -vxF std/process.omg)
    manual_others="$manual_js"
fi
# Their commands are for a shell of Unix.
manual_pages="$(ls docs/guide/*.md) README.md docs/01-quickstart.md docs/03-language-tour.md docs/04-pipeline.md
    docs/07-debugging.md docs/12-raw-mode.md docs/13-packages.md docs/built-in-functions.md
    docs/agents/language.md docs/agents/pitfalls.md docs/agents/writing-programs.md"

manual_check() {
    if "$@" > "$MANUAL_W/$1" 2>&1; then echo ok > "$MANUAL_W/$1.ended"; fi
}

pages_are_made() { manual_doc --is-made docs/std --contents tools/doc/std.toml $manual_std; }
examples_native() { manual_doc --test $manual_here; }
examples_vm() { manual_doc --with "$OMG_NATIVE --vm" --test $manual_others; }
pages_native() { manual_doc --test $manual_pages; }
pages_vm() { manual_doc --with "$OMG_NATIVE --vm" --test $manual_pages; }

# Every name in the compiler's list has a line in the page.
builtins_are_told() {
    local name code=0
    for name in $(sed -n '/^alloc cc_builtins := \[/,/^\]/p' src/compiler.omg | grep -o '"[a-z_0-9]*"' | tr -d '"'); do
        grep -q "\`$name[(\`]" docs/built-in-functions.md || { echo "docs/built-in-functions.md does not have $name"; code=1; }
    done
    return $code
}

# As JavaScript, a program for each module, in a folder of its own.
examples_js() {
    local file name code=0
    mkdir -p "$MANUAL_W/js"
    manual_doc --programs "$MANUAL_W/js" $manual_js > /dev/null || return 1
    for file in $manual_js; do
        name=$(basename "$file" .omg)
        mkdir -p "$MANUAL_W/js/$name"
        "$OMG_NATIVE" --emit-js "$MANUAL_W/js/${name}_examples.omg" "$MANUAL_W/js/$name.js" || { code=1; continue; }
        (cd "$MANUAL_W/js/$name" && TMPDIR="$MANUAL_W/js/$name" node "../$name.js" "$file" .) || code=1
    done
    return $code
}

# The programs in examples/ that somebody could use, with what they print in
# tests/fixtures/examples.expected. useful NAME COMMAND...: run all with this omg.
useful() {
    local work="$MANUAL_W/$1"
    shift
    mkdir -p "$work/files/deep"
    printf 'the same' > "$work/files/a.txt"
    printf 'the same' > "$work/files/deep/b.txt"
    printf 'the sama' > "$work/files/c.txt"
    printf 'water,el agua / agua\n' > "$work/words.csv"
    {
        "$@" examples/access_log.omg examples/data/access_log.txt --most 3
        "$@" examples/access_log.omg - --day 2026-12-28 --most 1 < examples/data/access_log.txt
        "$@" examples/access_log.omg nothing.txt
        "$@" examples/duplicates.omg "$work/files"
        "$@" examples/duplicates.omg "$work/files" --names "c*"
        "$@" examples/site.omg examples/data/site "$work/site" --name Bread
        cat "$work/site/index.html" "$work/site/loaf.html" "$work/site/trouble.html"
        printf 'wine\nAGUA\n' | "$@" examples/flashcards.omg "$work/words.csv"
        printf 'agua\n' | "$@" examples/flashcards.omg "$work/words.csv"
        "$@" examples/flashcards.omg "$work/words.csv" < /dev/null
        printf '{"Read": ["2026-12-28", "2026-12-27", "2026-12-25"], "Rest": []}' > "$work/habits.json"
        "$@" examples/habits.omg --file "$work/habits.json" --today 2026-12-29 --picture "$work/habits.png"
        od -An -c -j1 -N3 "$work/habits.png"
    } 2>&1 | tr -d '\r' | sed "s|$work|WORK|g" > "$work/out"
    diff tests/fixtures/examples.expected "$work/out"
}
useful_native() { useful useful-native "$OMG_NATIVE"; }
useful_vm() { useful useful-vm "$OMG_NATIVE" --vm; }

manual_says() {
    case "$1" in
        builtins_are_told) echo "every built-in function is in docs/built-in-functions.md" ;;
        pages_are_made) echo "docs/std is what the comments in std/ say" ;;
        examples_native) echo "the examples in std/ give what they say" ;;
        examples_vm) echo "the examples in std/, on the interpreter" ;;
        examples_js) echo "the examples in std/, as JavaScript" ;;
        pages_native) echo "the programs in the guide and the manual do what the pages say" ;;
        pages_vm) echo "the programs in the guide and the manual, on the interpreter" ;;
        useful_native) echo "the useful programs in examples/ do what they are for" ;;
        useful_vm) echo "the useful programs in examples/, on the interpreter" ;;
    esac
}
manual_checks="builtins_are_told pages_are_made examples_native examples_vm useful_native useful_vm"
if command -v node > /dev/null 2>&1; then manual_checks="$manual_checks examples_js"; fi
if [ -z "$OMG_WINDOWS" ]; then manual_checks="$manual_checks pages_native pages_vm"; fi

for check in $manual_checks; do manual_check "$check" & done
wait
for check in $manual_checks; do
    if [ -f "$MANUAL_W/$check.ended" ]; then
        pass "$(manual_says "$check")"
    else
        fail "$(manual_says "$check")" "$(tail -n 40 "$MANUAL_W/$check")"
    fi
done
