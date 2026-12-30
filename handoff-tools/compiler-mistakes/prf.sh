#!/bin/bash
# prf.sh FILE: the same output with --profile, from .omgb, and by --vm of .omgb?
T=$(readlink -f /tmp/tc3); f=$1; n=$(basename $f .omg); d=/tmp/w/prf/$n; mkdir -p $d; e=${f%.omg}.expected
[ -f $e ] || exit 0
timeout 60 $T/omg --profile $f > $d/p.out 2> $d/p.err < /dev/null; cmp -s $d/p.out $e || echo "profile differs: $f"
$T/omg --compile $f $d/x.omgb > /dev/null 2>&1
timeout 60 $T/omg $d/x.omgb > $d/b.out 2> $d/b.err < /dev/null; cmp -s $d/b.out $e || echo "omgb differs: $f $(tail -1 $d/b.err | cut -c1-100)"
timeout 60 $T/omg --vm $d/x.omgb > $d/v.out 2> $d/v.err < /dev/null; cmp -s $d/v.out $e || echo "vm omgb differs: $f $(tail -1 $d/v.err | cut -c1-100)"
