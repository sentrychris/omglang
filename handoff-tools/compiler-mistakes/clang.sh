#!/bin/bash
# clang.sh OPT: the conformance corpus through C with clang, against the stated answers, 2 at a time
O=$1; T=$(readlink -f /tmp/tc3); D=/tmp/w/clang$O; mkdir -p $D; cd /home/user/omglang
export T D O
one() { f=$1; n=$(basename ${f%.omg}); $T/omg --emit-c $f $D/$n.c >/dev/null 2>&1 || { echo "emit $f"; return; }
 clang -$O -w -o $D/$n $D/$n.c -lm -ldl 2>$D/$n.cerr || { echo "clang fails: $f"; return; }
 (cd tests/conformance; timeout 60 $D/$n > $D/$n.out 2>$D/$n.err </dev/null); cmp -s $D/$n.out ${f%.omg}.expected || echo "DIFFERENT $f"; rm -f $D/$n $D/$n.c; }
export -f one
for f in tests/conformance/*.omg; do [ -f ${f%.omg}.expected ] && echo $f; done | xargs -P2 -I{} bash -c 'one {}'
echo done
