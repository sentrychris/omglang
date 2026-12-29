#!/bin/bash
# The machines for a branch that somebody tries (.github/workflows/try.yml, scripts/try.sh), as a
# JSON list for its matrix: these suites on these systems. The suites are named one by one, because
# that branch may not know the groups `language` and `programs`.
#
# Usage: scripts/ci-try.sh "windows arm" "kinds types"
set -u

[[ "${2:-}" =~ ^[a-z0-9\ -]+$ ]] || { echo "no such suites: ${2:-}" >&2; exit 2; }
# A few suites that are named need one machine. The groups are shared.
case " $2 " in *" language "*) share=2 ;; *" programs "* | *" everything "*) share=3 ;; *) share=1 ;; esac
list=()
for system in ${1:-}; do
    of=$share
    case "$system" in
        linux) os=ubuntu-latest kind=Linux ;;
        windows) os=windows-latest kind=Windows ;;
        arm) os=ubuntu-24.04-arm kind=Linux ;;
        intel-mac) os=macos-15-intel kind=Darwin of=1 ;;
        mac) os=macos-latest kind=Darwin of=1 ;;
        *) echo "no such system: $system (linux, windows, arm, intel-mac, mac)" >&2; exit 2 ;;
    esac
    for ((i = 1; i <= of; i++)); do
        # A suite that is not here may be new in that branch.
        # shellcheck disable=SC2086
        names=$(OMG_TEST_SYSTEM=$kind "$(dirname "$0")/../tests/run.sh" --list --part "$i/$of" $2) || names=$2
        # shellcheck disable=SC2086
        list+=("{\"os\": \"$os\", \"what\": \"$2\", \"part\": \"$i/$of\", \"suites\": \"$(echo $names)\"}")
    done
done
IFS=,
echo "[${list[*]-}]"
