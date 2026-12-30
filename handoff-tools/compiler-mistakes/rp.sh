#!/bin/bash
# rp.sh FILE: a program of the corpus typed into the REPL
T=$(readlink -f /tmp/tc3); f=$1; n=$(basename $f .omg); d=/tmp/w/rp; mkdir -p $d; e=${f%.omg}.expected; [ -f $e ] || exit 0
timeout 60 $T/omg < $f 2>&1 | tail -n +3 | sed -E 's/^(>>> |\.\.\. )*//' > $d/$n.out
sed '$ { /^$/d }' $d/$n.out | cmp -s - $e || echo "$n: $(diff $d/$n.out $e | wc -l) $(diff $d/$n.out $e | grep '^<' | grep -v '^< *$' | head -1 | cut -c1-140)"
