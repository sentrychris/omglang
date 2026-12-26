#!/bin/bash
# The readers of music in tools/audio: MP3, FLAC, Ogg Vorbis, Opus, AAC, Apple
# Lossless, AC-3, WAV, AIFF, and what files say about themselves.
#
# tests/audio/audio_test.omg does the testing: tests/audio/README.md says
# where the files come from and with what they were compared.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

AU_W="$TMPDIR_TEST/audio"
mkdir -p "$AU_W/vm"

section "Music files (tools/audio)"

au() { "$@" 2>&1 | tr -d '\r'; }

# On the VM a few of the files, beside the build.
{
    au "$OMG_NATIVE" --vm tests/audio/audio_test.omg "$AU_W/vm" --sums tests/audio/few.txt
    au "$OMG_NATIVE" --vm tests/audio/audio_test.omg "$AU_W/vm" --tags tests/audio/tags/list.txt
} > "$AU_W/vm.txt" &
au_vm=$!
"$OMG_NATIVE" --build tests/audio/audio_test.omg "$AU_W/audio_test" >/dev/null 2>&1
if is_executable "$AU_W/audio_test"; then
    pass "the tests build"
else
    fail "the tests build"
fi
au_out=$(au "$AU_W/audio_test" "$AU_W")
au_summary=$(printf '%s\n' "$au_out" | sed -n 's/^PASS \[audio\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
if [ -n "$au_summary" ]; then
    pass "songs, jumps, titles and broken files: $au_summary checks"
else
    fail "songs, jumps, titles and broken files" "$(printf '%s\n' "$au_out" | tail -n 11 | cut -c 1-2000)"
fi

AU_FEW="[15, []] [15, []]"
wait $au_vm
assert_eq "the same sound and titles on the VM" "$AU_FEW" "$(tr '\n' ' ' < "$AU_W/vm.txt" | sed 's/ $//')"
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js tests/audio/audio_test.omg "$AU_W/audio_test.js" >/dev/null 2>&1
    mkdir -p "$AU_W/js"
    assert_eq "... and as JavaScript" "$AU_FEW" \
        "$({
            au node "$AU_W/audio_test.js" "$AU_W/js" --sums tests/audio/few.txt
            au node "$AU_W/audio_test.js" "$AU_W/js" --tags tests/audio/tags/list.txt
        } | tr '\n' ' ' | sed 's/ $//')"
fi
