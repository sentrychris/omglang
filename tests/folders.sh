#!/bin/bash
# Folders of other computers (tools/folders): over SSH, and the shared folders of Windows, a
# NAS or Samba.
#
#   1. The parts by themselves (tests/folders/parts.omg).
#   2. The window, with a program behind it that only pretends (tests/folders/window_test.omg).
#   3. Servers that answer nonsense: talks with OpenSSH and Samba that were recorded, with
#      something wrong in them (tests/folders/damaged.omg).
#   4. Mounted folders beside an ordinary disk (tests/folders/mounted.sh): random calls must
#      give the same. Phones on USB that do not exist (tests/usb) are among them. That needs root, on GitHub's machines through sudo, and Samba for a part.
#
# Linux only: folders are mounted with FUSE.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "Folders of other computers (tools/folders)"

if [ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ]; then
    echo "  - skipped (Linux only)"
    end_suite
fi

W="$TMPDIR_TEST/folders"
mkdir -p "$W/bin"

assert_eq "omg --check finds nothing wrong with omg-folder" "" "$("$OMG_NATIVE" --check tools/folders/folder.omg 2>&1)"
assert_contains "omg-folder builds" "built" "$("$OMG_NATIVE" --build tools/folders/folder.omg "$W/bin/omg-folder" 2>&1)"
for part in parts damaged inmemory between neighbours window_test; do
    assert_contains "$part.omg builds" "built" "$("$OMG_NATIVE" --build "tests/folders/$part.omg" "$W/bin/$part" 2>&1)"
done
{ cat tests/fixtures/os/rawlib.omg; tail -n +2 tests/folders/calls.omg; } > "$W/calls.omg"
assert_contains "calls.omg builds" "built" "$("$OMG_NATIVE" --build --raw "$W/calls.omg" "$W/bin/calls" 2>&1)"

# Each line is a check of its own.
while IFS= read -r line; do
    case "$line" in
        *FAILED*|*Error*|*Traceback*|*"exit code "[1-9]*) fail "by itself: ${line%%: FAILED*}" "$line" ;;
        *) pass "by itself: $line" ;;
    esac
done < <("$W/bin/parts" "$W/phone" 2>&1; echo "it got to the end, exit code $?")

section "Folders: the window"
export OMG_FONTS="$REPO_ROOT/tools/draw/fonts" OMG_SCALE=1 OMG_THEME=light USER=somebody
while IFS= read -r line; do
    case "$line" in
        *FAILED*|*Error*|*Traceback*|*"exit code "[1-9]*) fail "in the window: ${line%%: FAILED*}" "$line" ;;
        *) pass "in the window: $line" ;;
    esac
done < <("$W/bin/window_test" "$W/window" 2>&1; echo "it got to the end, exit code $?")

section "Folders: servers that answer nonsense"
for kind in smb:samba sftp:openssh; do
    file="tests/fixtures/folders/${kind#*:}"
    assert_eq "a talk with ${kind#*:}, as it was" "$(cat "$file.expected")" "$("$W/bin/damaged" play "${kind%:*}" "$file.answers" 2>&1)"
    assert_eq "and 1500 with something wrong in them" "1500 times: 0 with something that no program should get" \
        "$(within 300 "$W/bin/damaged" play "${kind%:*}" "$file.answers" "${OMG_FOLDERS_SEED:-1}" 1500 2>&1)"
done

section "Folders: mounted, beside an ordinary disk"
as_root=""
if [ "$(id -u)" != 0 ]; then
    if [ -n "${CI:-}" ] && sudo -n true 2> /dev/null; then as_root="sudo -n"; else as_root="no"; fi
fi
if [ "$as_root" = no ] || ! $as_root test -r /dev/fuse; then
    echo "  - skipped (this needs root and /dev/fuse)"
    end_suite
fi
for part in folder stand_in; do
    assert_contains "$part.omg of tests/usb builds" "built" "$("$OMG_NATIVE" --build "tests/usb/$part.omg" "$W/bin/usb-$part" 2>&1)"
done
assert_contains "the file manager's test builds" "built" "$("$OMG_NATIVE" --build tests/files/files_test.omg "$W/bin/files_test" 2>&1)"
for part in ssh/sshd ssh/sftp-server ssh/ssh-keygen unix/mv unix/cp unix/install unix/tar unix/zip unix/sort unix/tee unix/cat; do
    assert_contains "$part builds" "built" "$("$OMG_NATIVE" --build "tools/$part.omg" "$W/bin/${part#*/}" 2>&1)"
done
while IFS= read -r line; do
    case "$line" in
        "ok "*) pass "${line#ok }" ;;
        "skipped "*) echo "  - $line" ;;
        *) fail "$(printf '%s' "$line" | cut -c 1-120)" "$line" ;;
    esac
done < <($as_root bash tests/folders/mounted.sh "$W/bin" "$W/files" 2>&1; echo "ok it got to the end")

end_suite
