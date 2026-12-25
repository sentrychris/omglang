# The scripts that CI leans on.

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
