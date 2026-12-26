#!/bin/sh
# cmp.sh FILM [pictures]: ours against dav1d
f=$1; b=/tmp/av1/films/out/$(basename $f)
mkdir -p /tmp/av1/films/out
[ -s $b.ref ] || ffmpeg -v error -y -c:v libdav1d -i $f -fps_mode passthrough -f rawvideo $b.ref
cd /tmp/w/av1 && timeout ${T:-300} ${DUMP:-/tmp/av1/dump} $f $b.our $2 2>&1 | tail -3 | cut -c1-300
python3 -I /tmp/av1/films/first.py $f $b.ref $b.our
