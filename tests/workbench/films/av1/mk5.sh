#!/bin/sh
# more films whose pictures refer to each other: formats, screens, parts, tiles, other encoders
cd /tmp/av1/films
mk() { out=$1; src=$2; fmt=$3; par=$4; shift 4; ffmpeg -v error -y -f lavfi -i "$src" -c:v libaom-av1 -g 100 -pix_fmt $fmt "$@" -aom-params enable-cdef=1$par $out.ivf & }
ot() { out=$1; src=$2; fmt=$3; shift 3; ffmpeg -v error -y -f lavfi -i "$src" -pix_fmt $fmt "$@" $out.ivf & }
M="mandelbrot=size=320x240:rate=5"
T="testsrc2=size=200x130:rate=10,noise=alls=10:allf=t"
L="life=size=160x120:mold=10:rate=10:ratio=0.1:death_color=#C83232:life_color=#00ff00,scale=320:240:flags=bicubic,rotate=0.02*n:fillcolor=gray"
S="testsrc=size=320x200:rate=5"
mk q1 "$M" yuv420p10le "" -crf 30 -cpu-used 1 -frames:v 15
mk q2 "$L" yuv444p "" -crf 40 -cpu-used 1 -frames:v 12
mk q3 "$L" yuv422p10le "" -crf 40 -cpu-used 2 -frames:v 10
mk q4 "$L" yuv420p12le "" -crf 40 -cpu-used 2 -frames:v 10
wait
mk q5 "$L" gray "" -crf 40 -cpu-used 1 -frames:v 10
mk q6 "$S" yuv420p ":tune-content=screen:enable-palette=1:enable-intrabc=1" -crf 20 -cpu-used 1 -frames:v 6
mk q7 "$S" yuv444p ":tune-content=screen:enable-palette=1:enable-intrabc=1:sb-size=128" -crf 20 -cpu-used 1 -frames:v 6
mk q8 "$L" yuv420p ":aq-mode=1" -crf 40 -cpu-used 2 -frames:v 12
wait
mk q9 "$L" yuv420p ":aq-mode=2:sb-size=128" -crf 50 -cpu-used 1 -frames:v 14
mk q10 "$L" yuv420p ":deltaq-mode=1:delta-lf-mode=1:enable-tpl-model=1" -crf 40 -cpu-used 2 -frames:v 14
mk q11 "testsrc2=size=640x360:rate=10,rotate=0.01*n" yuv420p ":error-resilient=1" -crf 40 -cpu-used 4 -frames:v 8 -tiles 2x2
mk q12 "$L" yuv420p ":lossless=1" -cpu-used 3 -frames:v 5
wait
ot v1 "$L" yuv420p -frames:v 20 -c:v libsvtav1 -preset 2 -crf 40
ot v2 "$L" yuv420p10le -frames:v 20 -c:v libsvtav1 -preset 0 -crf 30
ot v3 "$M" yuv420p -frames:v 12 -c:v librav1e -speed 2 -qp 100
ot v4 "$T" yuv444p10le -frames:v 10 -c:v librav1e -speed 3 -qp 80
wait
