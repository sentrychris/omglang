#!/bin/bash
# cmp1.sh: ping, the real one and ours, in the lab
cd /tmp/os/ping
run() { while IFS= read -r a; do echo "\$ traceroute $a"; ip netns exec pa timeout 6 $1 $a 2>&1 | head -12; echo "= ${PIPESTATUS[0]}"; done < cases2.txt | sed "s/  *[0-9.]* ms/ N ms/g"; }
run real/usr/bin/traceroute.db > d.real & run ours/traceroute > d.ours & wait; diff d.real d.ours && echo same
