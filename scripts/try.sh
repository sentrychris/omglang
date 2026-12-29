#!/bin/bash
# Tests on GitHub's machines what you are working on, without a pull request:
#
#   scripts/try.sh                        the suites for the language, on Windows and on Linux on ARM
#   scripts/try.sh kinds conformance      only these
#   scripts/try.sh --on "windows" kinds   only there. Systems: linux, windows, windows-arm, arm, intel-mac, mac
#   scripts/try.sh --read                 how the last one that you asked for is getting on, and what failed
#   scripts/try.sh --read RUN             the same for another
#
# It tests the last commit of your branch, which has to be on GitHub. bin/ is built there from
# src/, so a commit that changes only src/ will do. Asking again for the same branch, systems and
# suites ends the run before it. Other branches: --branch NAME. Suites that take less than two minutes
# together have a line of their own, so ask for them apart from long ones.
#
# Macs are few: name the suites that you need. `intel-mac` is one with an Intel processor, where omg goes
# through C until your branch has machine code for it. `mac` is one with ARM, and takes longest to get.
#
# While something urgent needs the machines, such as a release, it asks for nothing and says until when.
# --now asks nevertheless.
#
# Needs gh, signed in. OMG_TRY_REF is the branch that .github/workflows/try.yml is taken from.
set -u

on="windows arm" branch="" read="" now="" suites=()
while [ $# -gt 0 ]; do
    case "$1" in
        --on) on="${2:?which systems?}"; shift ;;
        --branch) branch="${2:?which branch?}"; shift ;;
        --now) now=1 ;;
        --read) read=1; run="${2:-}"; [ $# -lt 2 ] || shift ;;
        -h | --help | -*) sed -n '2,/^set -u/{/^set -u/d; s/^# \{0,1\}//p;}' "$0"; exit 0 ;;
        *) suites+=("$1") ;;
    esac
    shift
done
me=$(cd "$(dirname "$0")" && pwd)/$(basename "$0")
cd "$(git rev-parse --show-toplevel)" || exit 2
command -v gh > /dev/null || { echo "gh is not installed"; exit 2; }
repo="${GITHUB_REPOSITORY:-$(git remote get-url origin | sed -E 's#\.git$##; s#^.*[:/]([^/]+/[^/]+)$#\1#')}"
last=$(git rev-parse --git-path omg-try)

if [ -n "$read" ]; then
    [ -n "$run" ] || run=$(cat "$last" 2> /dev/null) || { echo "nothing was asked for here: which run?"; exit 2; }
    jobs=$(gh api "repos/$repo/actions/runs/$run/jobs?per_page=100" --jq '.jobs[] | "\(.id) \(.conclusion // .status) \(.name)"') || exit 1
    failed=0
    while read -r id how name; do
        [ "$how" != skipped ] || continue
        echo "$how: $name"
        [ "$how" = failure ] || continue
        failed=1
        # Without the times that GitHub puts before each line, and colours. A test that failed says why in the
        # lines below it. Where it was something else, the last lines before the end will say it.
        log=$(gh api "repos/$repo/actions/jobs/$id/logs" | tr -d '\r\0' | sed -E 's/^[0-9T:.-]+Z //; s/\x1b\[[0-9;]*m//g')
        said=$(awk '/^  ✗ / { left = 25 } /^  ✓ |^== |^##\[|^$/ { left = 0 } left > 0 { print substr($0, 1, 300); left-- }
                    / tests failed \(in / && !ended { ended = 1; print }' <<< "$log")
        [ -n "$said" ] || said=$(grep -v '^##\[\(group\|endgroup\)\|^Updating files' <<< "$log" | grep -B 15 -m 1 '^##\[error\]Process completed')
        sed 's/^/    /' <<< "$said"
    done <<< "$jobs"
    exit $failed
fi

if [ -z "$branch" ]; then
    branch=$(git symbolic-ref -q --short HEAD) || { echo "no branch is checked out: --branch NAME"; exit 2; }
    there=$(git ls-remote origin "refs/heads/$branch" | cut -f 1)
    [ "$there" = "$(git rev-parse HEAD)" ] || { echo "GitHub does not have your last commit: git push origin $branch"; exit 2; }
fi
# While something urgent needs the machines, a file `hold` beside this script says until when (in seconds since
# 1970) and why. `--now` asks nevertheless.
if [ -z "$now" ] && read -r until why 2> /dev/null < "$(dirname "$me")/hold" && [ "$(date +%s)" -lt "$until" ]; then
    echo "not asked: $why. Again in $(((until - $(date +%s)) / 60 + 1)) minutes, or with --now if others wait for it."
    exit 3
fi
[ ${#suites[@]} -gt 0 ] || suites=(language)
# Which machines of Linux and Windows are needed is worked out here. Then they start at once, where they would
# wait for another machine to say so, and when GitHub is busy each machine is a wait of its own.
here="" commit=$(gh api "repos/$repo/commits/$branch" --jq .sha) || exit 1
for system in $on; do
    case "$system" in linux | windows | windows-arm) here="$here $system" ;; esac
done
if [ -n "$here" ] && tests/run.sh --list --part 1/1 repl > /dev/null 2>&1; then
    here=$(GITHUB_REPOSITORY=$repo GITHUB_RUN_NUMBER=$RANDOM OMG_TRY_REPO="$PWD" "$BASH" "$(dirname "$me")/ci-try.sh" "$here" "${suites[*]}") || exit 2
else
    here="[]"
fi
run=$(gh api -X POST "repos/$repo/actions/workflows/try.yml/dispatches" -f "ref=${OMG_TRY_REF:-main}" -F return_run_details=true \
    -f "inputs[branch]=$branch" -f "inputs[systems]=$on" -f "inputs[suites]=${suites[*]}" \
    -f "inputs[here]=$here" -f "inputs[commit]=$commit" --jq .workflow_run_id) || exit 1
echo "$run" > "$last"
echo "asked for ${suites[*]} on $on: https://github.com/$repo/actions/runs/$run"
echo "in a quarter of an hour: scripts/try.sh --read"
