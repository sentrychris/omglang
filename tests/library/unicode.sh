#!/bin/bash
# std/unicode against node and Python: every character, and many texts made at random.
# UNICODE_DATA=FOLDER, where the test files of Unicode are (tests/library/unicode/official.omg
# says which and from where), goes through all of them as well.

unicode_dir="$REPO_ROOT/tests/library/unicode"
unicode_tmp="$TMPDIR_TEST/unicode_more"
mkdir -p "$unicode_tmp"

# Another version of Unicode has other characters.
if command -v node >/dev/null 2>&1 && [ "$(node -p 'process.versions.unicode')" = 17.0 ]; then
    node "$unicode_dir/theirs.js" letters > "$unicode_tmp/theirs"
    "$OMG_NATIVE" "$unicode_dir/against.omg" letters > "$unicode_tmp/ours" 2>&1
    if [ -s "$unicode_tmp/theirs" ] && cmp -s "$unicode_tmp/theirs" "$unicode_tmp/ours"; then
        pass "std/unicode, every character as in node"
    else
        fail "std/unicode, every character as in node" "$(diff "$unicode_tmp/theirs" "$unicode_tmp/ours" | head -n 12)"
    fi
    node "$unicode_dir/theirs.js" texts "${UNICODE_SEED:-1}" "${UNICODE_TEXTS:-20000}" > "$unicode_tmp/texts"
    unicode_said=$("$OMG_NATIVE" "$unicode_dir/against.omg" texts "$unicode_tmp/texts" 2>&1)
    case "$unicode_said" in
        [1-9]*" checks") pass "std/unicode, texts as in node ($unicode_said)" ;;
        *) fail "std/unicode, texts as in node" "$unicode_said" ;;
    esac
else
    echo "  (no node with Unicode 17.0: not compared with it)"
fi

if command -v python3 >/dev/null 2>&1; then
    "$OMG_NATIVE" "$unicode_dir/against.omg" more > "$unicode_tmp/more" 2>&1
    unicode_said=$(python3 "$unicode_dir/theirs.py" "$unicode_tmp/more" 2>&1)
    case "$unicode_said" in
        "all right: "[1-9]*) pass "std/unicode, every character as in Python (${unicode_said#all right: })" ;;
        *) fail "std/unicode, every character as in Python" "$unicode_said" ;;
    esac
fi

if [ -n "${UNICODE_DATA:-}" ]; then
    if unicode_said=$("$OMG_NATIVE" "$unicode_dir/official.omg" "$UNICODE_DATA" 2>&1); then
        pass "std/unicode, the test files of Unicode"
    else
        fail "std/unicode, the test files of Unicode" "$unicode_said"
    fi
fi
