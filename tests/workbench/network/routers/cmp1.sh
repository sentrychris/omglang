#!/bin/bash
# cmp1.sh: ping, the real one and ours, in the lab
cd /tmp/os/ping
run() { while IFS= read -r a; do echo "\$ ping $a"; ip netns exec pa timeout 6 $1 $a 2>&1 | head -12; echo "= ${PIPESTATUS[0]}"; done < cases1.txt | sed 's#real/usr/bin/##; s/time=[0-9.]* ms/time=N ms/; s/time [0-9]*ms/time Nms/; s#= [0-9.]*/[0-9.]*/[0-9.]*/[0-9.]* ms#= T ms#; s/^\[[0-9]*\.[0-9]\{6\}\]/[NOW]/'; }
run real/usr/bin/ping > c.real & run ours/ping > c.ours & wait; diff c.real c.ours && echo same
