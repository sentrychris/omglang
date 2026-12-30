#!/bin/bash
# Random programs for hours, every kind of them in turn, and counted. Before a release there
# should be 100,000 since the last change of src/ (docs/production.md).
#
#     tests/fuzz/long.sh MINUTES [DIR]
#
# DIR (default /tmp/omg-fuzz-long) keeps count.txt, one line for every 40 programs, and what
# failed, so it can be stopped and started again, or run twice at once. OMG_NATIVE is the omg to
# test (default bin/omg), FUZZ_WAYS the ways (default vm,built,js,check; c takes a hundred times
# as long). At the end it says how many programs this omg has had.
set -u
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
[ $# -ge 1 ] || { sed -n '2,12s/^# \{0,1\}//p' "$0"; exit 2; }
omg=$(realpath "${OMG_NATIVE:-bin/omg}")
dir=${2:-/tmp/omg-fuzz-long}
ways=${FUZZ_WAYS:-vm,built,js,check}
end=$(($(date +%s) + $1 * 60))
mkdir -p "$dir"
work=$(mktemp -d "$dir/work.XXXXXX")
trap 'rm -rf "$work"' EXIT
which=$(sha256sum "$omg" | cut -c1-16)
"$omg" --build tests/fuzz/fuzz.omg "$work/fuzz" > /dev/null || exit 2

while [ "$(date +%s)" -lt "$end" ]; do
    for kind in "--cases 12" "--loops 8" "--sure 6" "--fields 6" "--typed 3" "--coroutines 4" "--cases 12 --with operators,generators,keys,names" "--imports 5" "--small 6" "--coroutines 4 --with generators"; do
        # One that nobody had yet: ms since 1970. 40 programs take more than 40 of them.
        seed=$(($(date +%s%N) / 1000000))
        # shellcheck disable=SC2086
        "$work/fuzz" programs --seed "$seed" --count 40 $kind --ways "$ways" --omg "$omg" --dir "$work/programs" > "$work/log" 2>&1
        code=$?
        echo "$which $code 40 $seed $ways $kind" >> "$dir/count.txt"
        if [ $code != 0 ]; then
            mv "$work/log" "$dir/failed-$seed.txt"
            echo "failed: fuzz programs --seed $seed --count 40 $kind --ways $ways ($dir/failed-$seed.txt)"
        fi
        rm -rf "$work/programs"
    done
done
awk -v omg="$which" '$1 == omg { n += $3; if ($2 != 0) failed++ } END { printf "%d programs with this omg, %d of %d runs failed\n", n, failed, n / 40 }' "$dir/count.txt"
! awk -v omg="$which" '$1 == omg && $2 != 0' "$dir/count.txt" | grep -q .
