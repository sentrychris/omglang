#!/bin/bash
# Fail if the binaries checked into bin/ were not built from
# the sources in src/ as they are now.
#
# The binaries are committed so that a fresh clone has a working native
# toolchain with nothing else installed: `omg` for Linux x86-64
# and `omg.exe` for Windows x86-64. That only holds if they are rebuilt
# whenever their sources change, and nothing used to check it: they
# could (and did) fall several fixes behind the sources.
#
# build.sh stamps each binary with a hash of the sources it was built
# from (SOURCES.sha256 for omg, SOURCES-windows.sha256 for omg.exe);
# this compares both stamps with the sources.
#
# Then it builds both again and compares them, byte for byte: what `omg`
# writes depends on nothing but the source, not on the folder, the system or
# the way `omg` itself was built. A stamp anybody can write; the bytes are
# those of the source or they are not.
#
# A binary that writes a copy of itself whatever the source says would pass
# that. So `--since COMMIT` starts from the binary that was there at COMMIT
# and goes through the commits after it: each one that changes bin/ has to
# hold what the binary before it makes of the source in that commit. CI does
# this for every pull request, from main.
#
# Usage: scripts/check-bin.sh [--stamps | --since COMMIT]
#        --stamps: compare the hashes only (no time at all; the rest takes
#        about 6 seconds, and as much for each commit since COMMIT)
# Exit codes: 0 current, 1 stale or never stamped, 2 cannot be checked here.
set -u
cd "$(dirname "$0")/.."

HOW=${1:-}
SINCE=${2:-}
case "$HOW" in
    ""|--stamps) [ $# -le 1 ] || HOW=wrong ;;
    --since) [ $# = 2 ] || HOW=wrong ;;
    *) HOW=wrong ;;
esac
if [ "$HOW" = wrong ]; then
    echo "usage: scripts/check-bin.sh [--stamps | --since COMMIT]"
    exit 2
fi

want=$(scripts/sources-hash.sh) || exit 1
stale=0

check() {
    local binary="$1" stamp="$2" have
    have=$(tr -d '\r\n ' < "$stamp" 2>/dev/null)
    if [ ! -f "bin/$binary" ]; then
        echo "bin/$binary is missing."
        stale=1
    elif [ "$want" = "$have" ]; then
        echo "bin/$binary is current ($want)"
    else
        echo "bin/$binary is stale: it was not built from the current src."
        echo "  sources hash now: $want"
        echo "  built from:       ${have:-<no stamp>}"
        stale=1
    fi
}

check omg     bin/SOURCES.sha256
check omg.exe bin/SOURCES-windows.sha256

for f in omg_rt.h raw_rt.h omg_rt.js x64/core.omg x64/float.omg x64/elementary.omg x64/builtins.omg x64/ciphers.omg x64/numbers.omg x64/coroutines.omg x64/linux.omg x64/macos.omg x64/windows.omg; do
    if ! cmp -s "src/runtime/$f" "bin/$f"; then
        echo "bin/$f differs from src/runtime/$f"
        stale=1
    fi
done

# The standard library is copied as it is, so the two folders must hold
# the same files, but for ui.omg (see build.sh).
if ! std_diff=$(diff -r -x ui.omg std bin/std 2>&1); then
    echo "bin/std differs from std:"
    printf '%s\n' "$std_diff" | grep -E '^(diff|Only in|Binary)' | sed 's/^/  /'
    stale=1
fi

if [ "$stale" != 0 ]; then
    echo
    echo "Rebuild and commit the result, on Linux x86-64 (that builds omg.exe"
    echo "too, and needs nothing installed):"
    echo "  scripts/build.sh"
    echo "  git add bin"
    exit 1
fi
[ "$HOW" = --stamps ] && exit 0

# === The bytes ============================================================

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

# An omg that runs here, of those in the folder $1: `omg` is for Linux
# in git, and for ARM or macOS where somebody has put that one there.
omg_in() {
    local f
    for f in "$1/omg" "$1/omg.exe"; do
        [ -f "$f" ] && "$f" --version >/dev/null 2>&1 && { echo "$f"; return 0; }
    done
    return 1
}

# made SOURCE OMG OUT: what OMG makes of the source in the folder SOURCE,
# OUT/omg and OUT/omg.exe. In two steps, as scripts/build.sh does it: OMG is
# maybe older than this source and writes other code, but the omg that it
# writes does what this source says.
made() {
    local source="$1" omg="$2" out="$3"
    mkdir -p "$out/first/x64"
    cp "$source"/src/runtime/x64/*.omg "$out/first/x64/"
    # Beside omg comes before the folder that this runs in: that one has the std/ of today.
    cp -r "$source/std" "$out/first/std"
    # .exe does no harm where it means nothing. Where omg goes through C the
    # first step would take minutes: there $2 has to be from this source.
    if "$omg" --help | grep -q "default here: c"; then
        cp "$omg" "$out/first/omg.exe" || return 1
    else
        "$omg" --build "$source/src/omg.omg" "$out/first/omg.exe" >/dev/null || return 1
    fi
    "$out/first/omg.exe" --build "$source/src/omg.omg" "$out/omg" --target linux-x64 >/dev/null &&
    "$out/first/omg.exe" --build "$source/src/omg.omg" "$out/omg.exe" --target windows-x64 >/dev/null
}

# same FOLDER OUT NAME: are the two binaries in FOLDER those in OUT?
same() {
    local f
    for f in omg omg.exe; do
        if cmp -s "$1/$f" "$2/$f"; then
            echo "$3: bin/$f is what the source gives, byte for byte"
        else
            echo "$3: bin/$f is not what the source gives"
            stale=1
        fi
    done
}

if [ "$HOW" = --since ]; then
    trusted="$WORK/start/bin"
    mkdir -p "$WORK/start"
    git archive "$SINCE" bin | tar -x -C "$WORK/start" || exit 2
    n=0
    for commit in $(git rev-list --reverse "$SINCE..HEAD" -- bin/omg bin/omg.exe); do
        n=$((n + 1))
        here="$WORK/$n"
        mkdir -p "$here/made"
        git archive "$commit" bin src std | tar -x -C "$here" || exit 2
        omg=$(omg_in "$trusted") || { echo "The binaries at $SINCE do not run here."; exit 2; }
        if made "$here" "$omg" "$here/made"; then
            same "$here/bin" "$here/made" "$(git log -1 --format=%h "$commit")"
        else
            echo "$(git log -1 --format=%h "$commit"): the binary before it cannot build this source"
            stale=1
        fi
        trusted="$here/bin"
    done
    [ "$n" = 0 ] && echo "bin/ has not changed since $SINCE"
elif omg=$(omg_in bin); then
    # The two for x86-64 as git has them, where bin/omg is one for this machine.
    mkdir -p "$WORK/have" "$WORK/made"
    cp bin/omg.exe "$WORK/have/"
    case "$(head -c 20 bin/omg 2>/dev/null | od -An -tx1 | tr -d ' \n')" in
        7f454c46*3e00) cp bin/omg "$WORK/have/" ;;
        *) git show HEAD:bin/omg > "$WORK/have/omg" || exit 2 ;;
    esac
    made . "$omg" "$WORK/made" || exit 1
    same "$WORK/have" "$WORK/made" "Built again"
else
    echo "No omg in bin/ runs here, so nobody has compared the bytes."
    exit 2
fi

if [ "$stale" != 0 ]; then
    echo
    echo "scripts/build.sh writes them on Linux x86-64. If it has, and this still"
    echo "differs, then the binary in bin/ is not from this source."
    exit 1
fi
exit 0
