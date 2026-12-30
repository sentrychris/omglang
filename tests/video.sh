#!/bin/bash
# The video tools in tools/video (an MP4 reader, an H.264 decoder, an
# AAC decoder, a player) and the window and sound builtins the player
# shows and plays with.
#
# H.264 decoding is exact: every decoder must produce the same pictures,
# bit for bit. So the referee for the decoder is ffmpeg. The clips in
# tests/video were made with it, and beside each is the checksum
# ffmpeg computes for every picture (see tests/video/README.md). ffmpeg
# is not needed to run the tests.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

# What mp4info prints, without the lines that give times.
frames_of() {
    "$@" 2>&1 | tr -d '\r' | grep -v '^#'
}

section "Video: MP4 reader and H.264 decoder (tools/video)"

"$OMG_NATIVE" --build tools/video/mp4info.omg "$TMPDIR_TEST/mp4info" >/dev/null 2>&1
if is_executable "$TMPDIR_TEST/mp4info"; then
    pass "mp4info builds"
else
    fail "mp4info builds"
fi

assert_eq "mp4info describes a file" \
    "# video: avc1 82x66, 20 frames, 1.333 s, 15.0 frames a second" \
    "$("$OMG_NATIVE" tools/video/mp4info.omg tests/video/clip.mp4 2>&1 | tr -d '\r')"

# 20 pictures, two of them complete in themselves, the rest built from
# up to three earlier ones; two slices each; 82x66 is not a whole number
# of 16x16 blocks, so the pictures are cropped.
want=$(tr -d '\r' < tests/video/clip.mp4.frames)
assert_eq "an MP4 file decodes to the pictures ffmpeg gets (built)" "$want" \
    "$(frames_of "$TMPDIR_TEST/mp4info" tests/video/clip.mp4 --frames)"
assert_eq "an MP4 file decodes to the pictures ffmpeg gets (interpreted)" "$want" \
    "$(frames_of "$OMG_NATIVE" --vm tools/video/mp4info.omg tests/video/clip.mp4 --frames)"

# A raw stream: no intra pictures after the first (the encoder refreshes
# a column at a time), and its own deblocking settings.
want=$(tr -d '\r' < tests/video/stream.h264.frames)
assert_eq "a raw H.264 stream decodes to the pictures ffmpeg gets (built)" "$want" \
    "$(frames_of "$TMPDIR_TEST/mp4info" tests/video/stream.h264 --frames)"
assert_eq "a raw H.264 stream decodes to the pictures ffmpeg gets (interpreted)" "$want" \
    "$(frames_of "$OMG_NATIVE" --vm tools/video/mp4info.omg tests/video/stream.h264 --frames)"

# Main profile: arithmetic coding (CABAC), B pictures, which are built
# from a picture before and a picture after and so are stored out of
# order, and weighted prediction (the clip fades in).
want=$(tr -d '\r' < tests/video/main.mp4.frames)
assert_eq "a Main profile file decodes to the pictures ffmpeg gets" "$want" \
    "$(frames_of "$TMPDIR_TEST/mp4info" tests/video/main.mp4 --frames)"

# High profile: 8x8 transforms and 8x8 intra prediction, here with the
# other entropy coder (CAVLC), the encoder's own quantisation weights,
# and B pictures that other B pictures are built from.
want=$(tr -d '\r' < tests/video/high.mp4.frames)
assert_eq "a High profile file decodes to the pictures ffmpeg gets" "$want" \
    "$(frames_of "$TMPDIR_TEST/mp4info" tests/video/high.mp4 --frames)"

# Clips with settings of the encoder picked at random (tests/video/README.md
# says how these seven were chosen).
for clip in tests/video/clips/*.mp4; do
    assert_eq "$(basename "$clip") decodes to the pictures ffmpeg gets" "$(tr -d '\r' < "$clip.frames")" \
        "$(frames_of "$TMPDIR_TEST/mp4info" "$clip" --frames)"
done

# Pictures that are made of two fields, as camcorders and television have them: single
# fields, frames and frames that mix both, in every order (tests/video/README.md).
fields_wrong=""
fields_many=0
for film in tests/video/fields/*.264; do
    fields_many=$((fields_many + 1))
    [ "$(frames_of "$TMPDIR_TEST/mp4info" "$film" --frames)" = "$(tr -d '\r' < "$film.frames")" ] || fields_wrong="$fields_wrong $(basename "$film")"
done
assert_eq "17 films made of fields decode to the pictures ffmpeg gets" "17:" "$fields_many:$fields_wrong"

# A raw High profile stream with B pictures: there is no file around it
# to say when each picture is shown, so the decoder must put them in
# order itself.
want=$(tr -d '\r' < tests/video/bframes.h264.frames)
assert_eq "a raw stream with B pictures comes out in the order it is shown" "$want" \
    "$(frames_of "$TMPDIR_TEST/mp4info" tests/video/bframes.h264 --frames)"

# Files of 50 bytes that ask for all the memory there is: pictures of 64000
# x 64000, and 999 pictures that are kept.
said_of() { (ulimit -v 3000000 2>/dev/null; "$TMPDIR_TEST/mp4info" "$1" --frames 2>&1) | tr -d '\r' | tail -n 1; }
printf '\x00\x00\x00\x01\x67\x42\x00\x33\xda\x00\x0f\xa0\x00\x1f\x41\x90\x00\x00\x00\x01\x68\xce\x38\x80\x00\x00\x00\x01\x65\x88\x84\x93\xc0\x00\x00\x00\x01\x41\x9a\x22\x00\x00\x03\x03\xd0\x90\x06' > "$TMPDIR_TEST/huge.h264"
printf '\x00\x00\x00\x01\x67\x42\x00\x33\xd8\x03\xe8\x10\x99\x00\x00\x00\x01\x68\xce\x38\x80\x00\x00\x00\x01\x65\x88\x84\x93\xc0\x00\x00\x00\x01\x41\x9a\x22\x11\x80' > "$TMPDIR_TEST/many.h264"
assert_eq "a picture of 64000x64000 in 47 bytes is not made room for" "RuntimeError: h264: a picture of 64000x64000" "$(said_of "$TMPDIR_TEST/huge.h264")"
assert_eq "... nor are 999 pictures that are kept" "RuntimeError: h264: a film that keeps 999 pictures" "$(said_of "$TMPDIR_TEST/many.h264")"

# === VP8 and VP9 ==============================================================
section "Video: VP8 and VP9 decoders (tools/video/vp8.omg, vp9.omg)"

# Tiny films made at random, which use all of the formats, and the sums that
# libvpx gives for their pictures (tests/video/README.md). Then damaged ones, and
# all of VP8 again without the pictures that no other one needs.
assert_eq "omg --check finds nothing wrong" "" "$("$OMG_NATIVE" --check tests/video/web_test.omg 2>&1)"
# The loops of the three decoders are only quick while the compiler knows for certain
# what their variables hold, in the program that decodes for the player.
assert_eq "nothing makes their busiest loops slow" "" "$("$OMG_NATIVE" tests/video/certain.omg tools/apps/films/decode.omg \
    filter_luma filter_chroma cb_bin mc_h mc_v mc_avg mc_copy mc_four mc_down mc_two mc_j set_motion \
    smooth six add_flat guess eight_across eight_down four numbers quickly fetch build take_columns take_rows \
    guess_wide pairs_across pairs_down whole_steps put_four all_the_same wide_rows_in wide_rows_out four_out wide_columns_in wide_columns_out \
    four_by_four four_more add_wide fitted held_in squeeze take_numbers put64 get64 smooth_square 2>&1 | tr -d '\r')"
web_want="PASS [vp8]: 27 films, 180 pictures, 12 of them left out
PASS [vp9]: 41 films, 223 pictures"
# web_films COMMAND...: what the test program says of both kinds of films
web_films() {
    # shellcheck disable=SC2086
    "$@" vp8 tests/video/vp8 $web_few 2>&1 | tr -d '\r'
    # shellcheck disable=SC2086
    "$@" vp9 tests/video/vp9 $web_few $web_first 2>&1 | tr -d '\r'
}
"$OMG_NATIVE" --build tests/video/web_test.omg "$TMPDIR_TEST/web_test" >/dev/null 2>&1
web_few=""
web_first=""
assert_eq "random films decode to the pictures libvpx gets (built)" "$web_want" \
    "$(web_films "$TMPDIR_TEST/web_test")"
web_few="--few"
web_first=8
assert_eq "random films decode to the pictures libvpx gets (interpreted)" "PASS [vp8]: 27 films, 180 pictures, 12 of them left out
PASS [vp9]: 8 films, 32 pictures" "$(web_films "$OMG_NATIVE" --vm tests/video/web_test.omg)"
web_first=""
if [ -n "$(omg_c_compiler)" ]; then
    web_libs="-lm -ldl"
    [ -n "$OMG_WINDOWS" ] && web_libs="-static -lm -lws2_32"
    "$OMG_NATIVE" --emit-c tests/video/web_test.omg "$TMPDIR_TEST/web_test.c" >/dev/null 2>&1
    # shellcheck disable=SC2086
    "$(omg_c_compiler)" -O0 -w "$TMPDIR_TEST/web_test.c" -o "$TMPDIR_TEST/web_test-c" $web_libs >/dev/null 2>&1
    assert_eq "random films decode to the pictures libvpx gets (through C)" "$web_want" \
        "$(web_films "$TMPDIR_TEST/web_test-c")"
fi
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js tests/video/web_test.omg "$TMPDIR_TEST/web_test.js" >/dev/null 2>&1
    assert_eq "random films decode to the pictures libvpx gets (as JavaScript)" "$web_want" \
        "$(web_films node "$TMPDIR_TEST/web_test.js")"
fi

# === MPEG-2 and MPEG-1, and recordings ========================================
section "Video: films of television and camcorders (tools/video/mpeg2.omg, ts.omg)"

# Films made at random with the sums of ffmpeg's pictures, and damaged ones; then recordings
# (.ts, .m2ts): what is in them, their pictures, jumps, and lost or wrong pieces; and some made
# by the test: with wrong times, joined, cut, for many hours, with tables that never end.
assert_eq "omg --check finds nothing wrong" "" \
    "$("$OMG_NATIVE" --check tests/video/mpeg2/mpeg2_test.omg 2>&1; "$OMG_NATIVE" --check tests/video/ts/ts_test.omg 2>&1; "$OMG_NATIVE" --check tests/video/ts/odd_test.omg 2>&1)"
assert_eq "nothing makes the busiest loops slow" "" "$("$OMG_NATIVE" tests/video/certain.omg tools/apps/films/decode.omg \
    m2_look m2_take m2_start m2_columns_none m2_columns_short m2_columns_long m2_rows m2_flat m2_numbers_of m2_turn m2_bring \
    m2_plane m2_move m2_half_vector m2_vector m2_direction m2_alone m2_slice m2_outside m2_order 2>&1 | tr -d '\r')"
tv_libs="-lm -ldl"
[ -n "$OMG_WINDOWS" ] && tv_libs="-static -lm -lws2_32"
# The ways to run them have nothing to do with each other.
(
    "$OMG_NATIVE" --build tests/video/mpeg2/mpeg2_test.omg "$TMPDIR_TEST/mpeg2_test" >/dev/null 2>&1
    "$TMPDIR_TEST/mpeg2_test" tests/video/mpeg2 > "$TMPDIR_TEST/tv-mpeg2.txt" 2>&1
) &
(
    "$OMG_NATIVE" --build tests/video/ts/ts_test.omg "$TMPDIR_TEST/ts_test" >/dev/null 2>&1
    "$TMPDIR_TEST/ts_test" tests/video/ts > "$TMPDIR_TEST/tv-ts.txt" 2>&1
    "$OMG_NATIVE" --build tests/video/ts/odd_test.omg "$TMPDIR_TEST/odd_test" >/dev/null 2>&1
    "$TMPDIR_TEST/odd_test" > "$TMPDIR_TEST/tv-odd.txt" 2>&1
) &
(
    "$OMG_NATIVE" --vm tests/video/mpeg2/mpeg2_test.omg tests/video/mpeg2 --few 2
    "$OMG_NATIVE" --vm tests/video/ts/ts_test.omg tests/video/ts --few latm
) > "$TMPDIR_TEST/tv-vm.txt" 2>&1 &
"$OMG_NATIVE" --vm tests/video/ts/odd_test.omg --few > "$TMPDIR_TEST/tv-odd-vm.txt" 2>&1 &
if [ -n "$(omg_c_compiler)" ]; then
    (
        "$OMG_NATIVE" --emit-c tests/video/mpeg2/mpeg2_test.omg "$TMPDIR_TEST/mpeg2_test.c"
        # shellcheck disable=SC2086
        "$(omg_c_compiler)" -O0 -w "$TMPDIR_TEST/mpeg2_test.c" -o "$TMPDIR_TEST/mpeg2_test-c" $tv_libs
        "$TMPDIR_TEST/mpeg2_test-c" tests/video/mpeg2 > "$TMPDIR_TEST/tv-c.txt" 2>&1
    ) >/dev/null 2>&1 &
fi
if command -v node >/dev/null 2>&1; then
    (
        "$OMG_NATIVE" --emit-js tests/video/mpeg2/mpeg2_test.omg "$TMPDIR_TEST/mpeg2_test.js"
        node "$TMPDIR_TEST/mpeg2_test.js" tests/video/mpeg2 --few 14 > "$TMPDIR_TEST/tv-js.txt" 2>&1
        "$OMG_NATIVE" --emit-js tests/video/ts/odd_test.omg "$TMPDIR_TEST/odd_test.js"
        node "$TMPDIR_TEST/odd_test.js" --few > "$TMPDIR_TEST/tv-odd-js.txt" 2>&1
    ) >/dev/null 2>&1 &
fi
wait
assert_eq "MPEG-2 and MPEG-1 decode to the pictures ffmpeg gets, damaged films end well (built)" \
    "PASS: 14 films, 93 pictures, 150 damaged films" "$(tr -d '\r' < "$TMPDIR_TEST/tv-mpeg2.txt")"
assert_eq "recordings hold what they should, whatever is missing (built)" "PASS: 5 recordings, 60 broken ones" \
    "$(tr -d '\r' < "$TMPDIR_TEST/tv-ts.txt")"
assert_eq "... and interpreted" "PASS: 2 films, 13 pictures, 6 damaged films
PASS: 1 recordings, 3 broken ones" "$(tr -d '\r' < "$TMPDIR_TEST/tv-vm.txt")"
assert_eq "wrong times, joined and cut recordings, a day of film, tables without end (built)" "PASS: 199 checks" \
    "$(tr -d '\r' < "$TMPDIR_TEST/tv-odd.txt")"
assert_eq "... some of it interpreted" "PASS: 22 checks" "$(tr -d '\r' < "$TMPDIR_TEST/tv-odd-vm.txt")"
if [ -n "$(omg_c_compiler)" ]; then
    assert_eq "MPEG-2 and MPEG-1 decode to the pictures ffmpeg gets (through C)" \
        "PASS: 14 films, 93 pictures, 150 damaged films" "$(tr -d '\r' < "$TMPDIR_TEST/tv-c.txt")"
fi
if command -v node >/dev/null 2>&1; then
    assert_eq "MPEG-2 and MPEG-1 decode to the pictures ffmpeg gets (as JavaScript)" \
        "PASS: 14 films, 93 pictures, 6 damaged films" "$(tr -d '\r' < "$TMPDIR_TEST/tv-js.txt")"
    assert_eq "recordings with wrong times (as JavaScript)" "PASS: 22 checks" "$(tr -d '\r' < "$TMPDIR_TEST/tv-odd-js.txt")"
fi

# === AV1 ======================================================================
section "Video: AV1 decoder (tools/video/av1.omg, av1film.omg)"

# Small films from three encoders, with the sums of the pictures that dav1d gives, 8 to
# 12 bits a sample (tests/video/README.md); the same as a player gets them; then damaged ones.
assert_eq "omg --check finds nothing wrong" "" "$("$OMG_NATIVE" --check tests/video/av1_test.omg 2>&1)"
# Its patents are free for whoever passes this text on, word for word.
assert_eq "the licence of its patents lies beside it, unchanged" "661fb8e504744e95587b556b94a58343448300606a41bea8c7a9b97125696e61" \
    "$({ sha256sum < tools/video/AV1-PATENTS.txt 2> /dev/null || shasum -a 256 < tools/video/AV1-PATENTS.txt; } | cut -c 1-64)"
assert_eq "nothing makes its busiest loops slow" "" "$("$OMG_NATIVE" tests/video/certain.omg tools/apps/films/decode.omg \
    squeeze ring direction wiener bend bend_again settle few four four_upright quickly turned 2>&1 | tr -d '\r')"
"$OMG_NATIVE" --build tests/video/av1_test.omg "$TMPDIR_TEST/av1_test" >/dev/null 2>&1
assert_eq "films decode to the pictures dav1d gets, damaged ones end well (built)" "PASS: 13 films, 85 pictures, 17 of them left out" \
    "$("$TMPDIR_TEST/av1_test" tests/video/av1 2>&1 | tr -d '\r')"
assert_eq "films made at random decode to the pictures dav1d gets (built)" "PASS: 97 films, 436 pictures, 22 of them left out" \
    "$("$TMPDIR_TEST/av1_test" tests/video/av1/random 2>&1 | tr -d '\r')"
# The quick way for most blocks beside the exact way for those with very large numbers.
assert_eq "omg --check finds nothing wrong in the test of both ways" "" "$("$OMG_NATIVE" --check tests/video/av1_ways_test.omg 2>&1)"
"$OMG_NATIVE" --build tests/video/av1_ways_test.omg "$TMPDIR_TEST/av1_ways" >/dev/null 2>&1
assert_eq "its quick and its exact way agree (built)" "PASS: 1500 blocks turned back and 1500 guessed, both ways" \
    "$("$TMPDIR_TEST/av1_ways" 2>&1 | tr -d '\r')"
# Photos: AVIF files made at random, with the sums of what libavif made of them, and damaged ones.
assert_eq "omg --check finds nothing wrong in what reads AVIF files" "" "$("$OMG_NATIVE" --check tests/video/avif/avif_test.omg 2>&1)"
assert_eq "nothing makes the loops for photos slow" "" "$("$OMG_NATIVE" tests/video/certain.omg tests/video/avif/avif_test.omg \
    squeeze each_its_own one_by_one eight_out 2>&1 | tr -d '\r')"
"$OMG_NATIVE" --build tests/video/avif/avif_test.omg "$TMPDIR_TEST/avif_test" >/dev/null 2>&1
assert_eq "photos are what they should be, damaged ones end well (built)" "PASS [avif]: 16 files" \
    "$("$TMPDIR_TEST/avif_test" tests/video/avif 2>&1 | tr -d '\r')"
# The other ways to run a program are slower, so they do it at the same time.
"$OMG_NATIVE" --vm tests/video/avif/avif_test.omg tests/video/avif --few 1 > "$TMPDIR_TEST/avif-vm.txt" 2>&1 &
"$OMG_NATIVE" --vm tests/video/av1_test.omg tests/video/av1 --few 1 > "$TMPDIR_TEST/av1-vm.txt" 2>&1 &
if [ -n "$(omg_c_compiler)" ]; then
    (
        "$OMG_NATIVE" --emit-c tests/video/av1_test.omg "$TMPDIR_TEST/av1_test.c"
        # shellcheck disable=SC2086
        "$(omg_c_compiler)" -O0 -w "$TMPDIR_TEST/av1_test.c" -o "$TMPDIR_TEST/av1_test-c" $web_libs
        "$TMPDIR_TEST/av1_test-c" tests/video/av1 --few 13 2>&1 | tail -n 5 > "$TMPDIR_TEST/av1-c.txt"
        "$TMPDIR_TEST/av1_test-c" tests/video/av1/random --few 12 2>&1 | tail -n 5 >> "$TMPDIR_TEST/av1-c.txt"
        "$OMG_NATIVE" --emit-c tests/video/av1_ways_test.omg "$TMPDIR_TEST/av1_ways.c"
        # shellcheck disable=SC2086
        "$(omg_c_compiler)" -O0 -w "$TMPDIR_TEST/av1_ways.c" -o "$TMPDIR_TEST/av1_ways-c" $web_libs
        "$TMPDIR_TEST/av1_ways-c" 1 200 2>&1 | tail -n 5 >> "$TMPDIR_TEST/av1-c.txt"
    ) >/dev/null 2>&1 &
    (
        "$OMG_NATIVE" --emit-c tests/video/avif/avif_test.omg "$TMPDIR_TEST/avif_test.c"
        # shellcheck disable=SC2086
        "$(omg_c_compiler)" -O0 -w "$TMPDIR_TEST/avif_test.c" -o "$TMPDIR_TEST/avif_test-c" $web_libs
        "$TMPDIR_TEST/avif_test-c" tests/video/avif --few 15 2>&1 | tail -n 5 > "$TMPDIR_TEST/avif-c.txt"
    ) >/dev/null 2>&1 &
fi
if command -v node >/dev/null 2>&1; then
    (
        "$OMG_NATIVE" --emit-js tests/video/av1_test.omg "$TMPDIR_TEST/av1_test.js"
        node "$TMPDIR_TEST/av1_test.js" tests/video/av1 --few 5 2>&1 | tail -n 5 > "$TMPDIR_TEST/av1-js.txt"
        node "$TMPDIR_TEST/av1_test.js" tests/video/av1/random --few 12 2>&1 | tail -n 5 >> "$TMPDIR_TEST/av1-js.txt"
        "$OMG_NATIVE" --emit-js tests/video/av1_ways_test.omg "$TMPDIR_TEST/av1_ways.js"
        node "$TMPDIR_TEST/av1_ways.js" 1 200 2>&1 | tail -n 5 >> "$TMPDIR_TEST/av1-js.txt"
    ) >/dev/null 2>&1 &
    (
        "$OMG_NATIVE" --emit-js tests/video/avif/avif_test.omg "$TMPDIR_TEST/avif_test.js"
        node "$TMPDIR_TEST/avif_test.js" tests/video/avif --few 10 2>&1 | tail -n 5 > "$TMPDIR_TEST/avif-js.txt"
    ) >/dev/null 2>&1 &
fi
wait
av1_want="PASS: 12 films, 116 pictures
PASS: 200 blocks turned back and 200 guessed, both ways"
assert_eq "a film decodes to the pictures dav1d gets (interpreted)" "PASS: 1 films, 2 pictures" "$(tr -d '\r' < "$TMPDIR_TEST/av1-vm.txt")"
assert_eq "a photo is what it should be (interpreted)" "PASS [avif]: 1 files" "$(tr -d '\r' < "$TMPDIR_TEST/avif-vm.txt")"
if [ -n "$(omg_c_compiler)" ]; then
    assert_eq "films decode to the pictures dav1d gets (through C)" "PASS: 13 films, 85 pictures
$av1_want" "$(tr -d '\r' < "$TMPDIR_TEST/av1-c.txt")"
    assert_eq "photos are what they should be (through C)" "PASS [avif]: 15 files" "$(tr -d '\r' < "$TMPDIR_TEST/avif-c.txt")"
fi
if command -v node >/dev/null 2>&1; then
    assert_eq "films decode to the pictures dav1d gets (as JavaScript)" "PASS: 5 films, 36 pictures
$av1_want" "$(tr -d '\r' < "$TMPDIR_TEST/av1-js.txt")"
    assert_eq "photos are what they should be (as JavaScript)" "PASS [avif]: 10 files" "$(tr -d '\r' < "$TMPDIR_TEST/avif-js.txt")"
fi

# === The sound track ==========================================================
section "Video: AAC decoder (tools/video/aac.omg)"

# AAC decoding is not exact the way H.264 is: decoders may differ in the
# last bit of a sample. The checksums beside the clips are the ones this
# decoder gives, kept after its samples had been compared with ffmpeg's
# (none differed by more than 1; tests/video/README.md says how). What
# is checked here is that every way of running OMG gives those same
# samples: the decoder is all floating point, and uses nothing but
# + - * / and sqrt, which every machine rounds the same way.
"$OMG_NATIVE" --build tools/video/aacinfo.omg "$TMPDIR_TEST/aacinfo" >/dev/null 2>&1
if is_executable "$TMPDIR_TEST/aacinfo"; then
    pass "aacinfo builds"
else
    fail "aacinfo builds"
fi

assert_eq "mp4info describes the sound track too" \
    "# video: avc1 82x66, 12 frames, 0.800 s, 15.0 frames a second
# audio: mp4a 48000 Hz, 2 channels, 39 blocks, 0.821 s" \
    "$("$TMPDIR_TEST/mp4info" tests/video/sound.mp4 2>&1 | tr -d '\r')"
want=$(tr -d '\r' < tests/video/sound.mp4.frames)
assert_eq "the pictures of a file with sound decode as ffmpeg's do" "$want" \
    "$(frames_of "$TMPDIR_TEST/mp4info" tests/video/sound.mp4 --frames)"

# Two channels at 48000 Hz: a rising tone with bursts of noise (which
# make the encoder switch to short blocks) on the left, a tone that
# starts and stops on the right.
want=$(tr -d '\r' < tests/video/sound.mp4.sound)
assert_eq "stereo AAC decodes to the expected samples (built)" "$want" \
    "$(frames_of "$TMPDIR_TEST/aacinfo" tests/video/sound.mp4)"

# One channel at 22050 Hz, in a file with no video: decaying notes over
# noise, coded with noise substitution.
want=$(tr -d '\r' < tests/video/mono.m4a.sound)
assert_eq "mono AAC decodes to the expected samples (built)" "$want" \
    "$(frames_of "$TMPDIR_TEST/aacinfo" tests/video/mono.m4a)"
assert_eq "mono AAC decodes to the expected samples (interpreted)" "$want" \
    "$(frames_of "$OMG_NATIVE" --vm tools/video/aacinfo.omg tests/video/mono.m4a)"
if [ -n "$(omg_c_compiler)" ]; then
    "$OMG_NATIVE" --build tools/video/aacinfo.omg "$TMPDIR_TEST/aacinfo-c" --target c >/dev/null 2>&1
    assert_eq "mono AAC decodes to the expected samples (through C)" "$want" \
        "$(frames_of "$TMPDIR_TEST/aacinfo-c" tests/video/mono.m4a)"
fi
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js tools/video/aacinfo.omg "$TMPDIR_TEST/aacinfo.js" >/dev/null 2>&1
    assert_eq "mono AAC decodes to the expected samples (as JavaScript)" "$want" \
        "$(frames_of node "$TMPDIR_TEST/aacinfo.js" tests/video/mono.m4a)"
fi

out=$("$TMPDIR_TEST/aacinfo" tests/video/clip.mp4 2>&1); code=$?
assert_contains "a file without sound is refused by name" "there is no AAC sound track to decode" "$out"
assert_eq "and the exit code says it failed" "1" "$code"

echo "this is not a video" > "$TMPDIR_TEST/not-a-video.mp4"
out=$("$TMPDIR_TEST/mp4info" "$TMPDIR_TEST/not-a-video.mp4" 2>&1); code=$?
assert_contains "a file that is not MP4 is refused by name" "does not look like an MP4 file" "$out"
assert_eq "and the exit code says it failed" "1" "$code"

# === The sound builtins ======================================================
section "Video: audio_open / audio_write / audio_played / audio_pause / audio_close"

cat > "$TMPDIR_TEST/audio-errors.omg" <<'EOF'
try { audio_write(1, [1, 2], 0) } except e { emit e }
try { audio_played(1) } except e { emit e }
try { audio_pause(1, true) } except e { emit e }
try { audio_close(1) } except e { emit e }
try { audio_open(100, 2) } except e { emit e }
try { audio_open(48000, 3) } except e { emit e }
try { audio_open("x", 2) } except e { emit e }
EOF
audio_errors_want="ValueError: audio_write(): no such sound stream
ValueError: audio_played(): no such sound stream
ValueError: audio_pause(): no such sound stream
ValueError: audio_close(): no such sound stream
ValueError: audio_open: the rate must be between 4000 and 192000 a second
ValueError: audio_open: the channels must be 1 or 2
TypeError: audio_open() expects (rate: int, channels: int)"

cat > "$TMPDIR_TEST/audio-none.omg" <<'EOF'
try {
    audio_open(8000, 1)
    emit "opened"
} except e {
    emit e
}
EOF

audio_play_want=$(cat "$REPO_ROOT/tests/video/audio-play.want")

target=$(omg_default_target)
sound_pid=""
sound_server=""
if [ "$target" != c ]; then
    assert_eq "the sound builtins refuse what makes no sense (interpreted)" "$audio_errors_want" \
        "$("$OMG_NATIVE" --vm "$TMPDIR_TEST/audio-errors.omg" 2>&1 | tr -d '\r')"
    "$OMG_NATIVE" --build "$TMPDIR_TEST/audio-errors.omg" "$TMPDIR_TEST/audio-errors-built" >/dev/null 2>&1
    assert_eq "the sound builtins refuse what makes no sense (built)" "$audio_errors_want" \
        "$("$TMPDIR_TEST/audio-errors-built" 2>&1 | tr -d '\r')"
    "$OMG_NATIVE" --build "$REPO_ROOT/tests/video/audio-play.omg" "$TMPDIR_TEST/audio-play-built" >/dev/null 2>&1
fi
if [ "$target" = "windows-x64" ]; then
    # A machine without a sound card (the ones tests run on, often) has
    # nothing to open; one with a card plays the two seconds.
    out=$("$TMPDIR_TEST/audio-play-built" 2>&1 | tr -d '\r')
    case "$out" in
        "no device: SystemError: audio_open: Windows has no device to play sound on")
            pass "without a sound device, audio_open says so" ;;
        *)
            assert_eq "sound is written, counted, held and let go (built)" "$audio_play_want" "$out" ;;
    esac
elif omg_linux; then
    # From here on the tests keep away from the sound server of whoever
    # runs them: nobody wants test tones from their loudspeakers.
    unset PULSE_SERVER PULSE_RUNTIME_PATH PULSE_COOKIE
    export XDG_RUNTIME_DIR="$TMPDIR_TEST/no-sound-here"
    assert_eq "without a sound server, audio_open says what is missing" \
        'SystemError: audio_open: no sound server answers (PulseAudio or PipeWire, at $XDG_RUNTIME_DIR/pulse/native or $PULSE_SERVER)' \
        "$("$OMG_NATIVE" "$TMPDIR_TEST/audio-none.omg" 2>&1)"
    # A sound server of our own is started that plays into nothing, and
    # the builtins are tried for real against it: PulseAudio where it is
    # installed, else the one in tools/desktop/sound (which
    # OMG_TEST_SOUND=omg asks for in any case).
    mkdir -p "$TMPDIR_TEST/sound/home"
    chmod 700 "$TMPDIR_TEST/sound"
    if [ "${OMG_TEST_SOUND:-}" != omg ] && command -v pulseaudio >/dev/null 2>&1; then
        sound_name=PulseAudio
        HOME="$TMPDIR_TEST/sound/home" XDG_RUNTIME_DIR="$TMPDIR_TEST/sound" \
            pulseaudio --daemonize=no --exit-idle-time=-1 --system=false -n \
            --load="module-native-protocol-unix auth-anonymous=1" \
            --load="module-null-sink sink_name=omgtest rate=48000" >/dev/null 2>&1 &
    else
        sound_name="the sound server"
        "$OMG_NATIVE" --build tools/desktop/sound/soundd.omg "$TMPDIR_TEST/soundd" >/dev/null 2>&1
        "$TMPDIR_TEST/soundd" --socket "$TMPDIR_TEST/sound/pulse/native" >/dev/null 2>&1 &
    fi
    sound_pid=$!
    for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30; do
        [ -S "$TMPDIR_TEST/sound/pulse/native" ] && break
        sleep 0.1
    done
    if [ -S "$TMPDIR_TEST/sound/pulse/native" ] && kill -0 "$sound_pid" 2>/dev/null; then
        sound_server="$TMPDIR_TEST/sound"
        export XDG_RUNTIME_DIR="$sound_server"
        assert_eq "sound is written, counted, held and let go (interpreted)" "$audio_play_want" \
            "$("$OMG_NATIVE" --vm "$REPO_ROOT/tests/video/audio-play.omg" 2>&1)"
        assert_eq "sound is written, counted, held and let go (built)" "$audio_play_want" \
            "$("$TMPDIR_TEST/audio-play-built" 2>&1)"
    else
        kill "$sound_pid" 2>/dev/null
        sound_pid=""
        fail "$sound_name starts"
    fi
else
    echo "  (sound checks skipped: this omg builds through C, which has no sound)"
fi

# === The window builtins ====================================================
section "Video: window_open / window_draw / window_poll / window_close"

cat > "$TMPDIR_TEST/window.omg" <<'EOF'
alloc w := 64
alloc h := 48
alloc win := window_open("omg test window", w, h)
emit win
alloc px := list_repeat(0, w * h)
alloc i := 0
loop i < w * h {
    px[i] := ((i % w) << 18) | ((i // w) << 10) | 255
    i := i + 1
}
emit window_draw(win, px, w)
# nobody is at the keyboard: whatever the window system reports on its
# own (a repaint, a first size) must not come out as a key or a close
alloc n := 0
alloc bad := 0
loop n < 20 {
    alloc ev := window_poll(win)
    if ev != false {
        if ev[0] == "key" or ev[0] == "close" {
            bad := bad + 1
        }
    }
    sleep_ms(10)
    n := n + 1
}
emit bad
try {
    window_draw(win, [1, 2, 3], 2)
} except e {
    emit e
}
try {
    window_draw(win, [1, "two", 3, 4], 2)
} except e {
    emit e
}
emit window_title(win, "a new title")
emit window_cursor(win, "hand")
emit window_cursor(win, "text")
emit window_cursor(win, "arrow")
try {
    window_cursor(win, "paw")
} except e {
    emit e
}
clipboard_set(win, "copied by omg")
emit clipboard_get(win)
emit window_close(win)
try {
    window_poll(win)
} except e {
    emit e
}
try {
    clipboard_get(win)
} except e {
    emit e
}
EOF
window_want="1
none
0
ValueError: window_draw: the pixels do not make whole rows of the given width
TypeError: window_draw() expects every pixel to be an integer
none
none
none
none
ValueError: window_cursor: the shape must be \"arrow\", \"hand\", \"text\", \"wait\", \"move\", \"size-h\", \"size-v\", \"size-down\" or \"size-up\"
copied by omg
none
ValueError: window_poll(): no such window
ValueError: clipboard_get(): no such window"

cat > "$TMPDIR_TEST/window-none.omg" <<'EOF'
try {
    window_open("nowhere", 10, 10)
    emit "opened"
} except e {
    emit e
}
EOF

window_checks() {
    assert_eq "a window opens, takes a picture and closes (interpreted)" "$window_want" \
        "$("$OMG_NATIVE" --vm "$TMPDIR_TEST/window.omg" 2>&1 | tr -d '\r')"
    "$OMG_NATIVE" --build "$TMPDIR_TEST/window.omg" "$TMPDIR_TEST/window-built" >/dev/null 2>&1
    assert_eq "a window opens, takes a picture and closes (built)" "$window_want" \
        "$("$TMPDIR_TEST/window-built" 2>&1 | tr -d '\r')"
    # Several windows, each with its own keys, pointer, picture and end.
    out=$("$OMG_NATIVE" --vm tests/video/windows_test.omg 2>&1 | tr -d '\r')
    assert_eq "several windows at once (interpreted)" "all passed" "$(printf '%s\n' "$out" | grep -v '^ok: ')"
    "$OMG_NATIVE" --build tests/video/windows_test.omg "$TMPDIR_TEST/windows-test" >/dev/null 2>&1
    out=$("$TMPDIR_TEST/windows-test" 2>&1 | tr -d '\r')
    assert_eq "several windows at once (built)" "all passed" "$(printf '%s\n' "$out" | grep -v '^ok: ')"
    # Sharp windows, and a screen that gets another scale.
    out=$("$OMG_NATIVE" --vm tests/video/scale_test.omg 2>&1 | tr -d '\r')
    assert_eq "windows in the pixels of the screen (interpreted)" "all passed" "$(printf '%s\n' "$out" | grep -v '^ok: \|^(')"
    "$OMG_NATIVE" --build tests/video/scale_test.omg "$TMPDIR_TEST/scale-test" >/dev/null 2>&1
    out=$("$TMPDIR_TEST/scale-test" 2>&1 | tr -d '\r')
    assert_eq "windows in the pixels of the screen (built)" "all passed" "$(printf '%s\n' "$out" | grep -v '^ok: \|^(')"
    # The player, start to finish: --fast shows every picture without
    # waiting for its time.
    "$OMG_NATIVE" --build tools/video/play.omg "$TMPDIR_TEST/play" >/dev/null 2>&1
    assert_contains "the player plays a file to its end (built)" "20 pictures shown" \
        "$("$TMPDIR_TEST/play" tests/video/clip.mp4 --fast 2>&1)"
    assert_contains "the player plays a file to its end (interpreted)" "20 pictures shown" \
        "$("$OMG_NATIVE" --vm tools/video/play.omg tests/video/clip.mp4 --fast 2>&1)"
    # B pictures are stored out of order: all 18 must still be shown. And
    # without --fast the player waits for each picture's time.
    assert_contains "the player plays a file with B pictures" "18 pictures shown" \
        "$("$TMPDIR_TEST/play" tests/video/high.mp4 --fast 2>&1)"
    # (a busy machine may leave pictures out, so only the time is checked:
    # the clip lasts 1.2 seconds)
    out=$("$TMPDIR_TEST/play" tests/video/main.mp4 2>&1)
    secs=$(sed -n 's/.* pictures shown in \([0-9]*\)\..*/\1/p' <<< "$out")
    if [ -n "$secs" ] && [ "$secs" -ge 1 ]; then
        pass "the player keeps the file's time"
    else
        fail "the player keeps the file's time" "$out"
    fi
    # A file with sound: it is played where sound can be, and where it
    # cannot the player says so and shows the pictures all the same.
    out=$("$TMPDIR_TEST/play" tests/video/sound.mp4 2>&1 | tr -d '\r')
    assert_contains "the player plays a file with sound to its end" "pictures shown" "$out"
    if [ -n "$sound_server" ]; then
        assert_contains "and plays its sound" "sound: AAC, 48000 Hz, two channels" "$out"
        case "$out" in
            *"the sound was turned off"*) fail "and keeps the sound to the end" ;;
            *) pass "and keeps the sound to the end" ;;
        esac
        assert_contains "a file with sound only is played without a window" "s of sound played" \
            "$("$TMPDIR_TEST/play" tests/video/mono.m4a 2>&1)"
    else
        case "$out" in
            *"sound: AAC, 48000 Hz, two channels"*|*"(no sound: "*) pass "and says what became of its sound" ;;
            *) fail "and says what became of its sound" ;;
        esac
    fi
    assert_contains "--mute plays without sound" "pictures shown" \
        "$("$TMPDIR_TEST/play" tests/video/sound.mp4 --mute 2>&1)"
}

if omg_linux; then
    assert_eq "without DISPLAY, window_open says what is missing" \
        "SystemError: window_open: DISPLAY is not set, so there is no X server to show a window on" \
        "$(env -u DISPLAY "$OMG_NATIVE" "$TMPDIR_TEST/window-none.omg" 2>&1)"
fi
with_display window_checks

# A program built through C, or run as JavaScript, has the four names
# and an error that says where a window can be had.
if [ -n "$(omg_c_compiler)" ]; then
    "$OMG_NATIVE" --build "$TMPDIR_TEST/window-none.omg" "$TMPDIR_TEST/window-none-c" --target c >/dev/null 2>&1
    assert_contains "through C, window_open raises an error that can be caught" \
        "SystemError.Unsupported: window_open is not available in a program built through C" \
        "$("$TMPDIR_TEST/window-none-c" 2>&1)"
fi
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js "$TMPDIR_TEST/window-none.omg" "$TMPDIR_TEST/window-none.js" >/dev/null 2>&1
    assert_contains "as JavaScript, window_open raises an error that can be caught" \
        "SystemError.Unsupported: window_open is not supported in the JS runtime" \
        "$(node "$TMPDIR_TEST/window-none.js" 2>&1)"
fi

# The same goes for sound.
if [ -n "$(omg_c_compiler)" ]; then
    "$OMG_NATIVE" --build "$TMPDIR_TEST/audio-none.omg" "$TMPDIR_TEST/audio-none-c" --target c >/dev/null 2>&1
    assert_contains "through C, audio_open raises an error that can be caught" \
        "SystemError.Unsupported: audio_open is not available in a program built through C" \
        "$("$TMPDIR_TEST/audio-none-c" 2>&1)"
fi
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js "$TMPDIR_TEST/audio-none.omg" "$TMPDIR_TEST/audio-none.js" >/dev/null 2>&1
    assert_contains "as JavaScript, audio_open raises an error that can be caught" \
        "SystemError.Unsupported: audio_open is not supported in the JS runtime" \
        "$(node "$TMPDIR_TEST/audio-none.js" 2>&1)"
fi

if [ -n "$sound_pid" ]; then
    stop_program "$sound_pid"
fi
