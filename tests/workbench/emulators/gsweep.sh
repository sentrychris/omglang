#!/bin/bash
# gsweep.sh BIN EVERY [FRAMES]: the sound of every EVERYth GBA game against mGBA
export BIN=$1 FR=${3:-900}; cd /tmp/w
one(){ n=$(basename "$1" .gba); [ -f gsnd/$n.ref ] || timeout 60 ./refgb "$1" $FR --play --audio gsnd/$n.ref >/dev/null 2>&1; timeout 60 $BIN "$1" $FR --play --raw --audio gsnd/$n.our >/dev/null 2>&1; }
export -f one; ls /tmp/roms/hbgba/*.gba | awk "NR%$2==0" > gsnd/list; xargs -P4 -I{} bash -c 'one "{}"' < gsnd/list
python3 -I py/gsegs.py ${4:-30}
