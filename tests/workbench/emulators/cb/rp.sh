#!/bin/bash
# rp.sh SEED FRAMES SHOTS : all free GB games with random buttons, ours and SameBoy
export S=$1 FR=$2 F=$3
one() { g=$1; n=$(basename "$g" .gb); T=$(mktemp -d /tmp/w/cb/rp/x.XXXX)
 timeout 60 ./solo_l "$g" "$g" $FR $T/p r$S r$((S+100)) $F >/dev/null 2>$T/e || echo "$n ours-failed $(head -c 200 $T/e)"
 NOCABLE=1 timeout 100 ./refpair_l "$g" "$g" $FR $T/q r$S r$((S+100)) $F >/dev/null 2>&1 || echo "$n ref-failed"
 python3 -I rp.py $T $F "$n"; rm -r $T; }
export -f one; ls /tmp/roms/hbgb/*.gb | xargs -P3 -I{} bash -c 'one "{}"'
