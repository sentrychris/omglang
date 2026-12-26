#!/bin/sh
# cmp2.sh FILM: ours against the program dav1d, for films whose pictures change their size
f=$1; b=/tmp/av1/films/out/$(basename $f)
dav1d -q -i $f -o $b.yuv 2>&1 | tail -1
r=$(timeout ${T:-100} ${DUMP:-/tmp/av1/dump} $f $b.our 2>&1 | tail -1 | cut -c1-200)
if cmp $b.yuv $b.our > $b.cmp 2>&1; then echo "$(basename $f): $r SAME"; else echo "$(basename $f): $r DIFFERS $(cut -c1-200 $b.cmp) sizes $(stat -c %s $b.yuv $b.our | tr '\n' ' ')"; fi
