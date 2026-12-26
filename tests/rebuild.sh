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
# its own source must be the same before and after the rebuild. (The C,
# as that also says so where omg does not write executables itself.)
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
    linux-*|windows-*|macos-*)
        cp "$OMG_NATIVE" "$TMPDIR_TEST/omg-rebuilt-once"
        "$REPO_ROOT/scripts/build.sh" >/dev/null 2>&1
        if cmp -s "$OMG_NATIVE" "$TMPDIR_TEST/omg-rebuilt-once"; then
            pass "a second rebuild is byte-identical"
        else
            fail "a second rebuild is byte-identical"
        fi ;;
esac

# The two binaries in git were written on somebody else's computer, in
# another folder and maybe by another system. This one, whichever it is,
# writes the same two. That can only be asked when the source is the one
# that they are from.
section "This system writes the omg and omg.exe that are in git"

in_git() { git -C "$REPO_ROOT" show "HEAD:bin/$1" 2>/dev/null; }
if [ "$(in_git SOURCES.sha256 | tr -d '\r\n ')" != "$("$REPO_ROOT/scripts/sources-hash.sh")" ]; then
    echo "  (the source here is not that of the last commit)"
else
    for file in omg omg.exe; do
        [ "$file" = omg ] && target=linux-x64 || target=windows-x64
        in_git "$file" > "$TMPDIR_TEST/in-git-$file"
        "$OMG_NATIVE" --build "$REPO_ROOT/src/omg.omg" "$TMPDIR_TEST/here-$file" --target "$target" >/dev/null 2>&1
        if cmp -s "$TMPDIR_TEST/in-git-$file" "$TMPDIR_TEST/here-$file"; then
            pass "bin/$file, byte for byte"
        else
            fail "bin/$file, byte for byte" "scripts/check-bin.sh says more"
        fi
    done
fi
