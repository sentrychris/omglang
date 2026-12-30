#!/bin/bash
# ways3.sh FILE: vm against x64, mem, js, c, arm
f=$1; o=/tmp/w/w3_$$; $TC/omg --vm $f > $o.vm 2>/dev/null; $TC/omg $f > $o.x64 2>/dev/null; $CK/omg $f > $o.mem 2>/dev/null
$TC/omg --emit-js $f $o.js >/dev/null; node $o.js > $o.jso 2>/dev/null; $TC/omg --emit-c $f $o.c >/dev/null; gcc -w -O1 -o $o.x $o.c -lm -ldl; $o.x > $o.co 2>/dev/null
$TC/omg --build $f $o.a --target linux-arm64 >/dev/null; qemu-aarch64 -s 67108864 $o.a > $o.arm 2>/dev/null
for w in x64 mem jso co arm; do cmp -s $o.vm $o.$w && echo "$w same" || { echo "$w DIFFERS"; diff $o.vm $o.$w | head -${N:-6} | cut -c1-200; }; done; rm -f $o.*
