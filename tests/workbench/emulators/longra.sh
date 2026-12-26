#!/bin/bash
cd /tmp/w
r() { timeout 60 ./ref /tmp/roms/hbgba/$1.gba 18000 --play --shot 18000 lg/ar/$1.ppm >/dev/null 2>&1; }
o() { ./run25 /tmp/roms/hbgba/$1.gba 18000 --play --raw --slow --shot 18000 lg/ao/$1.ppm >/dev/null 2>&1; }
export -f r o; head -24 lg/picka | sed 's/^/r /;p;s/^r/o/' | xargs -P4 -I{} bash -c '{}'
