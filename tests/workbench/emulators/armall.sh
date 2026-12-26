#!/bin/bash
# armall.sh NAME [FRAMES]: ARM instructions per frame of all GBA games (frames 0..N), by function
export N=$1 F=${2:-300}; cd /tmp/w; mkdir -p qp/all
one() { n=$(basename "$1" .gba); timeout 200 /tmp/w/qsrc/qemu-8.2.2/build/qemu-aarch64 -plugin /tmp/w/qp/cnt.so,out=/tmp/w/qp/all/$n -d plugin ./$N.arm "$1" $F --play --raw >/dev/null 2>&1; }
export -f one; rm -f qp/all/*
ls /tmp/roms/hbgba/*.gba | xargs -P4 -I{} bash -c 'one "{}"'
python3 -I - $N $F <<'P'
import sys,subprocess,bisect,re,collections,glob,os
N,F=sys.argv[1],int(sys.argv[2])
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
A=[s[0] for s in sy]; R=[]; T=collections.Counter()
for f in glob.glob('/tmp/w/qp/all/*'):
    d=collections.Counter()
    for l in open(f):
        a,n,c=l.split(); d[sy[bisect.bisect_right(A,int(a,16))-1][1]]+=int(n)*int(c)/F
    R.append((sum(d.values()),os.path.basename(f),d))
    for k,v in d.items(): T[k]+=v/len(glob.glob('/tmp/w/qp/all/*'))
R.sort(reverse=True)
g=lambda d,n:' '.join('%s %.2f'%(names.get(k.split('.')[0],k),v/1e6) for k,v in d.most_common(n))
v=[r[0] for r in R]
print('games',len(R),'mean %.2fM median %.2fM; over 15M: %d, over 10M: %d, over 7M: %d'%(sum(v)/len(v)/1e6,v[len(v)//2]/1e6,sum(x>15e6 for x in v),sum(x>10e6 for x in v),sum(x>7e6 for x in v)))
print('mean:',g(T,16))
for t,n,d in R[:16]: print('%6.2fM %-34s %s'%(t/1e6,n[:34],g(d,6)))
P
