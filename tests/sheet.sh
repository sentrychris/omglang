#!/bin/bash
# The spreadsheet: tools/sheet and its window, tools/apps/sheets.
#
# tests/sheet/ does the testing: formulas against the answers of LibreOffice
# and Python, what people do with a book, files, and the window with the keys
# and the mouse of a user but no screen (tests/sheet/README.md). After that
# the program as a command, from one kind of file to another.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

SH_W="$TMPDIR_TEST/sheet"
mkdir -p "$SH_W"

section "Spreadsheet (tools/sheet, tools/apps/sheets)"

# Only the fonts that come with OMG, and nobody's own language, scale or
# theme. HOME is a folder of the test, so that nothing can get beside it.
sh_clean() { env -u OMG_SCALE -u OMG_THEME HOME="$SH_W" OMG_LANGUAGE=en OMG_FONTS="$REPO_ROOT/tools/draw/fonts" "$@" 2>&1 | tr -d '\r'; }

# sh_test NAME: build tests/sheet/NAME_test.omg and run it. They need nothing of one another.
sh_test() {
    local name=$1 what out summary
    case "$name" in
        sheet) what="formulas, formats of numbers and dates" ;;
        book) what="typing, copying, moving, sorting, finding, undoing" ;;
        files) what="files there and back, those of others, damaged ones" ;;
        rules) what="looks that depend on values" ;;
        window) what="the window, every item of its menus, a random user" ;;
    esac
    mkdir -p "$SH_W/$name"
    if ! build_for_test "tests/sheet/${name}_test.omg" "$SH_W/${name}_test" > "$SH_W/$name.log" 2>&1; then
        fail "$what" "$(tail -n 5 "$SH_W/$name.log")"
        return
    fi
    case "$name" in
        files | rules) out=$(sh_clean "$SH_W/${name}_test" "$SH_W/$name") ;;
        window) out=$(sh_clean "$SH_W/window_test" "$SH_W/window" $QUICK) ;;
        *) out=$(sh_clean "$SH_W/${name}_test") ;;
    esac
    summary=$(printf '%s\n' "$out" | sed -n 's/^PASS \[sheet.*\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
    if [ -n "$summary" ]; then
        pass "$what: $summary checks"
    else
        fail "$what" "$(printf '%s\n' "$out" | tail -n 25)"
    fi
}
# The formulas come to the same without machine code.
sh_other() {
    local way=$1 out
    if [ "$way" = node ]; then
        "$OMG_NATIVE" --emit-js tests/sheet/sheet_test.omg "$SH_W/formulas.js" > /dev/null 2>&1
        out=$(sh_clean node "$SH_W/formulas.js" "$SH_W/$way" | tail -n 1)
    else
        out=$(sh_clean "$OMG_NATIVE" --vm tests/sheet/sheet_test.omg "$SH_W/$way" | tail -n 1)
    fi
    case "$out" in
        PASS*) pass "formulas: $way" ;;
        *) fail "formulas: $way" "$out" ;;
    esac
}
mkdir -p "$SH_W/vm" "$SH_W/node"
SH_WAYS="vm"
if command -v node >/dev/null 2>&1; then SH_WAYS="vm node"; fi

side_by_side sh_test sheet book rules files window
side_by_side sh_other $SH_WAYS

# The program as a command: from one kind of file to another.
if build_for_test tools/apps/sheets/sheets.omg "$SH_W/omg-sheets" >/dev/null 2>&1; then
    pass "omg-sheets builds"
else
    fail "omg-sheets builds"
fi
sh_run() { sh_clean "$SH_W/omg-sheets" "$@"; }
printf 'name;pieces;price\ntea;3;2,5\n"cake; sliced";2;4\n' > "$SH_W/shop.csv"
sh_run "$SH_W/shop.csv" --to "$SH_W/shop.xlsx"
sh_run "$SH_W/shop.xlsx" --to "$SH_W/shop.ods"
sh_run "$SH_W/shop.ods" --to "$SH_W/last.csv"
assert_eq "a .csv file becomes .xlsx, then .ods, then .csv again" $'name,pieces,price\ntea,3,2.5\ncake; sliced,2,4' "$(tr -d '\r' < "$SH_W/last.csv")"
sh_run "$SH_W/shop.ods" --to "$SH_W/shop.pdf"
assert_eq "... and pages that can be read as text" "name pieces price tea 3 2.5 cake; sliced 2 4" \
    "$(sh_clean "$OMG_NATIVE" tools/unix/pdftotext.omg "$SH_W/shop.pdf" - | tr -s ' \t\n\f' ' ' | sed 's/ $//')"
printf 'not a table' > "$SH_W/broken.ods"
printf 'PK\003\004 and no more' > "$SH_W/broken.xlsx"
sh_said=$(sh_run "$SH_W/broken.xlsx" --to "$SH_W/never.csv")
if [ ! -e "$SH_W/never.csv" ] && [[ "$sh_said" == "omg-sheets: "*"damaged"* ]]; then
    pass "a broken file is told, and nothing is written"
else
    fail "a broken file is told, and nothing is written" "$sh_said"
fi

# The program with its window: does it open it, and stay?
sh_window() {
    local pid out
    HOME="$SH_W" OMG_SHEETS_STATE="$SH_W/state" OMG_FONTS=tools/draw/fonts "$SH_W/omg-sheets" "$SH_W/shop.xlsx" > "$SH_W/out.txt" 2>&1 &
    pid=$!
    sleep 2
    out=$(kill -0 $pid 2>/dev/null && echo running; cat "$SH_W/out.txt")
    assert_eq "omg-sheets opens a window and goes on" "running" "$out"
    kill $pid 2>/dev/null
    wait $pid 2>/dev/null
}
with_display sh_window
