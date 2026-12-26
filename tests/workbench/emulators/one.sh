#!/bin/bash
# one.sh GROUPS P0 P1 ...: failures with these parameters
cd /tmp/w; g=$1; shift; a=$(echo $* | tr ' ' _); o="$a"; t=0; for k in $g; do v/par/suite /tmp/roms/mgba/suite.gba $k 900 v/par/o/$a.ppm v/par/o/$a.$k.sav $* >/dev/null; n=$(strings -n 5 v/par/o/$a.$k.sav | grep -c FAIL); [ $(strings -n 5 v/par/o/$a.$k.sav | wc -l) -lt 3 ] && n=999;  o="$o $k=$n"; t=$((t+n)); done; echo "$t $o"; rm -f v/par/o/$a.ppm
