#!/bin/bash
# sweep.sh RUNBIN OUTDIR FRAMES SHOTS... : plays every GBA homebrew in ours, 4 at a time
BIN=$1 OUT=$2 FR=$3; shift 3; mkdir -p $OUT
export BIN OUT FR; export SH="$*"
one() { n=$(basename "$1" .gba); a=(); for s in $SH; do a+=(--shot $s $OUT/$n.$s.ppm); done
  r=$(timeout 100 $BIN "$1" $FR --play --raw --slow "${a[@]}" 2>&1 | tail -2 | tr '\n' ' '); echo "$n $r"; }
export -f one
ls /tmp/roms/hbgba/*.gba | xargs -P4 -I{} bash -c 'one "{}"' > $OUT/log
