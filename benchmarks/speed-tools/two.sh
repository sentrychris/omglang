#!/bin/bash
# two.sh A B NAMES: small benchmarks built with binsave/A and binsave/B, instructions of a tenth of their usual size
A=$1; B=$2; shift 2; cd /home/user/omglang; mkdir -p /tmp/w/two
one() { v=$1; n=$2; bin=/tmp/w/binsave/$v/bin/omg; $bin --build benchmarks/runtime/$n.omg /tmp/w/two/$n.$v >/dev/null || echo FAIL; valgrind --tool=callgrind --main-stacksize=100000000 --callgrind-out-file=/tmp/w/cg.two.$n.$v /tmp/w/two/$n.$v ${3} 2>&1 >/tmp/w/two/$n.$v.out | grep -o "Collected.*" | cut -c13- > /tmp/w/two/$n.$v.n; }
export -f one
for n in "$@"; do IFS=: read p a <<< "$n"; for v in $A $B; do echo "$v $p $a"; done; done | xargs -P4 -L1 bash -c 'one $0 $1 $2'
for n in "$@"; do IFS=: read p a <<< "$n"; x=$(cat /tmp/w/two/$p.$A.n); y=$(cat /tmp/w/two/$p.$B.n); cmp -s /tmp/w/two/$p.$A.out /tmp/w/two/$p.$B.out && s= || s=OUTPUT; echo "$p $x $y $(python3 -c "print('%+.1f%%' % (100.0*($y-$x)/$x))") $s"; done
