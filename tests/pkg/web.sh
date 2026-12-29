#!/bin/bash
# tests/pkg/web.sh [REF]
#
# omg-pkg with real servers on the internet, which tests/pkg.sh only
# imitates. Nobody runs this by itself: servers change, refuse and break, and
# none of that is a fault of OMG. Run it after changing how packages are
# fetched. Every server is asked once or twice, and nothing is sent to it.
#
#   - tags of public repositories on four hosts, compared file by file with
#     what git gets from there. The bytes are compared through their SHA-1.
#   - a repository that is no package
#   - a list of packages on a web host for static files: tests/pkg/site of
#     this repository, at REF (main when it is not said)

set -u
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
source tests/lib.sh
require_native_toolchain
REF="${1:-main}"
START=$(date +%s)
W="$TMPDIR_TEST/web"
mkdir -p "$W/project"
section "Packages over the internet"

# built at the same time; none needs another one
"$OMG_NATIVE" --build tools/pkg/pkg.omg "$W/omg-pkg" > /dev/null 2>&1 &
"$OMG_NATIVE" --build tests/pkg/gitfiles.omg "$W/gitfiles" > /dev/null 2>&1 &
wait
[ -x "$W/omg-pkg" ] && [ -x "$W/gitfiles" ] || { fail "it builds"; finish_tests; exit 1; }

# `compare NUMBER ADDRESS TAG`: what differs is in $W/NUMBER.diff.
compare() {
    local dir="$W/clone$1"
    if ! git -c advice.detachedHead=false clone -q --bare --depth 1 --branch "$3" "$2" "$dir" 2> "$W/$1.git"; then
        echo "git itself cannot: $(tail -n 1 "$W/$1.git")" > "$W/$1.diff"
        return
    fi
    git -C "$dir" -c core.quotePath=false ls-tree -r HEAD | sed -e 's/^120000 blob [0-9a-f]*/link/' -e 's/^160000 commit [0-9a-f]*/other/' -e 's/^[0-9]* blob //' | tr '\t' ' ' > "$W/$1.want"
    "$W/gitfiles" "$2" "$3" 2> "$W/$1.err" | tr -d '\r' > "$W/$1.got"
    diff "$W/$1.want" "$W/$1.got" > "$W/$1.diff" 2>&1 || cat "$W/$1.err" >> "$W/$1.diff"
}
places="https://github.com/BurntSushi/toml v1.4.0
https://github.com/google/leveldb 1.23
https://gitlab.com/gitlab-org/cli v1.40.0
https://git.sr.ht/~sircmpwn/scdoc 1.11.2
https://bitbucket.org/atlassian/aui 9.3.13
https://github.com/sentrychris/omglang v0.2.0"
n=0
while read -r address tag; do
    n=$((n + 1))
    compare $n "$address" "$tag" &
done <<< "$places"
wait
n=0
while read -r address tag; do
    n=$((n + 1))
    if [ -s "$W/$n.want" ] && [ ! -s "$W/$n.diff" ]; then
        pass "$address at $tag: $(wc -l < "$W/$n.want" | tr -d ' ') files, as git has them"
    else
        fail "$address at $tag" "$(head -n 6 "$W/$n.diff")"
    fi
done <<< "$places"

export XDG_CONFIG_HOME="$W/config" XDG_CACHE_HOME="$W/cache" XDG_DATA_HOME="$W/data" HOME="$W" LOCALAPPDATA="$W/local" OMG="$OMG_NATIVE"
pkg() {
    out=$(cd "$W/project" && "$W/omg-pkg" "$@" 2>&1 < /dev/null | tr -d '\r')
}
says() {
    case "$out" in *"$2"*) pass "$1" ;; *) fail "$1" "wanted: $2
$out" ;; esac
}
printf '' > "$W/project/omg.toml"
pkg add https://github.com/BurntSushi/toml
says "a repository that is no package" "is no package: it has no omg.toml"
pkg add https://github.com/BurntSushi/there-is-no-such-repository
says "a repository that is not there" "there is no repository at"
pkg source add sample "https://raw.githubusercontent.com/sentrychris/omglang/$REF/tests/pkg/site" --key RWQt4JW7D6teljO3rDYRwrpK9KYCND96c2VYyePsaxExESNk0idWafuJ
says "a list on a web host" "sample is known now: 2 packages"
pkg add ruler@1.0
says "a package from there" "+ ruler 1.0.0"
pkg install wheels
says "a program from there" "wheels 2.0.0 is installed"
if [ -n "$OMG_WINDOWS" ]; then wheels="$W/local/omg/bin/wheels"; else wheels="$W/.local/bin/wheels"; fi
out=$("$wheels" four | tr -d '\r')
says "which works" "(oooo)"
finish_tests
