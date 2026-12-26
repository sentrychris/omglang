#!/bin/bash
# three.sh FOLDER FROM TO [make's other arguments]: make films, decode with ours, ffmpeg and libde265
d=$1; a=$2; b=$3; shift 3; mkdir -p $d
one() {
  s=$1; d=$2; shift 2; f=$d/$s.h265; t=$(mktemp -d /tmp/hevc/rand/t.XXXX); trap 'rm -rf $t' RETURN
  [ -f $f ] && [ -n "$OLD" ] && echo old=1 > $t/m || timeout 60 ./make_nopps $d $s 1 "$@" > $t/m 2>&1 || { echo "$s MAKE $(tail -1 $t/m)"; return; }
  timeout 60 ../work/dump $f $t/o.yuv > $t/l 2>&1 || { echo "$s OURS $(tail -1 $t/l)"; return; }
  timeout 60 ffmpeg -v error -flags unaligned -threads 1 -i $f -autoscale 0 -f rawvideo -fps_mode passthrough -y $t/f.yuv 2> $t/e
  timeout 60 ./dec265 -q -o $t/d.yuv $f > $t/e2 2>&1
  x=ff; cmp -s $t/o.yuv $t/f.yuv || x=FFDIFF; y=de; cmp -s $t/o.yuv $t/d.yuv || y=DEDIFF
  v=$(python3 -I vote.py $t/o.yuv $t/f.yuv $t/d.yuv)
  echo "$s $x $y $(tail -1 $t/m) | $(cat $t/l) $v $(head -c 150 $t/e | tr '\n' ' ') $(grep -v nFrames $t/e2 | head -c 80)"
}
export -f one
seq $a $b | xargs -P 6 -I{} bash -c 'one "$@"' _ {} $d "$@" | sort -n
