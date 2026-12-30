#!/usr/bin/env bash
# Which programs of an older release does a newer omg refuse? They are checked (omg --check), not run.
#
#   tests/kept/after-upgrade.sh RELEASE OMG [PROCESSORS]      such as: tests/kept/after-upgrade.sh v0.3.0 bin/omg 3
#
# RELEASE is a tag or a commit. All programs in its tests/, tools/, examples/ and benchmarks/ are checked with OMG. What it
# refuses is checked with the omg of the release too, and what that refused already does not count (raw-mode programs, mostly).
# Prints each refusal with its reason, then a summary. Exit code 1 when there are any. About 4 minutes of one processor.
set -euo pipefail
release=$1; omg=$(realpath "$2"); many=${3:-3}
work=$(mktemp -d); trap 'rm -r -- "$work"' EXIT
mkdir "$work/old"; git archive "$release" | tar -x -C "$work/old"
cd "$work/old"; chmod +x bin/omg
find tests tools examples benchmarks -name '*.omg' | sort > "$work/files"
one() {  # omg file: its name and the reason in one line, if it is refused
    out=$("$1" --check "$2" 2>&1) || printf '%s\t%s\n' "$2" "$(printf %s "$out" | head -n 2 | tr '\n' ' ' | cut -c1-300)"
}
export -f one
refused() { xargs -P "$many" -I{} bash -c 'one "$0" "$1"' "$1" {} < "$2" | sort; }
refused "$omg" "$work/files" > "$work/new"
cut -f1 "$work/new" > "$work/again"
refused "$PWD/bin/omg" "$work/again" | cut -f1 > "$work/before"
grep -vFxf "$work/before" "$work/again" > "$work/names" || true
awk -F'\t' 'NR==FNR { new[$1]; next } $1 in new' "$work/names" "$work/new" | tee "$work/shown"
echo "$(wc -l < "$work/files") programs of $release, $(wc -l < "$work/names") refused that $release took itself," \
     "for $(cut -f2 "$work/shown" | sort -u | grep -c . || true) reasons"
[ ! -s "$work/names" ]
