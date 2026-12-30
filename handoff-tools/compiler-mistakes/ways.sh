#!/bin/bash
# ways.sh FILE [ways...]: run a program every way, show what differs from the VM
f=$1; shift; W=${*:-vm x64 mem c js}
T=${TC:-/tmp/tc3}; d=$(mktemp -d /tmp/w/run.XXXX); n=$(basename $f .omg)
one() { case $1 in
 vm) timeout ${LIM:-60} $T/omg --vm $f ;;
 x64) timeout ${LIM:-60} $T/omg $f ;;
 mem) /tmp/checked/omg --build $f $d/m >/dev/null && timeout ${LIM:-60} $d/m ;;
 c) $T/omg --emit-c $f $d/c.c >/dev/null && ${CC:-gcc} ${CF:--O1} -w -I $T $d/c.c -o $d/c -lm -ldl && timeout ${LIM:-60} $d/c ;;
 arm) $T/omg --build $f $d/a --target linux-arm64 >/dev/null && timeout ${LIM:-60} qemu-aarch64 -s 70000000 -L /usr/aarch64-linux-gnu $d/a ;;
 clang) $T/omg --emit-c $f $d/cl.c >/dev/null && clang -O2 -w -I $T $d/cl.c -o $d/cl -lm -ldl && timeout ${LIM:-60} $d/cl ;;
 js) $T/omg --emit-js $f $d/j.js >/dev/null && timeout ${LIM:-60} node $d/j.js ;;
 esac; }
for w in $W; do ( one $w > $d/$w.out 2> $d/$w.err </dev/null; echo "exit $?" >> $d/$w.out; tail -1 $d/$w.err | sed 's/:.*//' >> $d/$w.out ) & done; wait
first=${W%% *}
[ -n "$SHOW" ] && { cat $d/$first.out; tail -4 $d/$first.err; }
for w in $W; do [ $w = $first ] || { cmp -s $d/$first.out $d/$w.out && echo "same $w ($(wc -l < $d/$w.out) lines)" || { echo "DIFFERENT $w ($d)"; diff -a $d/$first.out $d/$w.out | head -${N:-30}; tail -2 $d/$w.err|cut -c1-300; }; }; done
[ -n "$KEEP" ] || true
