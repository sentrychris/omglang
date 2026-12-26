#!/bin/bash
# lines.sh BIN CSRC ROM [N] : where cpu_run's instructions go, by OMG line, per frame (frames 200 to 230)
B=$1 C=$2 R=/tmp/roms/hbgba/$3.gba
valgrind --tool=callgrind --dump-instr=yes --callgrind-out-file=/tmp/w/ln.a $B $R 200 --play --raw >/dev/null 2>&1 &
valgrind --tool=callgrind --dump-instr=yes --callgrind-out-file=/tmp/w/ln.b $B $R 230 --play --raw >/dev/null 2>&1 &
wait
python3 -I - $C ${4:-45} ${FN:-cpu_run} $B <<'P'
import re,sys,collections
src=open(sys.argv[1],errors='replace').read().split('\n')
fn=sys.argv[3]
def rd(p):
    d=collections.Counter(); addr=0; fname=None; names={}; skip=False
    for l in open(p,errors='replace'):
        if l.startswith('fn='):
            m=re.match(r'fn=\((\d+)\)(?: (.*))?',l)
            if m[2]: names[m[1]]=m[2].strip()
            fname=names.get(m[1]); continue
        if l.startswith('cfn='):
            m=re.match(r'cfn=\((\d+)\)(?: (.*))?',l)
            if m[2]: names[m[1]]=m[2].strip()
            continue
        if l.startswith('calls='): skip=True; continue
        m=re.match(r'^(0x[0-9a-f]+|\+\d+|-\d+|\*) (\S+) (\d+)',l)
        if m:
            a=m[1]
            if a[0]=='+': addr+=int(a[1:])
            elif a[0]=='-': addr-=int(a[1:])
            elif a!='*': addr=int(a,16)
            if skip: skip=False; continue
            d[fname,addr]+=int(m[3])
    return d
a,b=rd('/tmp/w/ln.a'),rd('/tmp/w/ln.b')
# C function of the OMG proc
cf=None
for i,l in reversed(list(enumerate(src))):
    if 'omg_frame_push("%s"'%fn in l:
        for k in range(i,i+4):
            m=re.search(r'(omg_d\d+)\(',src[k])
            if m: cf=m[1]; break
    if cf: break
st=next(i for i,l in enumerate(src) if re.match(r'static .*\b%s\('%cf,l) and l.rstrip().endswith('{'))
en=next(i for i in range(st,len(src)) if src[i].startswith('}'))
om={}; last=None
for i in range(en,st,-1):
    m=re.findall(r', (\d{3,5})\)',src[i])
    if m: last=int(m[-1])
    om[i+1]=last
t=collections.Counter()
import subprocess
D={k:v-a.get(k,0) for k,v in b.items() if k[0] and k[0].split("'")[0]==cf and v-a.get(k,0)>0}
A=sorted({k[1] for k in D})
base=0
out=subprocess.run(['llvm-symbolizer','--obj='+sys.argv[4],'--output-style=GNU','-i','-f','-a'],input='\n'.join(hex(x-0x0) for x in A)+'\n',capture_output=True,text=True).stdout
W={}; cur=None
for l in out.split('\n'):
    if re.match(r'^0x[0-9a-f]+$',l): cur=int(l,16); W[cur]=None; continue
    m=re.search(r':(\d+)(?: \(disc.*)?$',l)
    if m and cur is not None: W[cur]=int(m[1])
for k,v in D.items(): t[om.get(W.get(k[1]),'?')]+=v/30
print(cf,'total %.2fM'%(sum(t.values())/1e6))
o=open('/home/user/omglang/tools/gb/gba_core.omg').read().split('\n')
for k,v in t.most_common(int(sys.argv[2])): print('%7.0fk %s  %s'%(v/1e3,k,o[k-1].strip()[:110] if isinstance(k,int) else ''))
P
