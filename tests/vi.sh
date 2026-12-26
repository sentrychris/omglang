#!/bin/bash
# vi, ex and view (tools/vi).
#
#   keys      what keys do to a text: tests/vi/cases.txt
#   commands  what lines of commands do and say: tests/vi/commands.txt
#   screens   everything on a terminal: tests/vi/screens.omg
#
# Both tables were compared with vim 9.1; tools/vi/README.md says where vi is
# different on purpose. Linux only.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

VI="$TMPDIR_TEST/vi"

section "vi, ex and view (tools/vi)"

if [ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ]; then
    echo "  - skipped (Linux only)"
    end_suite
fi

mkdir -p "$VI/bin" "$VI/files" "$VI/home"
ln -s ../bin "$VI/home/bin"

for part in vi ex view; do
    assert_eq "omg --check finds nothing wrong in $part" "" "$("$OMG_NATIVE" --check "tools/unix/$part.omg" 2>&1)"
done

# vi_build <name> <source>
vi_build() {
    "$OMG_NATIVE" --build "$2" "$VI/$1" > "$VI/log.${1//\//-}" 2>&1 || cat "$VI/log.${1//\//-}"
}
assert_eq "all programs build" "" "$(
    for one in vi ex view; do vi_build bin/$one tools/unix/$one.omg & done
    for one in keys commands screens; do vi_build $one tests/vi/$one.omg & done
    wait)"

assert_eq "what keys do" "298 cases" "$("$VI/keys" < tests/vi/cases.txt 2>&1)"

assert_eq "what commands do" "125 commands" \
    "$(env -i PATH="$PATH" HOME="$VI/home" LC_ALL=C.UTF-8 "$VI/commands" "$VI/bin/ex" "$VI/files" < tests/vi/commands.txt 2>&1)"

assert_eq "on a terminal" "everything as wanted" \
    "$(env -i PATH="$PATH" HOME="$VI/home" OMG_VI_STATE="$VI/home/state" "$VI/screens" "$VI/home" 2>&1)"

end_suite
