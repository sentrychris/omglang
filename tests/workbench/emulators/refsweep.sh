#!/bin/bash
OUT=$1 FR=$2; shift 2; mkdir -p $OUT; export OUT FR; export SH="$*"
one() { n=$(basename "$1" .gba); a=(); for s in $SH; do a+=(--shot $s $OUT/$n.$s.ppm); done; timeout 100 /tmp/w/ref "$1" $FR --play "${a[@]}" >/dev/null 2>&1; }
export -f one
ls /tmp/roms/hbgba/*.gba | xargs -P4 -I{} bash -c 'one "{}"'
