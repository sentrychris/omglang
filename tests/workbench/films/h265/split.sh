#!/bin/bash
# split.sh FILM: its parts from one set of parameters to the next, each compared by itself
python3 -I - $1 parts <<'P'
import sys,re,os
d=open(sys.argv[1],'rb').read(); n=os.path.basename(sys.argv[1])[:-5]
c=[m.start() for m in re.finditer(rb'\x00\x00\x01\x40\x01',d)]+[len(d)]
for i in range(len(c)-1): open(f'{sys.argv[2]}/{n}.{i}.h265','wb').write(d[c[i]:c[i+1]])
P
b=$(basename $1 .h265)
for p in parts/$b.*.h265; do ../work/dump $p o1 s > l1; rm -f d1; ./dec265 -q -o d1 $p >/dev/null 2>&1; cmp -s o1 d1 && echo -n "same " || python3 -I part.py o1 d1 l1; done; echo
