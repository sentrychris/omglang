#!/bin/bash
# The machines for a branch that somebody tries (.github/workflows/try.yml, scripts/try.sh), as a
# JSON list for its matrix: these suites on these systems. The suites are named one by one, because
# that branch may not know the groups `language` and `programs`.
#
# Each says in which line it waits when other tries are before it: there is one Mac of each kind, and of all
# other systems one machine for what takes less than two minutes, and more: four with Windows, which most
# ask for, two of the others. That leaves some of GitHub's twenty for the pull request that is next, whatever
# is tried. It takes the line where the fewest are now.
#
# Usage: scripts/ci-try.sh "windows arm" "kinds types"
#
# The names of the suites, and how long they take, are those of the repository that this is in, or of
# the one in OMG_TRY_REPO. OMG_TRY_BUSY says who stands in which line, as "windows-latest, line 2", one below
# the other. Without it GitHub is asked, where GITHUB_REPOSITORY says which repository.
set -u
repo="${OMG_TRY_REPO:-$(dirname "$0")/..}"

[[ "${2:-}" =~ ^[a-z0-9\ -]+$ ]] || { echo "no such suites: ${2:-}" >&2; exit 2; }
# A few suites that are named need one machine. The groups are shared.
case " $2 " in *" language "*) share=2 ;; *" programs "* | *" everything "*) share=3 ;; *) share=1 ;; esac
# seconds <Linux|Windows|Darwin> <suite>...: how long they take by tests/seconds.txt, and ten for one that is new.
seconds() {
    local prefix=none/
    [ "$1" != Windows ] || prefix=windows/
    shift
    printf '%s\n' "$@" | awk -v prefix=$prefix 'FILENAME != "-" { takes[$2] = $1; next }
        { sum += (prefix $1 in takes) ? takes[prefix $1] : ($1 in takes) ? takes[$1] : 10 } END { print int(sum) }' \
        "$repo/tests/seconds.txt" -
}
# The names of the tries' jobs that wait or run now end with their line.
ask_who_waits() {
    [ -n "${GITHUB_REPOSITORY:-}" ] && command -v gh > /dev/null || return 0
    for how in in_progress pending queued waiting; do
        gh api "repos/$GITHUB_REPOSITORY/actions/workflows/try.yml/runs?per_page=100&status=$how" --jq '.workflow_runs[].id'
    done | sort -u | xargs -P 8 -I RUN gh api "repos/$GITHUB_REPOSITORY/actions/runs/RUN/jobs?per_page=100" \
        --jq '.jobs[] | select(.status != "completed") | .name' | sed -n 's/^\([a-z0-9.-]*\), .* (\(line [0-9]*\))$/\1, \2/p'
}
busy=${OMG_TRY_BUSY-$(ask_who_waits 2> /dev/null)}
# pick_line <os> <lines>: the one with the fewest. Where several are the same, the number of the run says which.
pick_line() {
    local best="" fewest="" n at k
    for ((k = 0; k < $2; k++)); do
        n=$(((${GITHUB_RUN_NUMBER:-1} + k) % $2 + 1))
        at=$(grep -cxF "$1, line $n" <<< "$busy")
        [ -z "$best" ] || [ "$at" -lt "$fewest" ] || continue
        best=$n fewest=$at
    done
    line="line $best"
    # Twice, so that the other half of the same try rather stands behind somebody else.
    busy="$busy
$1, $line
$1, $line"
}
list=()
for system in ${1:-}; do
    of=$share lines=2
    case "$system" in
        linux) os=ubuntu-latest kind=Linux ;;
        windows) os=windows-latest kind=Windows lines=4 ;;
        windows-arm) os=windows-11-arm kind=Windows ;;
        arm) os=ubuntu-24.04-arm kind=Linux ;;
        # Two kinds, by turns: each waits for machines of its own.
        intel-mac) os=macos-$((${GITHUB_RUN_NUMBER:-1} % 2 ? 15 : 26))-intel kind=Darwin of=1 ;;
        mac) os=macos-latest kind=Darwin of=1 ;;
        *) echo "no such system: $system (linux, windows, windows-arm, arm, intel-mac, mac)" >&2; exit 2 ;;
    esac
    for ((i = 1; i <= of; i++)); do
        # A suite that is not here may be new in that branch.
        # shellcheck disable=SC2086
        names=$(OMG_TEST_SYSTEM=$kind "$repo/tests/run.sh" --list --part "$i/$of" $2) || names=$2
        # shellcheck disable=SC2086
        if [ $kind = Darwin ]; then line=1/1
        elif [ "$(seconds "$kind" $names)" -lt 120 ]; then line=short
        else pick_line "$os" $lines
        fi
        # shellcheck disable=SC2086
        list+=("{\"os\": \"$os\", \"what\": \"$2\", \"part\": \"$i/$of\", \"line\": \"$line\", \"suites\": \"$(echo $names)\"}")
    done
done
IFS=,
echo "[${list[*]-}]"
