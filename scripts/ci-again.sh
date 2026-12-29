#!/bin/bash
# A run of CI that is only missing a machine is tried again. GitHub gives up on a job when
# none was free for a quarter of an hour, which happens to one in six for macOS, and
# calls that cancelled.
#
# This starts the jobs again that had no machine, if everything else in the run has passed.
# Where a test has failed it does nothing: that is for somebody to look at. It says in one line
# what it has done, or why not.
#
# Usage: scripts/ci-again.sh RUN   with GITHUB_REPOSITORY and GH_TOKEN set
set -u

run="${1:-}"
[[ "$run" =~ ^[0-9]+$ ]] || { echo "no such run: $run"; exit 2; }
at="repos/$GITHUB_REPOSITORY/actions/runs/$run"

most=4
tries=$(gh api "$at" --jq .run_attempt) || { echo "GitHub does not say anything about run $run"; exit 1; }
if [ "$tries" -ge $most ]; then echo "tried $tries times, that is enough"; exit 0; fi

jobs=$(gh api "$at/jobs?per_page=100" --jq '.jobs[]
    | select(.conclusion != "success" and .conclusion != "skipped")
    | "\(.id) \(.conclusion) \(.steps | length) \(.name)"') || { echo "GitHub does not say anything about its jobs"; exit 1; }
if [ -z "$jobs" ]; then echo "nothing is missing"; exit 0; fi

while read -r id how steps name; do
    # A run that somebody has stopped, or a newer one has replaced, has such jobs as well.
    if [ "$how" != cancelled ] || [ "$steps" != 0 ] ||
        ! gh api "repos/$GITHUB_REPOSITORY/check-runs/$id/annotations" --jq '.[].message' | grep -q 'not acquired by Runner'; then
        echo "not again: $name ($how)"
        exit 0
    fi
done <<< "$jobs"

gh api -X POST "$at/rerun-failed-jobs" > /dev/null || { echo "GitHub does not start them again"; exit 1; }
echo "again, because there was no machine: $(sed 's/^[0-9]* [a-z]* [0-9]* //' <<< "$jobs" | tr '\n' ';' | sed 's/;$//; s/;/, /g')"
