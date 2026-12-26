#!/bin/bash
# cmp3.sh SEED COUNT [MAX]: programs of 24 parts copied to RAM, patched, run again; which part differs first
cd /tmp/w/af; rm -f r/*; python3 -I ${GEN:-gen5.py} $1 $2 || exit; ls r/*.gba | sort -V > l; xargs ./ref3 0 < l > a; xargs ./our3 0 < l > b
grep -c "never ends" a
python3 -I - ${3:-10} <<'P'
import sys
A=[x.split() for x in open('a')]; B=[x.split() for x in open('b')]; same=0; shown=0; mem=0
for x,y in zip(A,B):
    if x[:2]==['never','ends']: continue
    if x[:26]==y[:26]: same+=1; continue
    f=[i for i in range(24) if x[i]!=y[i]]
    if not f: mem+=1; print(x[24],'only memory differs'); continue
    if shown<int(sys.argv[1]): print(x[24],'part',f[0],'and',len(f)-1,'more; frames',y[26]); shown+=1
print(same,'of',len(A),'the same,',mem,'differ in memory only')
P
