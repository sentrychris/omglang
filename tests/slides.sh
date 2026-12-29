#!/bin/bash
# Presentations, tools/apps/slides: reading, drawing and writing. There is no window yet.
#
# tests/slides/README.md says how to compare any presentations with LibreOffice.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

SL_W="$TMPDIR_TEST/slides"
mkdir -p "$SL_W/files"

section "Presentations (tools/apps/slides)"

if build_for_test tests/slides/files_test.omg "$SL_W/files_test" >/dev/null 2>&1; then
    out=$(env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts OMG_LANGUAGES=tools/lang/data OMG_LANGUAGE=en "$SL_W/files_test" "$SL_W/files" 2>&1 | tr -d '\r')
    summary=$(printf '%s\n' "$out" | sed -n 's/^PASS \[[a-z: ]*\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
    if [ -n "$summary" ]; then
        pass ".pptx and .odp read, .pptx written, slides moved, copied and deleted: $summary checks"
    else
        fail ".pptx and .odp read, .pptx written" "$(printf '%s\n' "$out" | tail -n 25)"
    fi
else
    fail "files_test builds"
fi
