#!/bin/bash
# The passwords that programs keep for somebody (tools/keys): the file, damaged ones among
# them, the service that has it open, and the command on a terminal. That it opens with the
# login and follows a new password is in the suite `login`.
#
# Linux only, like OMG OS programs.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "Passwords that programs keep (tools/keys)"

if ! omg_linux; then
    echo "  - skipped (Linux only)"
    end_suite
fi

W="$TMPDIR_TEST/keys"
mkdir -p "$W/run"
chmod 700 "$W/run"
export HOME="$W" XDG_RUNTIME_DIR="$W/run"
unset XDG_DATA_HOME OMG_KEYS

for part in tools/keys/keys tests/keys/check; do
    assert_eq "omg --check finds nothing wrong with $part" "" "$("$OMG_NATIVE" --check "$part.omg" 2>&1)"
    "$OMG_NATIVE" --build "$part.omg" "$W/${part##*/}" > "$W/build" 2>&1 || cat "$W/build"
done
OMG_KEYS_FILE="$W/keys.json" timeout 100 "$W/check" "$W/keys" "$W/run" > "$W/out" 2>&1
assert_eq "they are kept, opened, shut and forgotten" "55 right, 0 wrong" "$(cat "$W/out")"

end_suite
