#!/bin/bash
# dx.sh ROM FRAMES [K]: the last K steps before the first difference, with the code
r=/tmp/roms/hbgb/$1.gb; timeout 30 ./dv.sh $1 $2 1 | grep "^[0-9a-f]\{4\} af\|DIFF" | tail -${3:-6} | cut -c1-140 | python3 -I -c "
import sys;d=open('$r','rb').read()
for l in sys.stdin:
    if l.startswith('DIFF'): print(l.strip()); continue
    a=int(l[:4],16); print(d[a:a+3].hex() if a<0x4000 else '......',l.rstrip().replace(' | ','\n         ') if l[5:44]!=l[l.index('|')+7:l.index('|')+46] else l[:l.index('|')])"
