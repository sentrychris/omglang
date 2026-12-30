#!/bin/bash
# After a release: keeps what later versions are held to (tests/kept/README.md).
#
#   tests/kept/keep.sh v0.4.0 v0.3.0     the tag of the release and of the one before it
#
# X.Y.Z.tar.gz gets the conformance programs that the one before did not have, or not like this, and
# all that programs there import. names.txt gets what programs can use: options, builtins, kinds of
# errors, std/. names-changed.txt begins anew.

set -eu
cd "$(dirname "${BASH_SOURCE[0]}")/../.."

new="$1" before="$2" version="${1#v}"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

git archive "$new" src std tests/conformance | tar xf - -C "$work"

{
    git diff --name-only --diff-filter=d "$before" "$new" -- tests/conformance
    git ls-tree -r --name-only "$new" tests/conformance | grep '^tests/conformance/[^/]*/' | grep -v '^tests/conformance/fail/'
} | sort -u > "$work/files"
# With nothing in it that differs from day to day, so that the same files give the same archive.
(cd "$work" && tar cf - --sort=name --mtime=2026-01-01 --owner=0 --group=0 --numeric-owner -T files) | gzip -9n > "tests/kept/$version.tar.gz"
[ -f "tests/kept/$version.txt" ] || echo "# Programs of $version that do something else now, with the reason." > "tests/kept/$version.txt"

{
    echo "# What programs could use of $version. Made by tests/kept/keep.sh."
    bin/omg tests/kept/names.omg "$work"
} > tests/kept/names.txt
echo "# What of names.txt is gone or is called otherwise now, with the reason." > tests/kept/names-changed.txt
echo "$(wc -l < "$work/files") files of $version, $(grep -vc '^#' tests/kept/names.txt) names"
