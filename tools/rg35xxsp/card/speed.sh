#!/usr/bin/env bash
# speed.sh NEW [OLD]: how many ARM instructions the emulators take, before a card gets NEW.
#
#   QEMU=.../qemu-aarch64 PLUGIN=.../libinsn.so tools/rg35xxsp/card/speed.sh DIR/omgos OLD/omgos
#
# NEW and OLD are the programs that build.sh leaves in its directory. Each runs the first game
# of each kind, 240 pictures long. More than 10 % more than OLD is an error: something is wrong
# with how it was built. On 2026-12-26 a card had a program that an older bin/omg had written.
# It worked, passed all tests, and was three times slower, which a player noticed first.
#
# QEMU 10.2: ../configure --target-list=aarch64-linux-user --enable-plugins; the plugin is
# tests/tcg/plugins/libinsn.so there. Instructions are the same on a busy computer, times not.
set -euo pipefail
[ $# -ge 1 ] && [ -n "${QEMU:-}" ] && [ -n "${PLUGIN:-}" ] || { sed -n '2,13p' "$0"; exit 2; }
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
count() {
    local program
    program=$(realpath "$1")
    (cd "$dir" && "$QEMU" -plugin "$PLUGIN" -d plugin -D "$dir/log" "$program" --measure > /dev/null)
    sed -n 's/^total insns: //p' "$dir/log"
}
new=$(count "$1")
echo "$1: $((new / 1000000)) million instructions"
[ $# -gt 1 ] || exit 0
old=$(count "$2")
echo "$2: $((old / 1000000)) million, so it takes $((new * 100 / old)) %"
[ $((new * 100 / old)) -le 110 ] || { echo "speed.sh: too slow" >&2; exit 1; }
