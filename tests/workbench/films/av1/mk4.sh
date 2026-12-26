#!/bin/sh
# films whose pictures refer to each other, without grain
cd /tmp/av1/films
mk() { out=$1; src=$2; fmt=$3; par=$4; shift 4; ffmpeg -v error -y -f lavfi -i "$src" -c:v libaom-av1 -g 100 -pix_fmt $fmt "$@" -aom-params enable-cdef=1$par $out.ivf & }
M="mandelbrot=size=320x240:rate=5"
T="testsrc2=size=200x130:rate=10,noise=alls=10:allf=t"
Z="testsrc2=size=320x192:rate=25"
mk p1 "$Z" yuv420p ":enable-obmc=0:enable-warped-motion=0:enable-global-motion=0:enable-masked-comp=0:enable-interintra-comp=0:enable-dist-wtd-comp=0:enable-ref-frame-mvs=0" -lag-in-frames 0 -crf 40 -cpu-used 4 -frames:v 5
mk p2 "$Z" yuv420p ":enable-obmc=0:enable-warped-motion=0:enable-global-motion=0:enable-masked-comp=0:enable-interintra-comp=0:enable-dist-wtd-comp=0:enable-ref-frame-mvs=0" -crf 40 -cpu-used 3 -frames:v 12
mk p3 "$Z" yuv420p ":enable-obmc=0:enable-warped-motion=0:enable-global-motion=0:enable-masked-comp=0:enable-interintra-comp=0:enable-dist-wtd-comp=0:enable-ref-frame-mvs=1" -crf 40 -cpu-used 3 -frames:v 12
mk p4 "$Z" yuv420p ":enable-obmc=1:enable-warped-motion=0:enable-global-motion=0:enable-masked-comp=0:enable-interintra-comp=0:enable-dist-wtd-comp=1" -crf 40 -cpu-used 1 -frames:v 12
wait
mk p5 "$Z" yuv420p ":enable-obmc=0:enable-warped-motion=0:enable-global-motion=0:enable-masked-comp=1:enable-interintra-comp=1" -crf 40 -cpu-used 1 -frames:v 12
mk p6 "$M" yuv420p ":enable-obmc=1:enable-warped-motion=1:enable-global-motion=0" -crf 40 -cpu-used 1 -frames:v 12
mk p7 "$M" yuv420p ":enable-global-motion=1" -crf 40 -cpu-used 1 -frames:v 12
mk p8 "$M" yuv420p "" -crf 30 -cpu-used 2 -frames:v 20
wait
