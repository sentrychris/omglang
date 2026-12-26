#!/bin/bash
# rand.sh SEED N [SIDE]: random films against ffmpeg's two decoders
d=/tmp/vpx/v9/rand/$1; rm -rf "$d"; mkdir -p "$d"
python3 /tmp/w/vpx/tests/video/vp9/make.py "$d" "$1" "$2" ${3:-100} || exit 1
one() {
  f=$1
  ours=$(timeout 60 ${IVF:-/tmp/vpx/v9/work/ivf9} $f 2>&1 | cut -d' ' -f2- | tr '\n' ' ')
  for dec in libvpx-vp9 vp9; do
    ffmpeg -nostdin -v error -c:v $dec -i "$f" -autoscale 0 -fps_mode passthrough -f framecrc - 2>"$f.$dec.err" | grep -v '^#' | awk -F, '{gsub(/ /,"",$6); printf "%s ", $6}' > "$f.$dec"
  done
  a=$(cat $f.libvpx-vp9); b=$(cat $f.vp9)
  echo "$ours" > $f.ours
  bad=""; [ -s $f.libvpx-vp9.err ] && bad=" libvpx-errors"
  if [ "$ours" == "$a" ]; then echo "same$bad"
  elif [ "$a" == "$b" ]; then echo "WRONG $f"
  elif [ "$ours" == "$b" ]; then echo "like ffmpeg only $f"
  else echo "all differ$bad $f"; fi
}
export -f one
ls $d/*.ivf | xargs -P4 -I{} bash -c 'one {}' > $d/result
cut -d/ -f1 $d/result | sort | uniq -c; grep -m${SHOW:-5} WRONG $d/result
