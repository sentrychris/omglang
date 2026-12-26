#!/bin/sh
# still pictures without the filters
N=enable-cdef=0:enable-restoration=0:loopfilter-control=0
mk() { out=$1; src=$2; fmt=$3; par=$4; shift 4; ffmpeg -v error -y -f lavfi -i "$src" -c:v libaom-av1 -g 1 -pix_fmt $fmt "$@" -aom-params $N$par $out.ivf & }
M="mandelbrot=size=320x240:rate=5,trim=duration=0.8"
T="testsrc2=size=200x130:rate=5,trim=duration=0.6,noise=alls=20:allf=t"
G="gradients=size=258x194:rate=5:duration=0.6:speed=0.1"
mk i1 "$M" yuv420p "" -crf 20 -cpu-used 3
mk i2 "$T" yuv420p "" -crf 35 -cpu-used 2
mk i3 "$G" yuv420p "" -crf 10 -cpu-used 4
mk i4 "$M" yuv420p10le "" -crf 30 -cpu-used 4
wait
mk i5 "$T" yuv444p "" -crf 30 -cpu-used 4
mk i6 "$M" yuv422p "" -crf 30 -cpu-used 4
mk i7 "$M" yuv420p12le "" -crf 30 -cpu-used 4
mk i8 "$T" gray "" -crf 30 -cpu-used 4
wait
mk i9 "$T" yuv420p ":lossless=1" -cpu-used 4
mk i10 "$M" yuv420p ":enable-qm=1:qm-min=0:qm-max=12" -crf 30 -cpu-used 4
mk i11 "$M" yuv420p ":sb-size=128:deltaq-mode=3" -crf 40 -cpu-used 4
mk i12 "$M" yuv420p ":aq-mode=1" -crf 40 -cpu-used 4 
wait
mk i13 "testsrc=size=320x200:rate=5:duration=0.4" yuv420p ":tune-content=screen:enable-intrabc=0" -crf 20 -cpu-used 4
mk i14 "testsrc=size=640x400:rate=5:duration=0.4" yuv444p ":tune-content=screen:enable-intrabc=0" -crf 20 -cpu-used 4 -tiles 2x2
mk i15 "$M" yuv420p ":reduced-tx-type-set=1" -crf 25 -cpu-used 4
mk i16 "$T" yuv422p10le ":sb-size=64" -crf 5 -cpu-used 4
wait
