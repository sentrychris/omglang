#!/bin/bash
# H.265 films and HEIC photos: the decoder in tools/video/h265.omg and heic.omg, and the
# two programs that the film player and the picture viewer start for them. OMG does
# not come with those (docs/10-video.md, "Patents"), so they are built here.
#
# tests/video/README.md says how the films and photos were made and chosen.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

HE_W="$TMPDIR_TEST/h265"
mkdir -p "$HE_W/programs"
HE_C="$(omg_c_compiler)"
he_libs="-lm -ldl"
[ -n "$OMG_WINDOWS" ] && he_libs="-static -lm -lws2_32"

section "H.265 films (tools/video/h265.omg)"

assert_eq "omg --check finds nothing wrong" "" "$(
    for f in tests/video/h265/h265_test.omg tests/video/h265/quick.omg tests/video/h265/programs_test.omg tests/video/heic/heic_test.omg; do
        "$OMG_NATIVE" --check "$f" 2>&1
    done)"
assert_eq "nothing that OMG comes with has the decoder in it" "tools/apps/films/hevc.omg tools/apps/pictures/heic.omg " \
    "$(grep -rlE --include='*.omg' '"([^"]*/)?(h265[a-z]*|heic|hevc)\.omg"' src std tools examples | grep -vE '^tools/video/(h265[a-z]*|heic)\.omg$' | LC_ALL=C sort | tr '\n' ' ')"
# The loops of the decoder are only quick while the compiler knows for certain what
# their variables hold.
assert_eq "nothing makes its busiest loops slow" "" "$("$OMG_NATIVE" tests/video/certain.omg tools/apps/films/hevc.omg \
    bit even ends read_step large find_merged guess_vector moved_at old_vector stretched there parted \
    fetch bend bend_again bend_c bend_again_c bend_wide bend_wide_c gather settle settle_weighted copied put_sample \
    fill_units turn_and_add quickly flat corner turn turn4 turn8 turn16 turn32 \
    bright_edge strong_edge colour_edge add_bands add_edges put_back 2>&1 | tr -d '\r')"

# he_ways NAME PROGRAM FOLDER WANT WANT_OF_A_FEW FEW...: a test program built, on the bytecode
# machine, through C and as JavaScript
he_ways() {
    local name=$1 program=$2 folder=$3 want=$4 want_few=$5 out="$HE_W/$(basename "$2" .omg)"
    shift 5
    build_for_test "$program" "$out" >/dev/null 2>&1
    assert_eq "$name (built)" "$want" "$("$out" "$folder" 2>&1 | tr -d '\r' | cut -c 1-1500)"
    assert_eq "$name (interpreted)" "$want_few" "$("$OMG_NATIVE" --vm "$program" "$folder" "$@" 2>&1 | tr -d '\r' | cut -c 1-1500)"
    if [ -n "$HE_C" ]; then
        "$OMG_NATIVE" --emit-c "$program" "$out.c" >/dev/null 2>&1
        # shellcheck disable=SC2086
        "$HE_C" -O0 -w "$out.c" -o "$out-c" $he_libs >/dev/null 2>&1
        assert_eq "$name (through C)" "$want" "$("$out-c" "$folder" 2>&1 | tr -d '\r' | cut -c 1-1500)"
    fi
    if command -v node >/dev/null 2>&1; then
        "$OMG_NATIVE" --emit-js "$program" "$out.js" >/dev/null 2>&1
        assert_eq "$name (as JavaScript)" "$want_few" "$(node "$out.js" "$folder" "$@" 2>&1 | tr -d '\r' | cut -c 1-1500)"
    fi
}
he_ways "random films decode to the pictures libde265 gets, and damaged ones to the same each time" \
    tests/video/h265/h265_test.omg tests/video/h265 "PASS [h265]: 71 films, 402 pictures, 30 of them left out" \
    "PASS [h265]: 8 films, 24 pictures, 4 of them left out" --few 8
assert_eq "the quick ways to guess and to turn blocks give what the plain ones give" "all the same" \
    "$("$OMG_NATIVE" tests/video/h265/quick.omg $([ -n "$QUICK" ] && echo 20 || echo 400) 2>&1 | tr -d '\r' | cut -c 1-1500)"

section "HEIC photos (tools/draw/heif.omg, tools/video/heic.omg)"

he_ways "random photos unpack as with libheif, and damaged ones raise an error that is known" \
    tests/video/heic/heic_test.omg tests/video/heic "PASS [heic]: 13 files" "PASS [heic]: 5 files" --few 5

section "H.265: the programs that the film player and the picture viewer start"

"$OMG_NATIVE" --build tools/apps/films/hevc.omg "$HE_W/programs/omg-films-hevc" >/dev/null 2>&1
"$OMG_NATIVE" --build tools/apps/pictures/heic.omg "$HE_W/programs/omg-pictures-heic" >/dev/null 2>&1
build_for_test tests/video/h265/programs_test.omg "$HE_W/programs_test" >/dev/null 2>&1
# Git Bash takes the colon of "D:/a/b" in PATH for the end of a folder's name.
he_programs="$HE_W/programs"
[ -n "$OMG_WINDOWS" ] && command -v cygpath >/dev/null 2>&1 && he_programs=$(cygpath -u "$he_programs")
for he_how in without with; do
    he_path=$PATH
    [ "$he_how" = with ] && he_path="$he_programs:$PATH"
    he_out=$(OMG_TEST_FOLDER="$HE_W" PATH="$he_path" "$HE_W/programs_test" "$he_how" tests/video/heic/2.heic 2>&1 | tr -d '\r')
    case "$he_out" in
        "PASS [h265 programs]"*) pass "$he_how them: ${he_out##*: }" ;;
        *) fail "$he_how them" "$(printf '%s\n' "$he_out" | tail -n 25 | cut -c 1-1500)" ;;
    esac
done
