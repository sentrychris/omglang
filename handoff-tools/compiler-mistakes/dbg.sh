#!/bin/bash
# dbg.sh: the conformance corpus in --debug builds, x64 and ARM
cd /tmp/wt/tests/conformance; T=$(readlink -f /tmp/tc3)/omg; mkdir -p /tmp/w/dbg
for f in *.omg; do n=${f%.omg}; case $n in deep_values|workers|all_values) continue;; esac
 $T --build --debug $f /tmp/w/dbg/$n >/dev/null 2>/tmp/w/dbg/$n.err || { echo "BUILD $n"; continue; }
 timeout 60 /tmp/w/dbg/$n < /dev/null > /tmp/w/dbg/$n.out 2>/dev/null
 cmp -s /tmp/w/dbg/$n.out $n.expected || echo "DIFF $n $(diff -a /tmp/w/dbg/$n.out $n.expected | head -3 | tr '\n' ' ')"
 rm -f /tmp/w/dbg/$n
done
