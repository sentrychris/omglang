#!/bin/bash
# one.sh FILE: a program as JavaScript in node and in the engine of the browser
f=$1; n=$(basename $f .omg); d=/tmp/w/je/o; mkdir -p $d
/tmp/tc7/omg --emit-js $f $d/$n.js >/dev/null 2>&1 || { echo "$n: no js"; exit; }
timeout 20 node $d/$n.js > $d/$n.node 2>/dev/null </dev/null
timeout 60 /tmp/w/je/js /tmp/w/je/shim.js $d/$n.js > $d/$n.raw 2>&1 </dev/null; rc=$?
grep -v "^ERR\|^EXIT" $d/$n.raw > $d/$n.omg
if cmp -s $d/$n.node $d/$n.omg; then echo "same $n"; else echo "DIFF $n exit $rc: $(diff $d/$n.node $d/$n.omg | head -4 | cut -c1-140 | tr '\n' ' ')"; fi
