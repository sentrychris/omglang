#!/bin/bash
# The toolchain rebuilds itself, and gets the same toolchain. This
# replaces bin/omg while it runs, so no other suite can run beside it.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

section "The toolchain rebuilds itself"

# The toolchain should be able to rebuild itself with nothing else
# involved. We trigger a fresh build and check the resulting binary
# runs, and that it is at its fixed point: the C that `omg` writes for
# its own source must be the same before and after the rebuild. (The C
# is compared, not the binary, because the binary records the absolute
# paths of its sources and so differs from one checkout to the next.)
"$OMG_NATIVE" --emit-c "$REPO_ROOT/src/omg.omg" "$TMPDIR_TEST/self-before.c" >/dev/null 2>&1
build_out=$("$REPO_ROOT/scripts/build.sh" 2>&1)
if echo "$build_out" | grep -q "Self-rebuild"; then
    pass "build script chose self-rebuild path"
else
    fail "build script didn't self-rebuild" "$build_out"
fi

if "$OMG_NATIVE" --help >/dev/null 2>&1; then
    pass "rebuilt omg works"
else
    fail "rebuilt omg is broken"
fi
"$OMG_NATIVE" --emit-c "$REPO_ROOT/src/omg.omg" "$TMPDIR_TEST/self-after.c" >/dev/null 2>&1
if [ -s "$TMPDIR_TEST/self-before.c" ] && cmp -s "$TMPDIR_TEST/self-before.c" "$TMPDIR_TEST/self-after.c"; then
    pass "self-rebuild is a fixed point (omg writes the same C for itself)"
else
    fail "self-rebuild is not a fixed point" \
         "bin/omg was built from older sources; run scripts/build.sh and commit"
fi

# Where omg writes the executable itself there is a stronger statement:
# rebuilding again gives the same file, byte for byte.
case "$(omg_default_target)" in
    linux-x64|linux-arm64|windows-x64)
        cp "$OMG_NATIVE" "$TMPDIR_TEST/omg-rebuilt-once"
        "$REPO_ROOT/scripts/build.sh" >/dev/null 2>&1
        if cmp -s "$OMG_NATIVE" "$TMPDIR_TEST/omg-rebuilt-once"; then
            pass "a second rebuild is byte-identical"
        else
            fail "a second rebuild is byte-identical"
        fi ;;
esac
