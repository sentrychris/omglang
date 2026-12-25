# The scripts that CI leans on, and the test runner itself.

section "Which systems CI tests a change on (scripts/ci-systems.sh)"

ci_all='["ubuntu-latest", "macos-latest", "windows-latest"]'
ci_some='["ubuntu-latest", "windows-latest"]'
ci_systems() { printf '%s\n' "$@" | "$REPO_ROOT/scripts/ci-systems.sh"; }

assert_eq "pages alone do without macOS"      "$ci_some" "$(ci_systems README.md docs/adr/README.md)"
assert_eq "OMG OS alone does without macOS"   "$ci_some" "$(ci_systems tools/os/kernel/gui.omg tests/os-boot.sh)"
assert_eq "one other file brings macOS back"  "$ci_all"  "$(ci_systems README.md src/vm.omg docs/README.md)"
assert_eq "the tests themselves need macOS"   "$ci_all"  "$(ci_systems tests/run.sh)"
assert_eq "a file nobody thought of does too" "$ci_all"  "$(ci_systems something/new)"
assert_eq "so does a change with no files"    "$ci_all"  "$(ci_systems)"

section "Tests side by side (side_by_side in tests/lib.sh)"

side_item() {
    case "$1" in
        good) pass "one"; pass "two" ;;
        bad) fail "three" ;;
        quits) pass "four"; exit 0 ;;
        slow) sleep 0.5; pass "five" ;;
    esac
}
# In a subshell, so that the failures made on purpose stay out of the
# counts of this run.
side_counts() {
    (
        unset GITHUB_ACTIONS
        TEST_COUNT=0 PASS_COUNT=0 FAIL_COUNT=0 FAILED_TESTS=""
        side_by_side side_item "$@" > "$TMPDIR_TEST/side.out"
        echo "$TEST_COUNT tests, $PASS_COUNT passed, $FAIL_COUNT failed$FAILED_TESTS"
    )
}
assert_eq "counts and failures are added up" \
    '5 tests, 3 passed, 2 failed\n  - three\n  - quits stopped before its end' \
    "$(side_counts slow good bad quits)"
assert_eq "what they print is shown in order" "five one two three four quits" \
    "$(sed -n 's/^  [^ ]* \([a-z]*\).*/\1/p' "$TMPDIR_TEST/side.out" | tr '\n' ' ' | sed 's/ $//')"
assert_eq "one at a time gives the same" "4 tests, 4 passed, 0 failed" \
    "$(OMG_TEST_JOBS=1 side_counts good good)"
