#!/bin/sh
# still pictures with the filters
mk() { out=$1; src=$2; fmt=$3; par=$4; shift 4; ffmpeg -v error -y -f lavfi -i "$src" -c:v libaom-av1 -g 1 -pix_fmt $fmt "$@" -aom-params $par $out.ivf & }
M="mandelbrot=size=320x240:rate=5,trim=duration=0.8"
T="testsrc2=size=200x130:rate=5,trim=duration=0.6,noise=alls=20:allf=t"
G="gradients=size=258x194:rate=5:duration=0.6:speed=0.1"
mk e1 "$M" yuv420p enable-cdef=0:enable-restoration=0 -crf 40 -cpu-used 3
mk e2 "$T" yuv420p enable-cdef=0:enable-restoration=0:sharpness=3 -crf 35 -cpu-used 2
mk e3 "$G" yuv420p10le enable-cdef=0:enable-restoration=0 -crf 30 -cpu-used 4
mk e4 "$M" yuv444p12le enable-cdef=0:enable-restoration=0 -crf 50 -cpu-used 4
wait
mk e5 "$M" yuv422p enable-cdef=0:enable-restoration=0:aq-mode=1 -crf 50 -cpu-used 4
mk e6 "$M" yuv420p enable-cdef=0:enable-restoration=0:deltaq-mode=3:delta-lf-mode=1 -crf 40 -cpu-used 4
mk c1 "$M" yuv420p enable-cdef=1:enable-restoration=0 -crf 45 -cpu-used 3
mk c2 "$T" yuv420p10le enable-cdef=1:enable-restoration=0 -crf 45 -cpu-used 3
wait
mk c3 "$T" yuv422p enable-cdef=1:enable-restoration=0 -crf 45 -cpu-used 3
mk c4 "$M" yuv444p12le enable-cdef=1:enable-restoration=0 -crf 45 -cpu-used 3
mk c5 "$T" gray enable-cdef=1:enable-restoration=0 -crf 45 -cpu-used 3
mk r1 "$M" yuv420p enable-cdef=1:enable-restoration=1 -crf 35 -cpu-used 1
wait
mk r2 "$T" yuv420p enable-cdef=1:enable-restoration=1 -crf 35 -cpu-used 1
mk r3 "$T" yuv444p10le enable-cdef=1:enable-restoration=1 -crf 35 -cpu-used 1
mk r4 "$M" yuv420p12le enable-cdef=0:enable-restoration=1 -crf 45 -cpu-used 1
mk r5 "testsrc2=size=640x480:rate=5,trim=duration=0.4,noise=alls=30:allf=t" yuv420p enable-cdef=1:enable-restoration=1 -crf 35 -cpu-used 2
wait
mk s1 "$M" yuv420p enable-cdef=0:enable-restoration=0:superres-mode=1:superres-kf-denominator=12:superres-denominator=12 -crf 35 -cpu-used 3
mk s2 "$M" yuv420p enable-cdef=1:enable-restoration=1:superres-mode=1:superres-kf-denominator=16:superres-denominator=16 -crf 35 -cpu-used 1
mk s3 "$T" yuv444p10le enable-cdef=1:enable-restoration=1:superres-mode=1:superres-kf-denominator=9:superres-denominator=9 -crf 35 -cpu-used 1
mk s4 "$T" yuv420p enable-cdef=1:enable-restoration=1:superres-mode=2 -crf 35 -cpu-used 1
wait
