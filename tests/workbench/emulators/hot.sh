#!/bin/bash
# hot.sh NAME ROM [N]: hottest blocks of cpu_run with disassembly (needs arm.sh run before)
python3 -I - $1 $2 ${3:-12} ${FN:-cpu_run} <<'P'
import sys,re,subprocess,collections
N,r,top,fnn=sys.argv[1:]
src=open('/tmp/w/%s.c'%N,errors='replace').read()
i=src.rfind('omg_frame_push("%s"'%fnn); fn=re.search(r'(omg_d\d+)\(',src[i:i+400])[1]
c=collections.Counter()
for x,sg in(('a',-1),('b',1)):
    for l in open('/tmp/w/qp/%s.%s.%s'%(N,r,x)):
        a,n,k=l.split(); a=int(a,16)
        for q in range(int(n)): c[a+4*q]+=sg*int(k)
dis=subprocess.run(['aarch64-linux-gnu-objdump','-d','--no-show-raw-insn','--disassemble=%s'%fn,'/tmp/w/%s.arm'%N],capture_output=True,text=True).stdout.split('\n')
rows=[]
for l in dis:
    m=re.match(r'\s+([0-9a-f]+):\s+(.*)',l)
    if m: rows.append((int(m[1],16),m[2]))
# runs of equal count
runs=[]; 
for a,t in rows:
    k=c.get(a,0)/60
    if runs and runs[-1][0]==k: runs[-1][1].append((a,t))
    else: runs.append((k,[(a,t)]))
tot=sum(k*len(v) for k,v in runs); print('total %.2fM'%(tot/1e6), 'code bytes',len(rows)*4)
runs.sort(key=lambda x:-x[0]*len(x[1]))
for k,v in runs[:int(top)]:
    print('-- %.0f times, %d instructions, %.1f%%'%(k,len(v),100*k*len(v)/tot))
    for a,t in v[:70]: print('   %x %s'%(a,t))
P
