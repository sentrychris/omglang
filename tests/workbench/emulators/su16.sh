#!/bin/bash
# su.sh [ITEMS]: build, run mGBA's suite, count failures next to mGBA's own.
# Every group must have written its log: no "test: " lines means it did not run.
cd /home/user/omglang; /tmp/w/buildn16.sh suite /tmp/w/dbg/suite.omg || exit 1; cd /tmp/w
I=${*:-$(seq 0 13)}; rm -f su/*.sav su/*.ppm
for k in $I; do echo $k; done | xargs -P4 -I{} ./suite /tmp/roms/mgba/suite.gba {} 900 su/{}.ppm su/{}.sav
for k in $I; do n=$(strings -n 5 su/$k.sav | grep -vc "Game Boy Advance Test Suite"); m=$(strings -n 5 sr/$k.sav | grep -vc "Game Boy Advance Test Suite")
 f=$(strings -n 5 su/$k.sav | grep -c FAIL); [ "$n" = 0 ] && f="DID NOT RUN"; echo "$k: ours $f mgba $(strings -n 5 sr/$k.sav | grep -c FAIL) (lines $n/$m)"; done
x=(); for k in $I; do x+=("$k:su/$k.ppm"); done; python3 sheet.py su.png 5 300 "${x[@]}"
