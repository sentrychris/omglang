#!/bin/bash
# long.sh: long plays. GB 70,000 pictures (more than 2^32 clocks), GBA 20,000 (the same)
cd /tmp/w
g() { n=$(basename "$1" .gb); r=$(timeout 120 ./run25 "$1" 70000 --play --shot 35000 lg/o/$n.1.ppm --shot 70000 lg/o/$n.2.ppm 2>&1 | tail -1); echo "$n $? $r"; }
a() { n=$(basename "$1" .gba); r=$(timeout 120 ./run25 "$1" 20000 --play --shot 10000 lg/ao/$n.1.ppm --shot 20000 lg/ao/$n.2.ppm 2>&1 | tail -1); echo "$n $? $r"; }
export -f g a
ls /tmp/roms/hbgb/*.gb | awk 'NR%6==0' | xargs -P3 -I{} bash -c 'g "{}"' > lg/gb.log
ls /tmp/roms/hbgba/*.gba | awk 'NR%3==0' | xargs -P3 -I{} bash -c 'a "{}"' > lg/gba.log
