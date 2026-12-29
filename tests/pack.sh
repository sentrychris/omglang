#!/bin/bash
# std/deflate, std/zlib, std/gzip and std/zstd against other programs: zlib and
# libzstd by way of python3, the commands gzip and zstd, and node.
#
# tests/pack/pack.omg does what tests/pack/compare.py and compare.js ask, which make up
# the data, pack it, damage it, and compare what comes back. What needs nobody else is in
# stdlib_pack.omg and stdlib_zstd.omg in tests/conformance. TEST_PACK_JOBS=40000 makes this one longer.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

PK_W="$TMPDIR_TEST/pack"
PK_JOBS="${TEST_PACK_JOBS:-3000}"
mkdir -p "$PK_W/py" "$PK_W/js"

section "Packing (std/deflate, std/zlib, std/gzip, std/zstd)"

if ! build_for_test tests/pack/pack.omg "$PK_W/pack" > "$PK_W/build" 2>&1; then
    fail "the program for the tests builds" "$(tail -n 5 "$PK_W/build")"
    return 0 2>/dev/null || exit 1
fi

# pk_look <who> <file with what it printed> <how it ended>: a check for each of its lines.
pk_look() {
    local line
    while IFS= read -r line; do
        case "$line" in
            "fine: "*) pass "${line#fine: }" ;;
            "skipped: "*) echo "  - ${line#skipped: }" ;;
        esac
    done < <(tr -d '\r' < "$2")
    [ "$3" = 0 ] || fail "$1 says the same" "$(tail -n 5 "$2" | cut -c1-600)"
}

pk_python=""
if command -v python3 > /dev/null; then
    python3 -I tests/pack/compare.py "$PK_W/pack" "$PK_W/py" 1 "$PK_JOBS" > "$PK_W/py/said" 2>&1 &
    pk_python=$!
else
    echo "  - python3 is not here, and with it zlib, libzstd, gzip and zstd"
fi
if command -v node > /dev/null; then
    node tests/pack/compare.js "$PK_W/pack" "$PK_W/js" $((PK_JOBS / 4)) > "$PK_W/js/said" 2>&1
    pk_look "node" "$PK_W/js/said" $?
else
    echo "  - node is not here"
fi
if [ -n "$pk_python" ]; then
    wait "$pk_python"
    pk_look "python3" "$PK_W/py/said" $?
fi
