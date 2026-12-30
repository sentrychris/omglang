#!/bin/bash
# cmpall.sh WAY: runs each pair
way=$1; T=/tmp/tcj
one() { f=$1; way=$2; T=$3
 run() { case $way in vm) timeout 20 $T/omg --vm $1;; x64) timeout 20 $T/omg $1;; js) $T/omg --emit-js $1 $1.js >/dev/null && timeout 20 node $1.js;; esac; }
 (cd $(dirname $f); b=$(basename $f); run ${b}__plain.omg > /tmp/w/gen/gg/out/$b.$way.p 2> /tmp/w/gen/gg/out/$b.$way.pe < /dev/null; run ${b}__lazy.omg > /tmp/w/gen/gg/out/$b.$way.l 2> /tmp/w/gen/gg/out/$b.$way.le < /dev/null)
 o=/tmp/w/gen/gg/out/$b; b=$(basename $f); o=/tmp/w/gen/gg/out/$b.$way
 a1=$(tail -n 1 $o.pe | cut -d: -f1); a2=$(tail -n 1 $o.le | cut -d: -f1)
 if ! cmp -s $o.p $o.l || [ "$a1" != "$a2" ]; then echo "$b: $(diff $o.p $o.l | sed -n 2,4p | cut -c1-100 | tr '\n' '~') [$a1] [$(tail -n 1 $o.le | cut -c1-150)]"; fi; }
export -f one
grep "^tests" names | xargs -P 3 -I{} bash -c "one {} $way $T"
