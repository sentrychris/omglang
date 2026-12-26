#!/bin/bash
# la.sh NAME ROM [N]: ARM instructions of FN (cpu_run) by OMG line, after arm.sh
python3 -I - $1 $2 ${3:-30} ${FN:-cpu_run} <<'P'
import sys,re,subprocess,collections,bisect
N,r,top,fnn=sys.argv[1:]
src=open('/tmp/w/%s.c'%N,errors='replace').read(); i=src.rfind('omg_frame_push("%s"'%fnn); fn=re.search(r'(omg_d\d+)\(',src[i:i+400])[1]
src=src.split('\n')
c=collections.Counter()
for x,sg in(('a',-1),('b',1)):
    for l in open('/tmp/w/qp/%s.%s.%s'%(N,r,x)):
        a,n,k=l.split(); a=int(a,16)
        for q in range(int(n)): c[a+4*q]+=sg*int(k)
rng=None
for l in subprocess.run(['aarch64-linux-gnu-nm','-S','/tmp/w/%s.arm'%N],capture_output=True,text=True).stdout.split('\n'):
    p=l.split()
    if len(p)==4 and p[3]==fn: rng=(int(p[0],16),int(p[0],16)+int(p[1],16))
A=[a for a in sorted(c) if rng[0]<=a<rng[1] and c[a]>0]
st=next(i for i,l in enumerate(src) if re.match(r'static .*\b%s\('%fn,l) and l.rstrip().endswith('{'))
en=next(i for i in range(st,len(src)) if src[i].startswith('}'))
om={}; last=None
for i in range(en,st,-1):
    m=re.findall(r', (\d{3,5})\)',src[i])
    if m: last=int(m[-1])
    om[i+1]=last
out=subprocess.run(['llvm-symbolizer','--obj=/tmp/w/%s.arm'%N,'--output-style=GNU','-i','-f','-a'],input='\n'.join(hex(x) for x in A)+'\n',capture_output=True,text=True).stdout
W={}; cur=None
for l in out.split('\n'):
    if re.match(r'^0x[0-9a-f]+$',l): cur=int(l,16); W[cur]=None; continue
    m=re.search(r':(\d+)(?: \(disc.*)?$',l)
    if m and cur is not None: W[cur]=int(m[1])
t=collections.Counter()
for a in A: t[om.get(W.get(a),'?')]+=c[a]/60
o=open('/home/user/omglang/tools/gb/gba_core.omg').read().split('\n')
print('%s %.2fM'%(fnn,sum(t.values())/1e6))
# by handler
h=collections.Counter(); hn=collections.Counter()
name={}
cur='head'
for i,l in enumerate(o):
    m=re.match(r'        (?:if|\} elif) (op == .*?) \{(.*)',l)
    if l.startswith('proc '): cur=l[5:30]
    if l.startswith('        if next == 0'): cur='tail'
    if m: cur=m[1][:30]+' '+m[2].strip()[:40]
    name[i+1]=cur
for k,v in t.items(): h[name.get(k,'?')]+=v
for k,v in h.most_common(int(top)): print('%7.0fk %4.1f%% %s'%(v/1e3,100*v/sum(t.values()),k))
P
