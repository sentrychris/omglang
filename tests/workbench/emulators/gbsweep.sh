#!/bin/bash
# gbsweep.sh ours|ref BIN|- OUT FRAMES SHOTS... : plays the GB/GBC homebrew
export WHO=$1 BIN=$2 OUT=$3 FR=$4; shift 4; export SH="$*"; mkdir -p $OUT
one() { n=$(basename "$1" .gb); a=(); for s in $SH; do a+=(--shot $s $OUT/$n.$s.ppm); done
 if [ $WHO = ref ]; then c=$(od -An -tx1 -j323 -N1 "$1" | tr -d " "); m="Game Boy"; [ $((0x$c & 128)) != 0 ] && m="Game Boy Color"
  GBMODEL="$m" timeout 60 /tmp/w/refgb "$1" $FR --play "${a[@]}" >/dev/null 2>&1; echo "$n $? $m"
 else r=$(timeout 60 $BIN "$1" $FR --play --raw "${a[@]}" 2>&1 | tail -1); echo "$n $r"; fi; }
export -f one; ls /tmp/roms/hbgb/*.gb | xargs -P4 -I{} bash -c 'one "{}"' > $OUT/log
