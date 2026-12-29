#!/bin/bash
# The desktop in other languages, tools/lang.
#
#   lang_test.omg   looking up texts, numbers, dates and plurals (compared
#                   with what node says: expected.js), and windows that run
#                   from right to left
#   collect.omg     finds every text of the programs, and says what is
#                   missing or wrong in a translation
#   ui_test.omg     a user who presses anything, in Arabic and in Hebrew
#
# The shell of the desktop in another language is the script `language` of
# the suite desktop-shell.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

LA_W="$TMPDIR_TEST/lang"
mkdir -p "$LA_W/files"

section "The desktop in other languages (tools/lang)"

la() { env -u OMG_SCALE -u OMG_THEME OMG_LANGUAGES=tools/lang/data OMG_FONTS=tools/draw/fonts "$@" 2>&1 | tr -d '\r'; }

if build_for_test tests/lang/lang_test.omg "$LA_W/lang_test" >/dev/null 2>&1; then
    pass "the tests build"
else
    fail "the tests build"
fi
la_out=$(la "$LA_W/lang_test")
la_summary=$(printf '%s\n' "$la_out" | sed -n 's/^PASS \[lang\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$la_summary" ]; then
    pass "texts, numbers, dates, plurals and windows from right to left: $la_summary checks"
else
    fail "texts, numbers, dates, plurals and windows from right to left" "$(printf '%s\n' "$la_out" | tail -n 25)"
fi

# A new text has to be written into the files of all languages (see
# tools/lang/README.md): `omg tools/lang/collect.omg` puts it there.
la_out=$(la "$OMG_NATIVE" tools/lang/collect.omg --check)
la_left=$(printf '%s\n' "$la_out" | grep -vE '^[a-z]{2}(-Hant)?: ([0-9]+) of \2 texts$|^[0-9]+ texts$')
assert_eq "all texts are there in all languages, with their forms and gaps" "" "$la_left"
assert_eq "there are 18 of them, beside English" 18 "$(printf '%s\n' "$la_out" | grep -cE '^[a-z]{2}(-Hant)?: ')"

# Texts that the window shows as they are in the program: an f-string, or one that is given
# to a proc that says something, and that nobody looks up.
assert_eq "no window has texts that cannot be translated" "" "$(la "$OMG_NATIVE" tools/lang/collect.omg --loose)"
# ... and that this would be seen.
mkdir -p "$LA_W/seen/tools/apps/new"
cat > "$LA_W/seen/tools/apps/new/new.omg" <<'EOF'
;;;omg
import "../../ui/ui.omg" as ui
alloc win := ui.Window("New", 300, 200)
self.say(f"Saved as {name}")
self.say("The disk is full.")
self.say("This one is known.")      # say: "This one is known."
tell(f"cell {n}")
tell("ready")
ui.Label(f"{n} files")
ui.Label("A label")
EOF
la_out=$(cd "$LA_W/seen" && la "$OMG_NATIVE" "$REPO_ROOT/tools/lang/collect.omg" --loose | cut -d: -f2- )
assert_eq "one that has them is found" ' a window, and nothing beside it uses tools/lang/say.omg
9: f"{n} files"
4: f"Saved as {name}"
5: The disk is full.' "$la_out"

if build_for_test tests/ui/ui_test.omg "$LA_W/ui_test" >/dev/null 2>&1; then
    for la_code in ar he; do
        la_out=$(OMG_LANGUAGE=$la_code la "$LA_W/ui_test" "$LA_W/files" --random 7 400)
        case "$la_out" in
            *"PASS [ui]"*) pass "a random user from right to left: $la_code" ;;
            *) fail "a random user from right to left: $la_code" "$(printf '%s\n' "$la_out" | tail -n 15)" ;;
        esac
    done
else
    fail "a random user from right to left" "the test does not build"
fi
