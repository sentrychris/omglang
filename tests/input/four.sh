#!/bin/bash
# four.sh NAME...: conformance cases every way against their .expected
cd /tmp/w/r14/tests/conformance
one() {
  O=${OMG:-/tmp/w/omg/bin/omg}; n=$1; w=$2; o=/tmp/w/b/four.$n.$w; s=$(date +%s%N)
  case $w in
    run) $O $n.omg > $o 2>&1;;
    vm) $O --vm $n.omg > $o 2>&1;;
    built) $O --build $n.omg /tmp/w/b/$n.b > /dev/null && /tmp/w/b/$n.b > $o 2>&1;;
    c) CFLAGS=-O1 $O --build $n.omg /tmp/w/b/$n.c --target c > /dev/null 2>&1 && /tmp/w/b/$n.c > $o 2>&1;;
    js) $O --emit-js $n.omg /tmp/w/b/$n.js > /dev/null && node /tmp/w/b/$n.js > $o 2>&1;;
  esac
  if cmp -s $o $n.expected; then echo "ok   $n $w $(( ($(date +%s%N)-s)/1000000 )) ms"; else echo "FAIL $n $w"; diff $o $n.expected | head -${L:-6}; fi
}
for n in "$@"; do for w in run vm built c js; do one $n $w & done; done; wait
