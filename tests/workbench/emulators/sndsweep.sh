#!/bin/bash
# sndsweep.sh BIN EVERY : the sound of every EVERYth game against SameBoy, 600 frames
export BIN=$1
one(){ n=$(basename "$1" .gb); [ -f snd/$n.ref ] || timeout 60 ./refsb "$1" 600 --play --audio snd/$n.ref >/dev/null 2>&1; timeout 60 $BIN "$1" 600 --play --raw --audio snd/$n.our >/dev/null 2>&1; }
export -f one; cd /tmp/w; ls /tmp/roms/hbgb/*.gb | awk "NR%$2==0" > snd/list; xargs -P4 -I{} bash -c 'one "{}"' < snd/list
python3 -I py/sndcmp.py snd/list
