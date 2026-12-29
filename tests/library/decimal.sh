# std/decimal beside the module decimal of Python: what random.omg calculated, check.py calculates again.
# (decimal_test.omg does the same kinds of sums in every way to run a program.)

command -v python3 >/dev/null 2>&1 || { echo "  (decimal beside Python skipped: python3 is not installed)"; return; }

"$OMG_NATIVE" tests/library/decimal/random.omg 1 20000 > "$TMPDIR_TEST/lines" 2>&1
assert_eq "std/decimal calculates as Python does" "19932 lines, 0 wrong" \
    "$(python3 tests/library/decimal/check.py < "$TMPDIR_TEST/lines" 2>&1 | tr -d '\r')"
