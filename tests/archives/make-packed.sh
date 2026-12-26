#!/bin/bash
# Makes the files in tests/archives/packed with the programs xz, bzip2 and
# zstd, and those in tests/archives/lzo with the library liblzo2, for which
# there is no program that writes only that. What is in them comes from data() in packed_test.omg, and their
# names say which: NAME[-NAME...].HOW.KIND. Needed only when one is to be
# added; the files are in the repository.
#
#     bash tests/archives/make-packed.sh
set -eu
cd "$(dirname "$0")/../.."
to=$PWD/tests/archives/packed
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
bin/omg tests/archives/packed_test.omg "$w" --make
cd "$w"
for name in empty one small words noise runs; do
    xz -c $name > "$to/$name.usual.xz"
    bzip2 -c $name > "$to/$name.usual.bz2"
    zstd -qc $name > "$to/$name.usual.zst"
done
xz -c far > "$to/far.usual.xz"
zstd -q --ultra -22 --long=24 -c far > "$to/far.long.zst"
xz -9e --check=sha256 -c small > "$to/small.sha256.xz"
xz --check=none -c small > "$to/small.none.xz"
xz --check=crc32 --block-size=9000 -c words > "$to/words.blocks.xz"
xz --lzma2=preset=6,lc=0,lp=2,pb=0 -c words > "$to/words.places.xz"
xz --lzma2=preset=0,lc=4,lp=0,pb=4,dict=4096 -c words > "$to/words.narrow.xz"
xz --delta=dist=2 --lzma2 -c sound > "$to/sound.delta.xz"
xz --x86 --lzma2 -c x86 > "$to/x86.usual.xz"
xz --x86 --delta=dist=4 --lzma2 -c x86 > "$to/x86.delta.xz"
xz --arm --lzma2 -c arm > "$to/arm.usual.xz"
xz --armthumb --lzma2 -c thumb > "$to/thumb.usual.xz"
xz --arm64 --lzma2 -c arm64 > "$to/arm64.usual.xz"
xz --powerpc --lzma2 -c ppc > "$to/ppc.usual.xz"
xz --sparc --lzma2 -c sparc > "$to/sparc.usual.xz"
bzip2 -1c runs > "$to/runs.fast.bz2"
zstd -q --ultra -22 -c small > "$to/small.best.zst"
zstd -q --ultra -22 -c words > "$to/words.best.zst"
zstd -q --fast=3 -c words > "$to/words.fast.zst"
zstd -q -1 --no-check -c words > "$to/words.nosum.zst"
zstd -q -19 -c < words > "$to/words.stream.zst"
zstd -q -c x86 > "$to/x86.usual.zst"
zstd -q -19 -c sound > "$to/sound.best.zst"
for kind in xz bz2 zst; do cat "$to/small.usual.$kind" "$to/noise.usual.$kind" "$to/empty.usual.$kind" > "$to/small-noise-empty.three.$kind"; done
mkdir -p "$to/../lzo"
python3 - "$to/../lzo" one small words noise runs << 'EOF'
import ctypes, sys
lib = ctypes.CDLL("liblzo2.so.2")
for name in sys.argv[2:]:
    data = open(name, "rb").read()
    for how, call in (("usual", lib.lzo1x_1_compress), ("best", lib.lzo1x_999_compress)):
        out = ctypes.create_string_buffer(len(data) + len(data) // 16 + 100)
        size = ctypes.c_ulong(len(out))
        call(data, ctypes.c_ulong(len(data)), out, ctypes.byref(size), ctypes.create_string_buffer(1 << 20))
        open(f"{sys.argv[1]}/{name}.{how}.lzo", "wb").write(out.raw[:size.value])
EOF
ls -l "$to" "$to/../lzo"
