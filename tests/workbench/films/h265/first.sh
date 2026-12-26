#!/bin/bash
# first.sh FILM: the first picture (as shown) and samples where libde265 differs from ours
f=$1; t=$(mktemp -d /tmp/hevc/rand/t.XXXX); trap 'rm -rf $t' EXIT
../work/dump $f $t/o.yuv >/dev/null; ./dec265 -q -o $t/d.yuv $f >/dev/null 2>&1
wh=$(ffprobe -v error -show_entries stream=width,height,pix_fmt -of csv=p=0 $f|head -1 | tr ',' ' '); echo "== $f $wh"; set -- $wh; n=1; case $3 in yuv420p|yuvj420p) ;; *) n=2;; esac
python3 -I where.py $t/o.yuv $t/d.yuv $1 $2 $n
