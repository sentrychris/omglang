#!/bin/bash
# cg.sh BIN ROM : instructions per frame by function, frames 200..260
B=$1 R=/tmp/roms/hbgba/$2.gba
f() { valgrind --tool=callgrind --callgrind-out-file=/tmp/w/cg.$2.$1 $B $R $1 --play --raw 2>&1 | grep -c x >/dev/null; }
valgrind --tool=callgrind --callgrind-out-file=/tmp/w/cg.$2.a $B $R 200 --play --raw >/dev/null 2>&1 &
valgrind --tool=callgrind --callgrind-out-file=/tmp/w/cg.$2.b $B $R 260 --play --raw >/dev/null 2>&1 &
wait
python3 - $2 <<'P'
import subprocess,sys,re
def rd(x):
    o=subprocess.run(["callgrind_annotate","--threshold=99.9",x],capture_output=True,text=True).stdout
    d={}
    for l in o.splitlines():
        m=re.match(r"\s*([\d,]+)\s*\([\s\d.]+%\)\s+\S*?:(\S+)",l)
        if m: d[m[2]]=d.get(m[2],0)+int(m[1].replace(",",""))
    return d
names={}
prev=None
import os
src=os.environ.get("CSRC","/tmp/w/run1.c")
for l in open(src,errors="replace"):
    m=re.search(r'omg_frame_push\("([^"]+)"',l)
    if m: prev=m[1]; continue
    if prev:
        m=re.search(r'(omg_d\d+)\(',l)
        if m: names[m[1]]=prev
        prev=None
a,b=rd("/tmp/w/cg."+sys.argv[1]+".a"),rd("/tmp/w/cg."+sys.argv[1]+".b")
d={k:(b[k]-a.get(k,0))/60 for k in b}
t=sum(d.values()); print("==",sys.argv[1],"total per frame %.2fM"%(t/1e6))
for k,v in sorted(d.items(),key=lambda x:-x[1])[:14]: print("  %6.2fM %4.1f%% %s"%(v/1e6,100*v/t,names.get(k,k)))
P
