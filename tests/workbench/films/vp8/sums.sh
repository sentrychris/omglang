#!/bin/bash
# sums.sh FILE...: compare with ffmpeg, picture by picture
for f in "$@"; do
  /tmp/vpx/ivf "$f" | cut -d' ' -f2- | tr ' ' '\n' > /tmp/vpx/ours.txt
  ffmpeg -v error -c:v ${DEC:-vp8} -i "$f" -fps_mode passthrough -f framecrc - 2>/tmp/vpx/ff.err | grep -v '^#' | awk -F, '{gsub(/ /,"",$6); print $6}' > /tmp/vpx/theirs.txt
  n=$(wc -l < /tmp/vpx/theirs.txt); same=$(paste /tmp/vpx/ours.txt /tmp/vpx/theirs.txt | awk '$1==$2' | wc -l)
  first=$(paste /tmp/vpx/ours.txt /tmp/vpx/theirs.txt | awk '$1!=$2{print NR": "$0; exit}')
  echo "$(basename $f) $same of $n (ours $(wc -l < /tmp/vpx/ours.txt)) $first"
done
