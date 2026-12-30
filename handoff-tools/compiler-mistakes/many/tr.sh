#!/bin/bash
# tr.sh FROM TO: errors of programs of trace.py, built and on the VM
T=${TC:-/tmp/wl/bin}/omg; D=/tmp/w/many/tr$1; mkdir -p $D; n=0; bad=0; m=0
fix() { sed '/^    /d;s#File ".*/#File "#;s/^\([A-Za-z]*Error\):.*/\1/'; }
for s in $(seq $1 $2); do f=$D/s$s.omg; python3 /tmp/w/many/trace.py $s > $f 2> $D/k; k=$(cat $D/k); $T --build $f $D/x > $D/b.log 2>&1 || { echo "no build $s: $(tail -3 $D/b.log | tr '\n' ' ' | cut -c1-200)"; continue; }
 $T --compile $f $D/x.omgb > /dev/null; n=$((n+1)); [ $((k)) -gt 90 ] && step=$((k / 45)) || step=1
 for i in $(seq 0 $step $((k))); do m=$((m+1)); timeout 10 $D/x $i > $D/a 2>&1; fix < $D/a > $D/a1; timeout 10 $T --vm $D/x.omgb $i > $D/b 2>&1; fix < $D/b > $D/b1; cmp -s $D/a1 $D/b1 || { bad=$((bad+1)); [ $bad -lt 6 ] && { echo "DIFF $s $i: $(diff $D/a1 $D/b1 | head -4 | tr '\n' ' ' | cut -c1-250)"; cp $f $D/keep$s.omg; }; }; done
 rm -f $f; done; echo "$n programs, $m runs, $bad differ"
