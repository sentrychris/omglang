#!/bin/bash
# benchmarks/desktop/run.sh [ROUNDS]: how many whole pictures a program can show
# in a second, in windows of 1920x1080 and 3840x2160 (pictures.omg). The screen is
# a file in memory, so this is all of the way but the graphics card. The best of
# ROUNDS (3) rounds. OMG names the compiler, SIZES and WAYS other sizes and ways.
# With FILM=holiday.mp4: how many of its pictures the film player shows in time in
# LONG (8) seconds on all of such a screen (film.omg). One without sound says most.
set -u
cd "$(dirname "$0")/../.."
OMG="${OMG:-bin/omg}"
W=$(mktemp -d /dev/shm/pictures.XXXXXX)
trap 'rm -rf "$W"' EXIT
"$OMG" --build tools/desktop/server/server.omg "$W/server" > /dev/null || exit 1
"$OMG" --build "${PROGRAM:-benchmarks/desktop/pictures.omg}" "$W/pictures" > /dev/null || exit 1
[ -z "${FILM:-}" ] || "$OMG" --build benchmarks/desktop/film.omg "$W/film" > /dev/null || exit 1
[ -z "${FILM:-}" ] || FILM=$(realpath "$FILM") || exit 1
mkdir -p "$W/sys/class/graphics/fb0" "$W/dev/input" "$W/home" "$W/run"
echo 32 > "$W/sys/class/graphics/fb0/bits_per_pixel"
export HOME="$W/home" XDG_RUNTIME_DIR="$W/run" XDG_CONFIG_HOME=/nowhere XDG_DATA_DIRS=/nowhere OMG_FONTS="$PWD/tools/draw/fonts"
unset DISPLAY XAUTHORITY OMG_SCALE XDG_DATA_HOME
for size in ${SIZES:-1920x1080 3840x2160}; do
    echo "${size/x/,}" > "$W/sys/class/graphics/fb0/virtual_size"
    echo $((${size%x*} * 4)) > "$W/sys/class/graphics/fb0/stride"
    if [ -n "${FILM:-}" ]; then
        for _ in $(seq "${1:-3}"); do
            : > "$W/dev/fb0"
            timeout 60 "$W/server" --screen --devices "$W" --session "$W/film" "$FILM" "${LONG:-8}" < /dev/null | grep "pictures shown"
        done | sort -t: -k2 -rn | head -1
        continue
    fi
    for way in ${WAYS:-straight drawn}; do
        for _ in $(seq "${1:-3}"); do
            : > "$W/dev/fb0"
            timeout 60 "$W/server" --screen --devices "$W" --session "$W/pictures" "$way" 3 < /dev/null | grep "pictures/s"
        done | sort -t: -k2 -rn | head -1
    done
done
