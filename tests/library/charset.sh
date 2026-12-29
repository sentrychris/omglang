# std/charset beside the character sets of Python: every byte, every pair of bytes, every character that can be written, and
# random bytes with mistakes in them.

command -v python3 >/dev/null 2>&1 || { echo "  (charset beside Python skipped: python3 is not installed)"; return; }
"$OMG_NATIVE" --build tests/library/charset/tell.omg "$TMPDIR_TEST/tell" > "$TMPDIR_TEST/tell.log" 2>&1 || { fail "tests/library/charset/tell.omg is built" "$(cat "$TMPDIR_TEST/tell.log")"; return; }
assert_eq "std/charset and Python agree about 59 character sets" "59 sets, 0 wrong" "$(python3 -I tests/library/charset/beside.py "$TMPDIR_TEST/tell" "$TMPDIR_TEST" 2>&1 | tr -d '\r')"
