#!/bin/bash
# sbsweep.sh OUT FRAMES SHOTS... : plays the GB/GBC homebrew in SameBoy
export OUT=$1 FR=$2; shift 2; export SH="$*"; mkdir -p $OUT
one() { n=$(basename "$1" .gb); a=(); for s in $SH; do a+=(--shot $s $OUT/$n.$s.ppm); done; timeout 60 /tmp/w/refsb "$1" $FR --play "${a[@]}" >/dev/null 2>&1; echo "$n $?"; }
export -f one; ls /tmp/roms/hbgb/*.gb | xargs -P4 -I{} bash -c 'one "{}"' > $OUT/log
