# The scripts that CI leans on, and the test runner itself.

section "What CI tests a change with (scripts/ci-systems.sh)"

ci_os='ubuntu-latest everything 1/3, ubuntu-latest everything 2/3, ubuntu-latest everything 3/3, windows-latest everything 1/3, windows-latest everything 2/3, windows-latest everything 3/3'
ci_rest='ubuntu-24.04-arm everything 1/2, ubuntu-24.04-arm everything 2/2, macos-latest everything 1/2, macos-latest everything 2/2'
ci_language='ubuntu-latest language 1/2, ubuntu-latest language 2/2, ubuntu-latest programs 1/2, ubuntu-latest programs 2/2, windows-latest language 1/2, windows-latest language 2/2, ubuntu-24.04-arm language 1/2, ubuntu-24.04-arm language 2/2, macos-latest language 1/1'
ci_said() { sed -n "s/^$1=//p"; }
ci_short() { ci_said list | sed -e 's/^\[{"os": "//; s/"}\]$//; s/^\[\]$//' -e 's/"},{"os": "/, /g' -e 's/", "suites": "/ /g' -e 's/", "part": "/ /g'; }
ci_needs() { printf '%s\n' "$@" | "$REPO_ROOT/scripts/ci-systems.sh"; }
ci_level() { ci_needs "$@" | ci_said level; }

assert_eq "pages alone do without macOS and ARM" "some"     "$(ci_level README.md docs/adr/README.md tools/mail/README.md)"
assert_eq "the compiler with a page and a test"  "language" "$(ci_level src/vm.omg bin/omg docs/05-builtins.md tests/conformance/numbers.omg tests/kinds.sh)"
assert_eq "the library"                          "language" "$(ci_level std/list.omg tests/smoke/regressions.omg)"
assert_eq "its language server and packages"    "language" "$(ci_level tools/lsp/lsp.omg tools/pkg/pkg.omg tests/lsp.sh scripts/build.sh)"
assert_eq "the editor and the compiler"          "language" "$(ci_level vscode/package.json src/compiler.omg)"
assert_eq "OMG OS alone"                         "some"     "$(ci_level tools/os/kernel/console.omg tests/os-boot.sh)"
assert_eq "and its test programs"                "some"     "$(ci_level tests/fixtures/os/utest.omg tests/os-net/usys.omg tests/os/fat.omg)"
assert_eq "OMG OS and the language"              "all"      "$(ci_level tools/os/kernel/console.omg src/vm.omg)"
assert_eq "one other program brings all back"    "all"      "$(ci_level README.md src/vm.omg tools/mail/mail.omg)"
assert_eq "and so do its tests"                  "all"      "$(ci_level src/vm.omg tests/mail.sh)"
assert_eq "what the tests share"                 "all"      "$(ci_level tests/fixtures/x.omg)"
assert_eq "what runs the tests"                  "all all all" "$(ci_level tests/lib.sh) $(ci_level tests/run.sh) $(ci_level tests/seconds.txt)"
assert_eq "how CI itself works, and this rule"   "all all"  "$(ci_level .github/workflows/ci.yml) $(ci_level scripts/ci-systems.sh)"
assert_eq "how a release is made"                "all"      "$(ci_level scripts/release.sh)"
assert_eq "a file nobody thought of"             "all"      "$(ci_level src/vm.omg something/new)"
assert_eq "a long list is read to its end"       "all 0"    "$(set -o pipefail; seq -f 'tools/a-file-with-number-%g.omg' 20000 | "$REPO_ROOT/scripts/ci-systems.sh" | ci_said level | tr '\n' ' '; echo "$?")"
assert_eq "a change with no files"               "all"      "$(ci_level)"

assert_eq "machines for everything"    "$ci_os, $ci_rest" "$(ci_needs | ci_short)"
assert_eq "machines for OMG OS"        "$ci_os"       "$(ci_needs tools/os/x | ci_short)"
assert_eq "machines for the language"  "$ci_language" "$(ci_needs src/x | ci_short)"

# What a level leaves out has to be in what is left to do then. A line for each suite on each system.
ci_all_of() {
    local ci_line ci_machine
    "$REPO_ROOT/scripts/ci-systems.sh" "$@" | ci_short | sed 's/, /\n/g' | while read -r ci_line; do
        # shellcheck disable=SC2086
        set -- $ci_line; ci_machine=$1; shift
        [ -n "$ci_machine" ] || continue
        OMG_TEST_AGAIN=1 "$REPO_ROOT/tests/run.sh" --list "${@:1:$#-1}" --part "${!#}" | sed "s/^/$ci_machine /"
    done | sort
}
ci_everything=$(ci_all_of < /dev/null)
assert_eq "everything is every suite on four systems" "$(($("$REPO_ROOT/tests/run.sh" --list | wc -l) * 4))" "$(printf '%s\n' "$ci_everything" | wc -l | tr -d ' ')"
for ci_file in src/x tools/os/x; do
    assert_eq "$ci_file: every suite on every system, some now and the others on main" "$ci_everything" \
        "$( (echo $ci_file | ci_all_of; ci_all_of --rest "$(ci_level $ci_file)") | sort -u)"
    assert_eq "$ci_file: and OMG OS starts, all of it" "$(ci_needs | ci_said boots)" "$(ci_needs $ci_file | ci_said boots)"
done
assert_eq "without a mark everything is left"  "$ci_everything true" "$(ci_all_of --rest no) $("$REPO_ROOT/scripts/ci-systems.sh" --rest no | ci_said others)"
assert_eq "after everything, nothing"       "[] [] false"    "$(for ci_what in list boots others; do "$REPO_ROOT/scripts/ci-systems.sh" --rest all | ci_said $ci_what; done | tr '\n' ' ' | sed 's/ $//')"
ci_covers=""
for ci_a in all some language no; do for ci_b in all some language; do
    "$REPO_ROOT/scripts/ci-systems.sh" --covers $ci_a $ci_b && ci_covers="$ci_covers $ci_a>$ci_b"
done; done
assert_eq "what stands for what" " all>all all>some all>language some>some language>language" "$ci_covers"

section "Machines for a branch that somebody tries (scripts/ci-try.sh)"

ci_try() { OMG_TRY_BUSY="${ci_busy:-}" GITHUB_RUN_NUMBER="${ci_run:-3}" "$REPO_ROOT/scripts/ci-try.sh" "$@" 2>&1; }
assert_eq "a branch that is tried, on systems that somebody names" \
    '[{"os": "windows-latest", "what": "kinds repl", "part": "1/1", "line": "line 4", "suites": "kinds repl"},{"os": "macos-latest", "what": "kinds repl", "part": "1/1", "line": "1/1", "suites": "kinds repl"}]' "$(ci_try "windows mac" "kinds repl")"
assert_eq "Intel Macs of two kinds, by turns" "macos-15-intel macos-26-intel" "$(for ci_run in 7 8; do ci_try intel-mac repl | cut -d '"' -f 4; done | xargs)"
assert_eq "Windows on ARM" '[{"os": "windows-11-arm", "what": "ffi", "part": "1/1", "line": "line 2", "suites": "ffi"}]' "$(ci_run=5 ci_try windows-arm ffi)"
ci_lines() { ci_try "$@" | grep -o '"line": "[^"]*"' | cut -d '"' -f 4 | xargs; }
assert_eq "the line with the fewest in it" "line 2" \
    "$(ci_busy=$(printf 'windows-latest, line %s\n' 1 2 3 3 4 5 1) ci_run=5 ci_lines windows ffi)"
assert_eq "two machines for one try stand in two lines" "line 1 line 2" "$(ci_busy="ubuntu-24.04-arm, line 2" ci_run=4 ci_lines arm language)"
assert_eq "other systems have lines of their own" "line 1" "$(ci_busy="windows-latest, line 1" ci_run=2 ci_lines arm ffi)"
mkdir -p "$TMPDIR_TEST/ci-other/tests"
cp "$REPO_ROOT/tests/run.sh" "$TMPDIR_TEST/ci-other/tests/"
echo "500 windows/repl" > "$TMPDIR_TEST/ci-other/tests/seconds.txt"
assert_eq "the seconds of another repository" "short line 4" \
    "$(for ci_other in "$REPO_ROOT" "$TMPDIR_TEST/ci-other"; do OMG_TRY_REPO="$ci_other" ci_try windows repl | sed 's/.*"line": "\([^"]*\)".*/\1/'; done | xargs)"
assert_eq "a suite that only that branch has" '[{"os": "ubuntu-24.04-arm", "what": "something-new", "part": "1/1", "line": "short", "suites": "something-new"}]' "$(ci_try arm something-new)"
assert_eq "all that a group has, on two machines" "$("$REPO_ROOT/tests/run.sh" --list language | sort)" \
    "$(ci_try windows language | grep -o '"suites": "[^"]*"' | cut -d '"' -f 4 | tr ' ' '\n' | sort)"
assert_eq "no such system, nothing that could be anything else" "2 2" \
    "$("$REPO_ROOT/scripts/ci-try.sh" beos repl > /dev/null 2>&1; echo $?) $("$REPO_ROOT/scripts/ci-try.sh" arm 'repl"; echo' > /dev/null 2>&1; echo $?)"

# scripts/try.sh with a gh that says what it was asked, on its way to GitHub.
mkdir -p "$TMPDIR_TEST/try/gh"
printf '#!/bin/bash\ncase "$*" in *dispatches*) echo 77 ;; *) echo 57fdf6231801d125a0ce000212c1d9d8ff8bf49b ;; esac\n' > "$TMPDIR_TEST/try/gh/gh"
chmod +x "$TMPDIR_TEST/try/gh/gh"
cp "$REPO_ROOT/scripts/try.sh" "$REPO_ROOT/scripts/ci-try.sh" "$TMPDIR_TEST/try/"
if git -C "$REPO_ROOT" rev-parse --git-path omg-try > /dev/null 2>&1; then
    try_asks() {
        (cd "$REPO_ROOT"; last=$(git rev-parse --git-path omg-try); [ ! -e "$last" ] || cp "$last" "$TMPDIR_TEST/try/last"
         GITHUB_REPOSITORY=a/b PATH="$(in_path "$TMPDIR_TEST/try/gh"):$PATH" bash "$TMPDIR_TEST/try/try.sh" --branch b --on windows "$@" 2>&1 | sed 's/ in [0-9]* minutes/ in N minutes/' | head -n 1
         if [ -e "$TMPDIR_TEST/try/last" ]; then cp "$TMPDIR_TEST/try/last" "$last"; else rm -f "$last"; fi)
    }
    assert_eq "a try is asked for" "asked for repl on windows: https://github.com/a/b/actions/runs/77" "$(try_asks repl)"
    echo "$(($(date +%s) + 600)) a release goes first" > "$TMPDIR_TEST/try/hold"
    assert_eq "not while something urgent needs the machines" "not asked: a release goes first. Again in N minutes, or with --now if others wait for it." "$(try_asks repl)"
    assert_eq "unless others wait for it" "asked for repl on windows: https://github.com/a/b/actions/runs/77" "$(try_asks --now repl)"
    echo "$(($(date +%s) - 1)) a release goes first" > "$TMPDIR_TEST/try/hold"
    assert_eq "nor when that is over" "asked for repl on windows: https://github.com/a/b/actions/runs/77" "$(try_asks repl)"
fi

section "The two groups of suites (tests/run.sh)"

ci_programs=$(sed -n '/^PROGRAMS="/,/"$/p' "$REPO_ROOT/tests/run.sh" | tr -d '"' | sed 's/^PROGRAMS=//' | tr -s ' ' '\n' | grep .)
assert_eq "what is called a program there is a suite" "" "$(grep -vxF "$("$REPO_ROOT/tests/run.sh" --list)" <<< "$ci_programs")"
assert_eq "each suite is in one group" "$("$REPO_ROOT/tests/run.sh" --list | sort)" "$( ("$REPO_ROOT/tests/run.sh" --list language; "$REPO_ROOT/tests/run.sh" --list programs) | sort)"
assert_eq "one that nobody has thought of tests the language" "language programs" "$("$REPO_ROOT/tests/run.sh" --group something-new) $("$REPO_ROOT/tests/run.sh" --group mail)"

section "Files that were tested before (scripts/ci-tested.sh)"

ci_tree=57fdf6231801d125a0ce000212c1d9d8ff8bf49b
mkdir -p "$TMPDIR_TEST/gh"
cat > "$TMPDIR_TEST/gh/gh" <<'EOF'
#!/bin/bash
# gh api PATH --jq FILTER, with $CI_MARKS for what there is: lines "name expired home"
[ "$CI_MARKS" != broken ] || exit 1
name=${2##*name=}
while read -r mark expired home; do
    [ "$mark" = "$name" ] || continue
    printf '{"artifacts": [{"name": "%s", "expired": %s, "workflow_run": {"repository_id": 1, "head_repository_id": %s}}]}' "$mark" "$expired" "$home" | jq -r "$4" | tr -d '\r'
done <<< "$CI_MARKS"
EOF
chmod +x "$TMPDIR_TEST/gh/gh"
ci_tested() { CI_MARKS="$1" GITHUB_REPOSITORY=a/b PATH="$(in_path "$TMPDIR_TEST/gh"):$PATH" "$REPO_ROOT/scripts/ci-tested.sh" "${2-$ci_tree}" "${3-tested}" | tr -d '\r'; }
if command -v jq > /dev/null; then
    assert_eq "on every system" "all" "$(ci_tested "tested-some-$ci_tree false 1
tested-all-$ci_tree false 1")"
    assert_eq "without the scarce ones" "some" "$(ci_tested "tested-some-$ci_tree false 1")"
    assert_eq "as a change to the language" "language" "$(ci_tested "tested-some-$ci_tree false 1
tested-language-$ci_tree false 1")"
    assert_eq "other files were" "no" "$(ci_tested "tested-all-${ci_tree/5/6} false 1")"
    assert_eq "a mark that has gone does not count" "no" "$(ci_tested "tested-all-$ci_tree true 1")"
    assert_eq "nor does one from a fork" "no" "$(ci_tested "tested-all-$ci_tree false 2")"
    assert_eq "a release that was tried is something else" "no all" "$(ci_tested "tried-all-$ci_tree false 1") $(ci_tested "tried-all-$ci_tree false 1" "$ci_tree" tried)"
    assert_eq "nobody can tell" "no no" "$(ci_tested broken) $(ci_tested "tested-all- false 1" "")"
else
    echo "  (skipped: jq not installed)"
fi

section "Runs that had no machine (scripts/ci-again.sh)"

mkdir -p "$TMPDIR_TEST/gh-again"
cat > "$TMPDIR_TEST/gh-again/gh" <<'EOF'
#!/bin/bash
# gh api PATH --jq FILTER, with $CI_TRIES and $CI_JOBS: lines "id conclusion steps why name"
case "$*" in
    "api -X POST repos/a/b/actions/runs/5/rerun-failed-jobs") echo started >> "$CI_STARTED"; exit ;;
    "api repos/a/b/actions/runs/5 "*) said="{\"run_attempt\": $CI_TRIES}" ;;
    "api repos/a/b/actions/runs/5/jobs?"*)
        said=$(while read -r id how steps why name; do
            printf '{"id": %s, "conclusion": "%s", "name": "%s", "steps": %s}\n' "$id" "$how" "$name" "$steps"
        done <<< "$CI_JOBS" | jq -s '{jobs: map(.steps |= [range(.)])}') ;;
    "api repos/a/b/check-runs/"*)
        id=${2#*check-runs/}
        said=$(grep "^${id%%/*} " <<< "$CI_JOBS" | while read -r id how steps why name; do
            [ "$why" = none ] && echo '[{"message": "The job was not acquired by Runner of type hosted even after multiple attempts"}]' || echo '[]'
        done) ;;
    *) exit 1 ;;
esac
jq -r "${@: -1}" <<< "$said" | tr -d '\r'
EOF
chmod +x "$TMPDIR_TEST/gh-again/gh"
# ci_again TRIES JOBS: what it says, and how often it has started them
ci_again() {
    : > "$TMPDIR_TEST/ci-started"
    CI_TRIES="$1" CI_JOBS="$2" CI_STARTED="$TMPDIR_TEST/ci-started" GITHUB_REPOSITORY=a/b PATH="$(in_path "$TMPDIR_TEST/gh-again"):$PATH" \
        "$REPO_ROOT/scripts/ci-again.sh" 5 2>&1 | tr -d '\r'
    grep -c started "$TMPDIR_TEST/ci-started"
}
if command -v jq > /dev/null; then
    assert_eq "what had no machine is started again" "again, because there was no machine: macOS (1/2), macOS (2/2)
1" "$(ci_again 1 "1 success 9 - Ubuntu
2 cancelled 0 none macOS (1/2)
3 cancelled 0 none macOS (2/2)
4 skipped 0 - Everything passed")"
    assert_eq "not when a test has failed" "not again: Windows (failure)
0" "$(ci_again 1 "2 cancelled 0 none macOS
3 failure 9 - Windows")"
    assert_eq "nor when a newer run took its place" "not again: macOS (cancelled)
0" "$(ci_again 1 "2 cancelled 0 replaced macOS")"
    assert_eq "nor when it was stopped in the middle" "not again: macOS (cancelled)
0" "$(ci_again 1 "2 cancelled 3 none macOS")"
    assert_eq "nor for ever" "tried 4 times, that is enough
0" "$(ci_again 4 "2 cancelled 0 none macOS")"
    assert_eq "nothing to do" "nothing is missing
0" "$(ci_again 1 "1 success 9 - Ubuntu")"
else
    echo "  (skipped: jq not installed)"
fi

section "Suites on several machines (tests/run.sh --part)"

ci_list() { (unset TMPDIR_TEST; "$BASH" "$REPO_ROOT/tests/run.sh" --list "$@" | tr -d '\r'); }
ci_suites=$(ci_list)
for ci_n in 1 2 3; do
    ci_got=$(for ((ci_k = 1; ci_k <= ci_n; ci_k++)); do ci_list --part "$ci_k/$ci_n"; done)
    assert_eq "each suite is in one part of $ci_n" "$(LC_ALL=C sort <<< "$ci_suites")" "$(LC_ALL=C sort <<< "$ci_got")"
done
assert_eq "chosen ones are shared too" "docs repl" "$(echo $( (ci_list --part 1/2 repl docs; ci_list --part 2/2 repl docs) | LC_ALL=C sort))"
for ci_part in 0/2 3/2 2 x/2 ""; do
    assert_exit_code "there is no part '$ci_part'" 2 "$BASH" "$REPO_ROOT/tests/run.sh" --list --part "$ci_part"
done
# The parts of os-boot are in the file with the seconds as well.
ci_machines=$(grep '^os-' <<< "$ci_suites" | sed 's,^,machines/,')
ci_boot=$(sed -n 's/^OSB_PARTS="${OS_BOOT:-\(.*\)}"$/\1/p' "$REPO_ROOT/tests/os-boot.sh" | tr ' ' '\n' | sed 's,^,os-boot/,')
assert_eq "every name in tests/seconds.txt is one that there is" "" \
    "$(sed '/^#/d; s/^[0-9]* //; s,^windows/,,; s,^macos/,,' "$REPO_ROOT/tests/seconds.txt" | tr -d '\r' | grep -vxF "$ci_suites
$ci_machines
$ci_boot")"

section "Tests side by side (side_by_side in tests/lib.sh)"

side_item() {
    case "$1" in
        good) pass "one"; pass "two" ;;
        bad) fail "three" ;;
        quits) pass "four"; exit 0 ;;
        skips) pass "seven"; end_suite; fail "eight" ;;
        slow) sleep 0.5; pass "five" ;;
        hangs) pass "six"; echo "$(sh -c 'sleep 60; echo' | cat)" ;;
        slowly) for side_n in 1 2 3 4 5 6 7 8 9 10; do sleep 1; pass "seven"; done ;;
        below) OMG_TEST_JOBS=1 side_by_side side_item hangs good ;;
        aside) OMG_TEST_JOBS=2 side_by_side side_item slowly good ;;
        slips) source "$SIDE_SLIP"; own_mistakes slips ;;
    esac
}
# 1 when Ctrl-C (signal 2, bit 1) is ignored. Only Linux tells.
side_signals() {
    [ -r /proc/self/status ] || { echo 0; return; }
    case "$(sed -n 's/^SigIgn:.*\(.\)$/\1/p' /proc/self/status)" in [2367abef]) echo 1 ;; *) echo 0 ;; esac
}
# In a subshell, so that the failures made on purpose stay out of the
# counts of this run.
side_counts() {
    (
        unset GITHUB_ACTIONS
        TEST_COUNT=0 PASS_COUNT=0 FAIL_COUNT=0 FAILED_TESTS="" SIDE_REPORT=""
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
assert_eq "one that says that this is its end has not failed" "3 tests, 3 passed, 0 failed" \
    "$(side_counts skips good)"
assert_eq "Ctrl-C ends what they start, also from bash 5.3 on" "0" \
    "$(side_by_side side_signals 1 | tr -d ' \n')"
assert_eq "one that hangs is ended, and the others go on" \
    '3 tests, 2 passed, 1 failed\n  - hangs was ended after 2 seconds' \
    "$(OMG_TEST_LIMIT=2 OMG_TEST_JOBS=1 side_counts hangs good)"
assert_eq "what it did is shown" "six yes" \
    "$(sed -n 's/^  [^ ]* \(six\).*/\1/p' "$TMPDIR_TEST/side.out") $(grep -q 'sleep' "$TMPDIR_TEST/side.out" && echo yes)"
# Bash goes on behind a line that it cannot run, and what that should have tested is missing.
mkdir -p "$TMPDIR_TEST/tests"
SIDE_SLIP="$TMPDIR_TEST/tests/slip.sh"
printf 'pass one\n======\npass two\ncat /nothing/there\n' > "$SIDE_SLIP"
assert_eq "a line that bash cannot run is a failure of its suite" \
    '3 tests, 2 passed, 1 failed\n  - bash can run each line of slips' "$(side_counts slips)"
assert_eq "it is shown, and what a program says is no such line" "1 tests/slip.sh: line 2: ======: command not found" \
    "$(sed -n 's/^ *\([0-9][0-9]*\) [^ ]*\(tests.*\)/\1 \2/p' "$TMPDIR_TEST/side.out")"
# Slow ones, all at the same time. `slowly` says something each second for ten.
mkdir "$TMPDIR_TEST/still-1" "$TMPDIR_TEST/still-2" "$TMPDIR_TEST/still-3"
(TMPDIR_TEST="$TMPDIR_TEST/still-1"; OMG_TEST_STILL=7 OMG_TEST_TELL=2 OMG_TEST_JOBS=2 side_counts slowly hangs > "$TMPDIR_TEST/said") &
side_still=7
[ -z "$OMG_WINDOWS" ] || side_still=30       # programs begin slowly there: the one below needs more than a second to be the first
(TMPDIR_TEST="$TMPDIR_TEST/still-2"; OMG_TEST_STILL=$side_still side_counts below > "$TMPDIR_TEST/said") &
(TMPDIR_TEST="$TMPDIR_TEST/still-3"; OMG_TEST_STILL=8 side_counts aside > "$TMPDIR_TEST/said") &
wait
assert_eq "one that stands still is ended, but not one that is slow" \
    '11 tests, 10 passed, 1 failed\n  - hangs was ended after 7 seconds without a check' "$(cat "$TMPDIR_TEST/still-1/said")"
assert_eq "meanwhile it says which ones are at work" "(at work after N minutes: slowly, hangs)" \
    "$(sed -n 's/after [0-9]* minutes/after N minutes/; s/^ *\((at work .*\)/\1/p' "$TMPDIR_TEST/still-1/side.out" | head -n 1)"
assert_eq "the one that stands still is named, not the one that it is in" \
    "3 tests, 2 passed, 1 failed\n  - hangs was ended after $((side_still * 9 / 10)) seconds without a check" "$(cat "$TMPDIR_TEST/still-2/said")"
assert_eq "one that waits for what is below it does not stand still" "12 tests, 12 passed, 0 failed" "$(cat "$TMPDIR_TEST/still-3/said")"

section "A command that has to come to an end (within in tests/lib.sh)"

assert_eq "its output, input and exit code" "got abc 7" \
    "$(echo abc | (within 20 sh -c 'read x; echo "got $x"; exit 7'; echo $?) | tr '\n' ' ' | sed 's/ $//')"
assert_eq "one that takes longer is ended with what it started" "hello 124" \
    "$( (within 1 sh -c 'echo hello; sleep 60 | cat'; echo $?) | sed -n '1p;$p' | tr '\n' ' ' | sed 's/ $//')"

# 40 was started by a process 12 that has ended, and 12 is now one of ours.
assert_eq "on Windows, what it started and nothing else" "12 omg a b,20 child,24 grandchild," \
    "$(printf '%s\n' '4 0 0 System' '40 12 100 the runner' '44 40 110 its worker' '12 44 500 omg a b' \
        '20 12 510 child' '24 20 520 grandchild' '28 44 530 another' | below "12 99" | tr '\n' ',')"

section "Programs that are told to end (stop_program in tests/lib.sh)"

sleep 100 & sp_one=$!
sleep 100 & sp_two=$!
sleep 0.5        # until they are what they will be: a shell that has just been copied for them is deaf
stop_program $sp_one $sp_two
assert_eq "both have ended" "" "$(kill -0 $sp_one 2>/dev/null && echo one; kill -0 $sp_two 2>/dev/null && echo two)"
if [ -z "$OMG_WINDOWS" ]; then
    # It takes no notice. `sleep` below it ends with it: that has to be gone as well, or the test waits for it.
    bash -c 'trap "" TERM; while :; do sleep 0.2; done' & sp_one=$!
    sleep 0.5
    sp_said=$(fail() { echo "failed: $1"; }; sleep() { [ "$1" != 0.1 ] || command sleep 0.005; }; stop_program $sp_one)
    wait $sp_one 2> /dev/null
    assert_eq "one that does not want to is ended, and that is a failure" "failed: a program ends when it is told to, gone" \
        "$sp_said, $(command sleep 0.2; kill -0 $sp_one 2>/dev/null || echo gone)"
fi

section "The compiler that does not compile twice (scripts/cc-cache/cc)"

# With a compiler of our own behind it, which writes down that it was
# asked and "compiles" by copying: `error` in the C is an error,
# `warning` a warning.
if [ -n "$OMG_WINDOWS" ]; then
    echo "  (Windows: not used there)"
else
    CCC="$TMPDIR_TEST/cc-cache"
    mkdir -p "$CCC/bin"
    cat > "$CCC/bin/cc" <<'CC'
#!/bin/bash
if [ "$1" = --version ]; then echo "a compiler, version ${CCC_VERSION:-1}"; exit; fi
echo "$*" >> "$CCC_ASKED"
echo begin >> "$CCC_ASKED.when"
sleep "${CCC_SLEEP:-0}"
echo end >> "$CCC_ASKED.when"
while [ $# -gt 0 ]; do
    case "$1" in -o) out=$2; shift ;; *.c) in=$1 ;; esac
    shift
done
if grep -q error "$in"; then echo "$in: error" >&2; exit 3; fi
if grep -q warning "$in"; then echo "$in: warning" >&2; fi
{ echo '#!/bin/sh'; echo "echo built from: $(cat "$in")"; } > "$out"
chmod +x "$out"
CC
    chmod +x "$CCC/bin/cc"
    export CCC_ASKED="$CCC/asked"
    ccc() {
        PATH="$REPO_ROOT/scripts/cc-cache:$CCC/bin:$PATH" OMG_CC_CACHE="$CCC/kept" cc "$@"
    }
    # how often the compiler was asked while running a command
    ccc_asked() {
        : > "$CCC_ASKED"
        "$@" >/dev/null 2>&1
        wc -l < "$CCC_ASKED" | tr -d ' '
    }
    echo one > "$CCC/a.c"
    echo one > "$CCC/same.c"
    echo two > "$CCC/b.c"
    assert_eq "the first time it compiles" "1" "$(ccc_asked ccc -O3 -w "$CCC/a.c" -o "$CCC/a" -lm)"
    assert_eq "the second time it does not, also under other names" "0" \
        "$(ccc_asked ccc -O3 -w "$CCC/same.c" -o "$CCC/same" -lm)"
    assert_eq "... and the program is the same" "built from: one built from: one" \
        "$("$CCC/a") $("$CCC/same")"
    assert_eq "another text is compiled" "1" "$(ccc_asked ccc -O3 -w "$CCC/b.c" -o "$CCC/a" -lm)"
    assert_eq "... and replaces the program" "built from: two" "$("$CCC/a")"
    assert_eq "so are other options" "1" "$(ccc_asked ccc -O0 -w "$CCC/a.c" -o "$CCC/a" -lm)"
    assert_eq "so is it with another compiler" "1" \
        "$(CCC_VERSION=2 ccc_asked ccc -O3 -w "$CCC/a.c" -o "$CCC/a" -lm)"
    assert_eq "so is it on another version of the machine" "1" \
        "$(OMG_CC_CACHE_SALT=2 ccc_asked ccc -O3 -w "$CCC/a.c" -o "$CCC/a" -lm)"
    ccc_twice() { ccc "$@"; ccc "$@"; }
    printf '  # include "other.h"\n' > "$CCC/header.c"
    assert_eq "a file that includes another is compiled each time" "2" \
        "$(ccc_asked ccc_twice -O3 "$CCC/header.c" -o "$CCC/a")"
    assert_eq "so is what it was not made for" "2" \
        "$(ccc_asked ccc_twice -shared -O3 "$CCC/a.c" -o "$CCC/a")"
    echo "an error" > "$CCC/wrong.c"
    echo "a warning" > "$CCC/doubtful.c"
    assert_exit_code "an error is still an error" 3 ccc -O3 "$CCC/wrong.c" -o "$CCC/a"
    assert_eq "... each time" "2" "$(ccc_asked ccc_twice -O3 "$CCC/wrong.c" -o "$CCC/a")"
    assert_eq "a warning is given again" "$CCC/doubtful.c: warning $CCC/doubtful.c: warning" \
        "$(ccc_twice -O3 "$CCC/doubtful.c" -o "$CCC/a" 2>&1 | tr '\n' ' ' | sed 's/ $//')"
    ccc_at_once() {
        for n in 1 2 3 4; do CCC_SLEEP=0.5 ccc -O3 "$CCC/four.c" -o "$CCC/four$n" & done
        wait
    }
    echo four > "$CCC/four.c"
    assert_eq "four at the same time are compiled once" "1" "$(ccc_asked ccc_at_once)"
    assert_eq "... and all four get the program" "built from: four 4" \
        "$(for n in 1 2 3 4; do "$CCC/four$n"; done | sort | uniq -c | awk '{ print $2, $3, $4, $1 }')"
    ccc_apart() {
        for n in 1 2 3; do
            echo "apart $n" > "$CCC/apart$n.c"
            CCC_SLEEP=0.3 OMG_CC_JOBS=1 ccc -O3 "$CCC/apart$n.c" -o "$CCC/apart$n" &
        done
        wait
    }
    : > "$CCC_ASKED.when"
    ccc_apart
    assert_eq "no more are compiled at a time than there may be" "begin end begin end begin end" \
        "$(tr '\n' ' ' < "$CCC_ASKED.when" | sed 's/ $//')"
    assert_eq "nothing is left locked" "" "$(ls "$CCC/kept" | grep lock)"
fi

section "bin/ is what the source gives (scripts/check-bin.sh)"

# In a repository of its own with the source and the binaries of this one.
# Linux on x86-64 only: the binaries in git are for that and Windows, and
# elsewhere tests/rebuild.sh compares what is written there with them.
if [ "$(omg_default_target)" != linux-x64 ] || [ -n "${OMG_NATIVE_WRAPPED:-}" ]; then
    echo "  (only where omg writes machine code for Linux on x86-64)"
else
    CB="$TMPDIR_TEST/check-bin"
    mkdir -p "$CB"
    cp -r "$REPO_ROOT/src" "$REPO_ROOT/std" "$REPO_ROOT/scripts" "$CB/"
    cp -r "$(dirname "$OMG_NATIVE")" "$CB/bin"
    cb_git() { git -C "$CB" -c user.name=test -c user.email=test@example.invalid -c commit.gpgsign=false -c core.hooksPath=/dev/null "$@"; }
    cb_commit() { cb_git add -A && cb_git commit -qm "$1"; }
    cb_check() {
        "$CB/scripts/check-bin.sh" "$@" > "$CB.out" 2>&1
        local rc=$?
        sed -n 's/^[^:]*: \(bin.*\)/\1/p' "$CB.out"
        echo "exit $rc"
    }
    good="bin/omg is what the source gives, byte for byte
bin/omg.exe is what the source gives, byte for byte
exit 0"
    "$CB/scripts/build.sh" >/dev/null 2>&1
    cb_git init -q
    cb_commit "from the source"
    assert_eq "what build.sh writes is" "$good" "$(cb_check)"

    # A binary with one letter changed.
    cp "$CB/bin/omg.exe" "$CB/kept.exe"
    LC_ALL=C sed 's/REPL state/REPL stale/; s/Compile to bytecode/Compile to bitecode/' "$CB/kept.exe" > "$CB/bin/omg.exe"
    assert_eq "one changed letter is found" "bin/omg is what the source gives, byte for byte
bin/omg.exe is not what the source gives
exit 1" "$(cb_check)"
    mv "$CB/kept.exe" "$CB/bin/omg.exe"

    # One that is not from the source, and writes itself whenever it is
    # asked to build omg. Only going on from an older binary finds it.
    cp "$CB/src/omg.omg" "$CB/kept.omg"
    awk '{ print } /^proc build_native\(/ {
        print "    if ends_with(in_path, \"src/omg.omg\") and target == \"linux-x64\" {"
        print "        write_out(out_path, \"wb\", file_bytes(own_exe()))"
        print "        chmod(out_path, 493)"
        print "        return none"
        print "    }"
    }' "$CB/kept.omg" > "$CB/src/omg.omg"
    "$CB/bin/omg" --build "$CB/src/omg.omg" "$CB/bin/other" --target linux-x64 >/dev/null
    mv "$CB/bin/other" "$CB/bin/omg"
    mv "$CB/kept.omg" "$CB/src/omg.omg"
    cb_commit "a binary from somewhere else"
    assert_eq "one that writes itself passes for good" "$good" "$(cb_check)"
    assert_eq "... but not when an older one builds it" "bin/omg is not what the source gives
bin/omg.exe is what the source gives, byte for byte
exit 1" "$(cb_check --since HEAD~1)"

    # A change to the source, with its binaries.
    cb_git reset -q --hard HEAD~1
    sed -i 's/REPL state/state of the REPL/; s/Compile to bytecode/Write bytecode/' "$CB/src/omg.omg"
    assert_eq "a stamp that is old" "bin/omg is stale: it was not built from the current src." \
        "$("$CB/scripts/check-bin.sh" --stamps | grep '^bin/omg is')"
    "$CB/scripts/build.sh" >/dev/null 2>&1
    cb_commit "another text"
    assert_eq "a change with its binaries is fine" "$good" "$(cb_check --since HEAD~1)"
fi
