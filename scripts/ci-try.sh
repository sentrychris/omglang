#!/bin/bash
# The machines for a branch that somebody tries (.github/workflows/try.yml, scripts/try.sh), as a
# JSON list for its matrix: these suites on these systems. The suites are named one by one, because
# that branch may not know the groups `language` and `programs`.
#
# Each says in which line it waits when other tries are before it: there is one Mac of each kind,
# and of all other systems one machine for what takes less than two minutes, and three more, which take turns.
#
# Usage: scripts/ci-try.sh "windows arm" "kinds types"
#
# The names of the suites, and how long they take, are those of the repository that this is in, or of
# the one in OMG_TRY_REPO.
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
list=()
for system in ${1:-}; do
    of=$share
    case "$system" in
        linux) os=ubuntu-latest kind=Linux ;;
        windows) os=windows-latest kind=Windows ;;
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
        line="$i/$of, line $((${GITHUB_RUN_NUMBER:-1} % 3 + 1))"
        # shellcheck disable=SC2086
        [ "$(seconds "$kind" $names)" -ge 120 ] || line=short
        [ $kind != Darwin ] || line=1/1
        # shellcheck disable=SC2086
        list+=("{\"os\": \"$os\", \"what\": \"$2\", \"part\": \"$i/$of\", \"line\": \"$line\", \"suites\": \"$(echo $names)\"}")
    done
done
IFS=,
echo "[${list[*]-}]"
