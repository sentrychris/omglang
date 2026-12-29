#!/bin/bash
# Sound in HE-AAC: the decoder for its upper half in tools/video/heaac.omg, and the
# program that the music player and the film player start for it. OMG does not come with
# that (docs/10-video.md, "Patents"), so it is built here.
#
# tests/video/README.md says how the files were made and chosen.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

AH_W="$TMPDIR_TEST/heaac"
mkdir -p "$AH_W/programs"
AH_C="$(omg_c_compiler)"
ah_libs="-lm -ldl"
[ -n "$OMG_WINDOWS" ] && ah_libs="-static -lm -lws2_32"

section "HE-AAC (tools/video/heaac.omg)"

assert_eq "omg --check finds nothing wrong" "" "$(
    for f in tests/video/heaac/heaac_test.omg tests/video/heaac/programs_test.omg tests/video/heaac/make.omg tools/audio/heaac.omg; do
        "$OMG_NATIVE" --check "$f" 2>&1
    done)"
assert_eq "nothing that OMG comes with has the decoder in it" "tools/audio/heaac.omg tools/video/heaac.omg tools/video/ps.omg tools/video/sbr.omg " \
    "$(grep -rlE --include='*.omg' '"([^"]*/)?(heaac|sbr|ps|sbrtables)\.omg"' src std tools examples | LC_ALL=C sort | tr '\n' ' ')"

# ah_way NAME WANT PROGRAM...
ah_way() {
    local name=$1 want=$2
    shift 2
    assert_eq "$name" "$want" "$("$@" 2>&1 | tr -d '\r' | cut -c 1-1500)"
}
ah_name="random files sound as with ffmpeg, and damaged ones the same each time"
ah_test=tests/video/heaac/heaac_test.omg
ah_all="PASS [heaac]: 37 files, 373 blocks"
build_for_test "$ah_test" "$AH_W/test" >/dev/null 2>&1
ah_way "$ah_name (built)" "$ah_all" "$AH_W/test" tests/video/heaac
ah_way "$ah_name (interpreted)" "PASS [heaac]: 2 files, 20 blocks" "$OMG_NATIVE" --vm "$ah_test" tests/video/heaac --few 2
if [ -n "$AH_C" ]; then
    "$OMG_NATIVE" --emit-c "$ah_test" "$AH_W/test.c" >/dev/null 2>&1
    # shellcheck disable=SC2086
    "$AH_C" -O0 -w "$AH_W/test.c" -o "$AH_W/test-c" $ah_libs >/dev/null 2>&1
    ah_way "$ah_name (through C)" "$ah_all" "$AH_W/test-c" tests/video/heaac --few 37
fi
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js "$ah_test" "$AH_W/test.js" >/dev/null 2>&1
    ah_way "$ah_name (as JavaScript)" "PASS [heaac]: 12 files, 111 blocks" node "$AH_W/test.js" tests/video/heaac --few 12
fi
section "HE-AAC: the program that the music player and the film player start"

"$OMG_NATIVE" --build tools/audio/heaac.omg "$AH_W/programs/omg-sound-heaac" >/dev/null 2>&1
build_for_test tests/video/heaac/programs_test.omg "$AH_W/programs_test" >/dev/null 2>&1
# Git Bash takes the colon of "D:/a/b" in PATH for the end of a folder's name.
ah_programs="$AH_W/programs"
[ -n "$OMG_WINDOWS" ] && command -v cygpath >/dev/null 2>&1 && ah_programs=$(cygpath -u "$ah_programs")
for ah_how in without with; do
    ah_path=$PATH
    [ "$ah_how" = with ] && ah_path="$ah_programs:$PATH"
    ah_out=$(PATH="$ah_path" "$AH_W/programs_test" "$ah_how" 2>&1 | tr -d '\r')
    case "$ah_out" in
        "PASS [heaac programs]"*) pass "$ah_how it: ${ah_out##*: }" ;;
        *) fail "$ah_how it" "$(printf '%s\n' "$ah_out" | tail -n 25 | cut -c 1-1500)" ;;
    esac
done
