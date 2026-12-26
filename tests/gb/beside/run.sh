#!/usr/bin/env bash
# Plays games with random buttons in tools/gb and in another emulator, and
# compares the pictures. Not a part of tests/run.sh: it needs SameBoy's source
# or mGBA's library, and games. README.md says how.
#
#   run.sh SEED PICTURES EVERY WINDOW GAME...
#
# SAMEBOY names the directory with SameBoy's source and its built start
# programs, OUT where the programs and pictures go (tmpfs is best: a picture
# has 46 or 77 KB). JOBS run at the same time (4).
set -eu
cd "$(dirname "$0")"
OMG=${OMG:-../../../bin/omg}
OUT=${OUT:-/tmp/beside}
SAMEBOY=${SAMEBOY:-}
[ $# -ge 5 ] || { sed -n 's/^# \{0,1\}//; 2,13p' "$0" >&2; exit 2; }
export SEED=$1 PICTURES=$2 EVERY=$3 WINDOW=$4 OUT
export BOOT_ROMS=${BOOT_ROMS:-$SAMEBOY/build/bin/BootROMs}
shift 4
mkdir -p "$OUT"
"$OMG" --build play.omg "$OUT/play" > /dev/null
cc -O2 -o "$OUT/near" near.c
if printf '%s\n' "$@" | grep -q '\.gba$'; then cc -O2 -o "$OUT/mgba" mgba.c -lmgba; fi
if printf '%s\n' "$@" | grep -qv '\.gba$'; then
    [ -n "$SAMEBOY" ] || { echo "SAMEBOY has to name the source of SameBoy" >&2; exit 2; }
    # shellcheck disable=SC2046
    cc -O2 -w -std=gnu11 -D_GNU_SOURCE -DGB_INTERNAL -DGB_VERSION='""' -DGB_COPYRIGHT_YEAR='""' \
        -DGB_DISABLE_TIMEKEEPING -DGB_DISABLE_REWIND -DGB_DISABLE_DEBUGGER -DGB_DISABLE_CHEATS \
        -DGB_DISABLE_CHEAT_SEARCH -I "$SAMEBOY" -o "$OUT/sameboy" sameboy.c \
        $(ls "$SAMEBOY"/Core/*.c | grep -v 'workboy\|debugger\|symbol\|cheat\|sm83_disass\|rewind') -lm
fi
one() {
    dir=$(mktemp -d "$OUT/game.XXXXXX")
    case $1 in
        *.gba) other=mgba dots=38400 steps=1 ;;
        *) other=sameboy dots=23040 steps=3 ;;
    esac
    result="no pictures"
    if timeout 300 "$OUT/play" "$1" "$PICTURES" "$EVERY" "$SEED" "$dir/ours" &&
       timeout 300 "$OUT/$other" "$1" "$PICTURES" "$EVERY" "$SEED" "$dir/theirs"; then
        result=$("$OUT/near" "$dir/ours" "$dir/theirs" $dots "$WINDOW" $steps || true)
    fi
    echo "$(basename "$1") $result"
    if [ -n "${KEEP:-}" ]; then echo "$dir"; else rm -r "$dir"; fi
}
export -f one
printf '%s\0' "$@" | xargs -0 -P "${JOBS:-4}" -I{} bash -c 'one "$1"' _ {}
