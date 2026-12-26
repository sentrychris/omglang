#!/bin/bash
# arm.sh NAME ROM... : ARM instructions per frame between frames 200 and 260, by function. NAME.arm from NAME.c
Q=/tmp/w/qsrc/qemu-8.2.2/build/qemu-aarch64; N=$1; shift
for r in "$@"; do R=/tmp/roms/hbgba/$r.gba; [ -f $R ] || R=/tmp/roms/hbgb/$r.gb; [ -f $R ] || R=$r
b=$(basename $r)
$Q -plugin /tmp/w/qp/cnt.so,out=/tmp/w/qp/$N.$b.a -d plugin ./$N.arm $R 200 --play --raw >/dev/null 2>&1 &
$Q -plugin /tmp/w/qp/cnt.so,out=/tmp/w/qp/$N.$b.b -d plugin ./$N.arm $R 260 --play --raw >/dev/null 2>&1 &
wait
python3 -I - $N $b ${TOP:-10} <<'P'
import sys,subprocess,bisect,re,collections
N,r,top=sys.argv[1:]
sy=[]
for l in subprocess.run(['aarch64-linux-gnu-nm','-n','/tmp/w/%s.arm'%N],capture_output=True,text=True).stdout.split('\n'):
    p=l.split()
    if len(p)==3 and p[1] in 'tTwW' and not p[2].startswith('$'): sy.append((int(p[0],16),p[2]))
names={}; prev=None
for l in open('/tmp/w/%s.c'%N,errors='replace'):
    m=re.search(r'omg_frame_push\("([^"]+)"',l)
    if m: prev=m[1]; continue
    if prev:
        m=re.search(r'(omg_d\d+)\(',l)
        if m: names[m[1]]=prev
        prev=None
A=[s[0] for s in sy]
def rd(x):
    d=collections.Counter()
    for l in open('/tmp/w/qp/%s.%s.%s'%(N,r,x)):
        a,n,c=l.split(); i=bisect.bisect_right(A,int(a,16))-1
        d[sy[i][1]]+=int(n)*int(c)
    return d
a,b=rd('a'),rd('b'); d={k:(b[k]-a[k])/60 for k in b}; t=sum(d.values())
print('== %s %s ARM %.2fM per frame'%(N,r,t/1e6),' '.join('%s %.2f'%(names.get(k.split('.')[0],k),v/1e6) for k,v in sorted(d.items(),key=lambda x:-x[1])[:int(top)]))
P
done
