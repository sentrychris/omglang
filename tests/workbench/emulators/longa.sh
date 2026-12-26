#!/bin/bash
cd /tmp/w
a() { n=$(basename "$1" .gba); r=$(timeout 100 ./run25 "$1" 18000 --play --shot 18000 lg/ao/$n.2.ppm 2>&1 | tail -1); echo "$n $? $r"; }
export -f a
ls /tmp/roms/hbgba/*.gba | awk 'NR%'$1'=='$2 | xargs -P4 -I{} bash -c 'a "{}"' > lg/gba.$2.log
