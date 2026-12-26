#!/bin/bash
cd /tmp/w
r() { timeout 115 ./refsb /tmp/roms/hbgb/$1.gb 62000 --play --shot 61600 lg/r/$1.a.ppm --shot 62000 lg/r/$1.b.ppm >/dev/null 2>&1; ./run25 /tmp/roms/hbgb/$1.gb 62000 --play --shot 61600 lg/o/$1.a.ppm --shot 62000 lg/o/$1.b.ppm >/dev/null 2>&1; }
export -f r; xargs -P4 -I{} bash -c 'r {}' < lg/pick
